#!/usr/bin/env bash
# run-unit-tests.sh — build a headless place and run the TestEZ suite.
# Typical wall time ~10s. No ROBLOSECURITY cookie needed locally.
#
# Prereqs: rojo + run-in-roblox on PATH (rokit); `wally install` (testez in Packages/);
#          a logged-in Roblox Studio installed.
#
# Usage:  ./tools/run-unit-tests.sh
# Exit codes: 0 = pass, 1 = test failures, 2 = timeout/no verdict (environment
# problem — Studio crashed or never ran; NOT a test failure).
#
# Do NOT wrap this script in `timeout` — it has its own watchdog
# (WATCH_TIMEOUT_SECONDS, default 180), global lock, and cleanup traps.
set -euo pipefail

cd "$(dirname "$0")/.."

PLACE="${PLACE:-unit-place.rbxl}"
PROJECT="${TEST_PROJECT:-default.project.json}"
RUNNER="tests/runner.server.luau"
RUN_IN_ROBLOX_PORT="50312"

# Global cross-worktree lock: run-in-roblox binds a fixed port (50312) and the
# stale-process cleanup below pkills ALL run-in-roblox instances — so two
# simultaneous runs (e.g. two git worktrees) kill each other. Serialize instead.
# Stale locks (dead owner pid) are stolen automatically.
LOCK_DIR="/tmp/roblox-unit-tests.lock"
echo "[run-unit-tests] acquiring global test lock ..."
while ! mkdir "$LOCK_DIR" 2>/dev/null; do
    owner="$(cat "$LOCK_DIR/pid" 2>/dev/null || echo "")"
    if [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null; then
        echo "[run-unit-tests] stale lock (pid $owner dead) — stealing"
        rm -rf "$LOCK_DIR"
        continue
    fi
    echo "[run-unit-tests] another test run is active (pid ${owner:-unknown}) — waiting ..."
    sleep 3
done
echo "$$" > "$LOCK_DIR/pid"

# MCP plugin contention guard: the headless test Studio hot-loads any plugin in
# the shared Plugins folder. An MCP plugin polling its bridge answers "423 Locked"
# after a per-request timeout, saturating HttpService and starving run-in-roblox's
# output relay on port 50312 — the run looks wedged. Stash whichever MCP plugin this
# machine has for the run; the EXIT trap restores it. The developer's already-open
# interactive Studio keeps its loaded plugin in memory, so the live MCP session
# survives the stash window. (Safe no-op if no plugin present.)
#
# Handles every known variant:
#   - official StudioMCP:  MCPStudioPlugin.rbxm
#   - Chrrxs robloxstudio: MCPPlugin.rbxmx (main) / MCPInspectorPlugin.rbxmx (inspector)
# The global lock above serializes runs, so a shared stash dir is safe.
PLUGINS_DIR="$HOME/Documents/Roblox/Plugins"
MCP_STASH_DIR="/tmp/roblox-unit-tests-mcp-plugins.stash"
mkdir -p "$MCP_STASH_DIR"

# Self-heal: a kill -9'd prior run skips its EXIT trap and leaves plugins stashed.
# Restore any stashed plugin whose original is now missing; drop stale duplicates.
for stashed in "$MCP_STASH_DIR"/*; do
    [ -e "$stashed" ] || continue
    name="$(basename "$stashed")"
    if [ ! -e "$PLUGINS_DIR/$name" ]; then
        echo "[run-unit-tests] restoring MCP plugin $name left by a killed prior run"
        mv "$stashed" "$PLUGINS_DIR/$name"
    else
        rm -f "$stashed"
    fi
done

# EXIT trap: restore everything stashed this run, then release the lock.
trap 'for s in "$MCP_STASH_DIR"/*; do [ -e "$s" ] && mv "$s" "$PLUGINS_DIR/$(basename "$s")" 2>/dev/null; done; rmdir "$MCP_STASH_DIR" 2>/dev/null; rm -rf "$LOCK_DIR"' EXIT

# Stash every MCP plugin present (official .rbxm + Chrrxs .rbxmx variants).
for plugin in "$PLUGINS_DIR"/MCP*Plugin.rbxm "$PLUGINS_DIR"/MCP*Plugin.rbxmx; do
    [ -e "$plugin" ] || continue
    echo "[run-unit-tests] stashing $(basename "$plugin") for the run (MCP proxy contention guard) ..."
    mv "$plugin" "$MCP_STASH_DIR/"
done

# Free the bind port + kill stale Studio/run-in-roblox so back-to-back runs are clean.
echo "[run-unit-tests] clearing any stale run-in-roblox processes ..."
pkill -9 -f run-in-roblox 2>/dev/null || true
if command -v lsof >/dev/null 2>&1; then
    lsof -ti ":${RUN_IN_ROBLOX_PORT}" 2>/dev/null | xargs -r kill -9 2>/dev/null || true
fi
# A kill -9'd run-in-roblox leaves its injected plugin behind; any OPEN interactive
# Studio hot-loads it and answers the next runner's handshake with garbage. Sweep it.
rm -f "$PLUGINS_DIR"/*run_in_roblox*.rbxmx 2>/dev/null || true

echo "[run-unit-tests] building $PLACE from $PROJECT ..."
rojo build "$PROJECT" -o "$PLACE"

echo "[run-unit-tests] running suite via run-in-roblox ..."

# run-in-roblox 0.3.0 relay hang: the injected plugin POSTs LogService messages
# back to the CLI as JSON. Studio's team-create poller intermittently logs a body
# the plugin's JSONEncode rejects ("Can't convert to JSON") — so the CLI never
# receives the completion handshake and hangs forever, EVEN ON A FULLY GREEN RUN.
# The verdict is not reliably echoed to stdout either, but Studio always writes it
# to its OWN per-session log. Read the verdict from there, then kill run-in-roblox
# + the Studio it spawned and exit on the verdict instead of the dead handshake.
WATCH_TIMEOUT_SECONDS="${WATCH_TIMEOUT_SECONDS:-180}"
ROBLOX_LOG_DIR="$HOME/Library/Logs/Roblox"
PASS_RE='\[test-runner\] PASS — [0-9]+ test'
FAIL_RE='\[test-runner\] [0-9]+ (test\(s\) FAILED|load/runtime error)'

# Marker so we only read log files THIS run produces (mtime-newer), never stale.
MARKER="$(mktemp -t run-unit-tests-marker.XXXXXX)"

run-in-roblox --place "$PLACE" --script "$RUNNER" >/dev/null 2>&1 &
RIR_PID=$!

# MULTIPLE Studio windows can be open (the interactive MCP session, another
# project), so the NEWEST log is not necessarily ours. Find the log that actually
# contains OUR test-runner verdict line, which no other Studio ever prints.
verdict_log() {
    local l
    while IFS= read -r l; do
        [ -n "$l" ] || continue
        if grep -qaE "$PASS_RE|$FAIL_RE" "$l" 2>/dev/null; then
            printf '%s\n' "$l"
            return 0
        fi
    done < <(find "$ROBLOX_LOG_DIR" -name '*_Studio_*.log' -Bnewer "$MARKER" 2>/dev/null)
    return 1
}

# Whether ANY Studio log has appeared since we started — only used to tell a
# crashed/never-launched Studio apart from one that is still booting.
#
# -Bnewer (birth time), not -newer (mtime): the interactive Studio's log is
# continuously appended, so its mtime is always "newer" than our marker even
# though the file itself — and any stale verdict lines already in it — predate
# this run. Birth time is fixed at file creation, so only logs actually created
# by THIS run's headless Studio are eligible.
any_newer_log() {
    find "$ROBLOX_LOG_DIR" -name '*_Studio_*.log' -Bnewer "$MARKER" 2>/dev/null | grep -q .
}

verdict=""
start=$SECONDS
while [ -z "$verdict" ]; do
    log="$(verdict_log || true)"
    if [ -n "$log" ]; then
        if grep -qaE "$PASS_RE" "$log"; then verdict="pass"; break; fi
        if grep -qaE "$FAIL_RE" "$log"; then verdict="fail"; break; fi
    fi
    if [ $((SECONDS - start)) -ge "$WATCH_TIMEOUT_SECONDS" ]; then verdict="timeout"; break; fi
    # If run-in-roblox died WITHOUT producing any log, Studio crashed/never ran — stop.
    if ! kill -0 "$RIR_PID" 2>/dev/null && ! any_newer_log; then verdict="timeout"; break; fi
    sleep 2
done

# Tear down run-in-roblox + the Studio it launched (relay hang means it won't exit).
kill -9 "$RIR_PID" 2>/dev/null || true
pkill -9 -f run-in-roblox 2>/dev/null || true
pkill -9 -f run-in-roblox-place 2>/dev/null || true

echo "----- runner verdict (from Studio log) -----"
log="$(verdict_log || true)"
[ -n "$log" ] && grep -aE "\[test-runner\]" "$log" | tail -3 || echo "(no verdict line found)"
rm -f "$MARKER"

case "$verdict" in
    pass) echo "[run-unit-tests] PASS"; exit 0 ;;
    fail) echo "[run-unit-tests] FAILED — see verdict above"; exit 1 ;;
    timeout) echo "[run-unit-tests] TIMEOUT (${WATCH_TIMEOUT_SECONDS}s) — no runner verdict in Studio log; suite did not finish"; exit 2 ;;
esac
