# Hybrid Unit Test Workflow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up the TestEZ unit test pipeline from the approved spec: one suite in `tests/`, runnable in-Studio over MCP (fast iteration) and headlessly via `run-in-roblox` (authoritative exit-code gate).

**Architecture:** Tests map into `default.project.json` under `ServerStorage.Tests`, so the same files exist in the developer's live `rojo serve` session and in the headless place build. A single shared ModuleScript (`tests/RunTests.luau`) owns discovery (`*_test` suffix), execution, and verdict printing; the headless entry script and the MCP `execute_luau` call both delegate to it. The hardened BuildAFishTank2 driver script provides the CLI gate.

**Tech Stack:** Luau (`--!strict`), TestEZ 0.4.1 (Wally, already installed to `Packages/`), Rojo 7.5.1-uplift, run-in-roblox 0.3.0, selene 0.26.1, bash. All binaries resolve from `~/.rokit/bin` (rokit reads `aftman.toml`).

**Spec:** `docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md` — reference it in every commit message (repo standard: commits must reference the relevant design document).

## Global Constraints

- `--!strict` at the top of every Luau file.
- Test discovery is by the `_test` name suffix — NEVER `.spec` (vendored dependencies in `src/ReplicatedStorage/Dependencies/` ship their own `.spec.luau` files which must NOT be collected).
- Verdict lines are load-bearing, copied verbatim (the driver script greps Studio logs for them):
  - pass: `[test-runner] PASS — %d test(s), 0 failures`
  - fail: `[test-runner] %d test(s) FAILED`
  - error: `[test-runner] %d load/runtime error(s)`
- The headless entry script's own error messages must use the `[test-runner-entry]` prefix so they can never double-match the driver's `\[test-runner\] [0-9]+` regexes.
- Framework require path: `ReplicatedStorage.Packages.testez`.
- Never wrap `tools/run-unit-tests.sh` in `timeout` — it has its own watchdog.
- File naming: tests are `tests/unit/[system]/[System]_[feature]_test.luau`; cases are `it("test_[scenario]_[expected]", ...)`.
- No magic strings/hardcoded gameplay values in production code; test files may use inline literals where the exact value IS the point.
- Working environment note: the developer usually has an interactive Roblox Studio open with the MCP plugin and `rojo serve`. The driver script is designed to coexist with that (do not kill the interactive Studio; the script only kills run-in-roblox processes).

---

### Task 1: Toolchain pin + lint gate (`aftman.toml`, `selene.toml`)

**Files:**
- Modify: `aftman.toml`
- Create: `selene.toml`
- Modify: `.gitignore`

**Interfaces:**
- Consumes: nothing (first task).
- Produces: a working `selene src/` lint gate; `run-in-roblox` pinned so `rokit install` reproduces the toolchain. Later tasks assume `run-in-roblox` is on PATH.

- [ ] **Step 1: Pin run-in-roblox in aftman.toml**

Replace the `[tools]` block of `aftman.toml` with:

```toml
[tools]
rojo = "UpliftGames/rojo@7.5.1-uplift.syncback.rc.21"
selene = "kampfkarren/selene@0.26.1"
wally = "UpliftGames/wally@0.3.2"
run-in-roblox = "rojo-rbx/run-in-roblox@0.3.0"
```

- [ ] **Step 2: Create `selene.toml` at repo root**

```toml
std = "roblox"

exclude = [
    "Packages/**",
    "src/ReplicatedStorage/Dependencies/**",
]
```

- [ ] **Step 3: Run selene; generate the Roblox std if it asks**

Run: `selene src/`

If it errors with something like "roblox standard library was empty / run selene generate-roblox-std", run:

```bash
selene generate-roblox-std
selene src/
```

Expected: exits with 0 **errors**. Warnings are acceptable — record the count.

- [ ] **Step 4: Record the warning baseline and ignore the generated std file**

Append to `.gitignore` (the generated std file is machine-local; selene 0.26 writes `roblox.yml`, older/newer variants use `roblox.toml`):

```
roblox.yml
roblox.toml
```

Note the warning count from Step 3 — it goes into `tests/README.md` in Task 5 as the lint baseline.

- [ ] **Step 5: Verify the pinned tool resolves**

Run: `run-in-roblox --help`
Expected: usage text, exit 0.

- [ ] **Step 6: Commit**

```bash
git add aftman.toml selene.toml .gitignore
git commit -m "chore: Pin run-in-roblox and add selene lint config

Spec: docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 2: Shared runner module + smoke test + DataModel mappings

**Files:**
- Create: `tests/RunTests.luau`
- Create: `tests/unit/smoke/Smoke_sanity_test.luau`
- Modify: `default.project.json` (two mappings: `ReplicatedStorage.Packages`, `ServerStorage.Tests`)

**Interfaces:**
- Consumes: `Packages/testez` (installed), `Packages/` gitignored.
- Produces: `require(ServerStorage.Tests.RunTests)` → `(options: { filter: string? }?) -> results` where `results` is the TestEZ results table (`successCount: number`, `failureCount: number`, `errors: { any }`). Task 3's headless entry and Task 6's MCP call both consume exactly this signature. The DataModel paths `ServerStorage.Tests` and `ReplicatedStorage.Packages.testez` exist after this task.

- [ ] **Step 1: Write the smoke test (the failing test — it cannot run yet because no runner exists)**

Create `tests/unit/smoke/Smoke_sanity_test.luau`:

```lua
--!strict
-- Pipeline smoke test: proves discovery (_test suffix), TestEZ execution, and that
-- a real shared module can be required from a test.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function()
    describe("Smoke", function()
        -- Trivial assertion proving TestEZ wiring end-to-end.
        it("test_arithmetic_sanity_passes", function()
            expect(1 + 1).to.equal(2)
        end)

        -- Requiring a real module from ReplicatedStorage proves the game tree
        -- is present alongside the tests in the built/served place.
        it("test_requires_a_real_shared_module", function()
            local Freeze = require(ReplicatedStorage:WaitForChild("Dependencies"):WaitForChild("Freeze")) :: any
            expect(Freeze).to.be.ok()
        end)
    end)
end
```

Note: `describe`/`it`/`expect` are injected by TestEZ at runtime. Luau strict analysis flags them as unknown globals; this matches the established TestEZ idiom and does not affect execution. The documented lint gate is `selene src/`, which does not cover `tests/`.

- [ ] **Step 2: Write the shared runner module**

Create `tests/RunTests.luau`:

```lua
--!strict
-- Shared TestEZ runner — the single source of truth for test discovery and verdicts.
-- Discovers every ModuleScript named "*_test" under ServerStorage.Tests and runs it
-- through TestEZ. The "_test" suffix (not TestEZ's default ".spec") is deliberate:
-- vendored dependencies ship their own .spec.luau files which must not be collected.
--
-- Both run paths delegate here:
--   headless:  tests/runner.server.luau (run-in-roblox --script entry)
--   in-Studio: execute_luau -> return require(game:GetService("ServerStorage").Tests.RunTests)()
--
-- The "[test-runner]" verdict lines are load-bearing: tools/run-unit-tests.sh greps
-- the Studio log for them. Do not reword them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TestEZ = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("testez")) :: any

export type Options = {
    filter: string?, -- substring match on module name, e.g. "SoundManager"
}

return function(options: Options?): any
    local filter = if options ~= nil then options.filter else nil

    local testsRoot = ServerStorage:WaitForChild("Tests", 10)
    assert(testsRoot ~= nil, "[test-runner] ServerStorage.Tests not found — check default.project.json mapping")

    local modules = {}
    for _, descendant in testsRoot:GetDescendants() do
        if
            descendant:IsA("ModuleScript")
            and descendant.Name:match("_test$") ~= nil
            and (filter == nil or descendant.Name:find(filter, 1, true) ~= nil)
        then
            -- Leaf-first order: TestEZ's TestPlanner expects path[1] to be the leaf
            -- module (see TestBootstrap.getPath in the vendored TestEZ source).
            -- [Approved deviation from the BuildAFishTank2 handoff code, which
            -- prepended ancestors and reversed failure breadcrumbs.]
            local segments = { descendant.Name }
            local node = descendant.Parent
            while node ~= nil and node ~= testsRoot do
                table.insert(segments, node.Name)
                node = node.Parent
            end
            table.insert(modules, {
                method = require(descendant) :: any,
                path = segments,
                pathStringForSorting = table.concat(segments, "."),
            })
        end
    end

    if #modules == 0 then
        warn("[test-runner] no '_test' modules matched under ServerStorage.Tests")
    end

    local plan = TestEZ.TestPlanner.createPlan(modules)
    local results = TestEZ.TestRunner.runPlan(plan)

    TestEZ.Reporters.TextReporter.report(results)

    if results.failureCount > 0 then
        print(("[test-runner] %d test(s) FAILED"):format(results.failureCount))
    elseif #results.errors > 0 then
        print(("[test-runner] %d load/runtime error(s)"):format(#results.errors))
    else
        print(("[test-runner] PASS — %d test(s), 0 failures"):format(results.successCount))
    end

    return results
end
```

- [ ] **Step 3: Map Packages and Tests into `default.project.json`**

In `default.project.json`, replace the `ReplicatedStorage` entry:

```json
"ReplicatedStorage": {
    "$ignoreUnknownInstances": true,
    "$path": "src/ReplicatedStorage",
    "Packages": {
        "$path": "Packages"
    }
},
```

and replace the `ServerStorage` entry:

```json
"ServerStorage": {
    "$ignoreUnknownInstances": true,
    "$path": "src/ServerStorage",
    "Tests": {
        "$className": "Folder",
        "RunTests": { "$path": "tests/RunTests.luau" },
        "unit": { "$path": "tests/unit" }
    }
},
```

(The `helpers` mapping is added in Task 4 when the first helper exists — an empty dir would be untracked by git anyway.)

- [ ] **Step 4: Verify the place builds and contains the new tree**

Run:

```bash
rojo build default.project.json -o /private/tmp/claude-501/-Users-azure-Developer-Roblox-Template/d93eaf01-2b95-4e65-9e7c-ea92c8857148/scratchpad/build-check.rbxl && echo BUILD_OK
```

Expected: `BUILD_OK`. If rojo errors about a missing path, a mapping in Step 3 points at a file/dir that doesn't exist — fix the path, don't delete the mapping.

- [ ] **Step 5: Commit**

```bash
git add tests/RunTests.luau tests/unit/smoke/Smoke_sanity_test.luau default.project.json
git commit -m "feat: Add TestEZ shared runner, smoke test, and DataModel test mappings

Spec: docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 3: Headless gate — entry script + driver script

**Files:**
- Create: `tests/runner.server.luau`
- Create: `tools/run-unit-tests.sh` (executable)

**Interfaces:**
- Consumes: `require(ServerStorage.Tests.RunTests)() -> results` (Task 2), verdict line formats from Global Constraints.
- Produces: `./tools/run-unit-tests.sh` with exit codes 0 = pass, 1 = test failures, 2 = timeout/no verdict. This is the command every future story/commit gate runs.

- [ ] **Step 1: Write the headless entry script**

Create `tests/runner.server.luau` (passed to `run-in-roblox --script`; deliberately NOT mapped into the DataModel):

```lua
--!strict
-- Headless test entry — run-in-roblox executes this inside the built place:
--   run-in-roblox --place unit-place.rbxl --script tests/runner.server.luau
-- Delegates to ServerStorage.Tests.RunTests, then errors on failure so the
-- process exits non-zero. Error messages use the "[test-runner-entry]" prefix
-- so they can never double-match the driver's "[test-runner]" verdict regexes.
local ServerStorage = game:GetService("ServerStorage")

local TESTS_ROOT_TIMEOUT_SECONDS = 10
local testsRoot = ServerStorage:WaitForChild("Tests", TESTS_ROOT_TIMEOUT_SECONDS)
if testsRoot == nil then
    error(("[test-runner-entry] ServerStorage.Tests not found after %ds — check default.project.json"):format(
        TESTS_ROOT_TIMEOUT_SECONDS
    ))
end

local runTestsModule = testsRoot:WaitForChild("RunTests", TESTS_ROOT_TIMEOUT_SECONDS)
if runTestsModule == nil or not runTestsModule:IsA("ModuleScript") then
    error("[test-runner-entry] ServerStorage.Tests.RunTests missing or not a ModuleScript")
end

local runTests = require(runTestsModule) :: any
local results = runTests()

if results.failureCount > 0 then
    error(("[test-runner-entry] %d failure(s)"):format(results.failureCount))
elseif #results.errors > 0 then
    error(("[test-runner-entry] %d load/runtime error(s)"):format(#results.errors))
end
```

- [ ] **Step 2: Write the driver script**

Create `tools/run-unit-tests.sh`. This is the BuildAFishTank2 script with three adaptations: it builds from `default.project.json` (tests are mapped into the main project), the tests root is `ServerStorage.Tests`, and there is no integration-suite variant yet.

```bash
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
    done < <(find "$ROBLOX_LOG_DIR" -name '*_Studio_*.log' -newer "$MARKER" 2>/dev/null)
    return 1
}

# Whether ANY Studio log has appeared since we started — only used to tell a
# crashed/never-launched Studio apart from one that is still booting.
any_newer_log() {
    find "$ROBLOX_LOG_DIR" -name '*_Studio_*.log' -newer "$MARKER" 2>/dev/null | grep -q .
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
```

- [ ] **Step 3: Make it executable**

```bash
chmod +x tools/run-unit-tests.sh
```

- [ ] **Step 4: Run the gate — expect green**

Run: `./tools/run-unit-tests.sh` (in the background if long-running output tracking is preferred; it self-terminates).

Expected: verdict block shows `[test-runner] PASS — 2 test(s), 0 failures`, script prints `[run-unit-tests] PASS`, exit code 0. The count MUST be exactly 2 — a higher count means vendored `.spec` files leaked into discovery (a Global Constraints violation).

If exit code is 2: Studio may be logged out or the machine lacks Studio — report this as an environment blocker; do NOT claim tests pass.

- [ ] **Step 5: Prove the failure path — tamper, run, expect exit 1, restore**

Temporarily change `expect(1 + 1).to.equal(2)` to `expect(1 + 1).to.equal(3)` in `tests/unit/smoke/Smoke_sanity_test.luau`, then:

Run: `./tools/run-unit-tests.sh; echo "exit=$?"`
Expected: `exit=1` and a `[test-runner] 1 test(s) FAILED` verdict line.

Restore the assertion to `.to.equal(2)`, re-run, expect exit 0 again.

- [ ] **Step 6: Verify the interactive Studio session survived**

If an interactive Studio with the MCP plugin was open before Step 4, confirm the MCP plugin file is back in `~/Documents/Roblox/Plugins` (the EXIT trap restores it):

```bash
ls "$HOME/Documents/Roblox/Plugins" | grep -i mcp || echo "(no MCP plugin on this machine)"
```

- [ ] **Step 7: Commit**

```bash
git add tests/runner.server.luau tools/run-unit-tests.sh
git commit -m "feat: Add headless TestEZ gate (run-in-roblox driver + entry script)

Spec: docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 4: Test helpers — FakeDataStore stub

**Files:**
- Create: `tests/helpers/FakeDataStore.luau`
- Create: `tests/unit/smoke/FakeDataStore_behavior_test.luau`
- Modify: `default.project.json` (add `helpers` mapping inside the `Tests` folder entry)

**Interfaces:**
- Consumes: the gate from Task 3 (`./tools/run-unit-tests.sh`).
- Produces: `require(ServerStorage.Tests.helpers.FakeDataStore)` → class with `FakeDataStore.new(initial: { [string]: any }?): ClassType`, `:GetAsync(key: string): any`, `:SetAsync(key: string, value: any)`, and a public `calls: { { key: string, value: any } }` recording array. This is the seed pattern future tests copy when stubbing external services.

- [ ] **Step 1: Write the failing test**

Create `tests/unit/smoke/FakeDataStore_behavior_test.luau`:

```lua
--!strict
-- Tests for tests/helpers/FakeDataStore — the dependency-stub seed pattern.
-- Verifies the stub honors the DataStore call shape (colon methods) and records writes.
local ServerStorage = game:GetService("ServerStorage")

return function()
    local FakeDataStore = require(
        ServerStorage:WaitForChild("Tests"):WaitForChild("helpers"):WaitForChild("FakeDataStore")
    ) :: any

    describe("FakeDataStore", function()
        -- Serves canned initial data through GetAsync.
        it("test_get_returns_seeded_value", function()
            local store = FakeDataStore.new({ coins = 100 })
            expect(store:GetAsync("coins")).to.equal(100)
        end)

        -- Missing keys read as nil, matching real DataStore behavior.
        it("test_get_missing_key_returns_nil", function()
            local store = FakeDataStore.new()
            expect(store:GetAsync("ghost")).to.equal(nil)
        end)

        -- Writes are visible to subsequent reads and recorded for assertions.
        it("test_set_records_call_and_updates_value", function()
            local store = FakeDataStore.new()
            store:SetAsync("coins", 42)
            expect(store:GetAsync("coins")).to.equal(42)
            expect(#store.calls).to.equal(1)
            expect(store.calls[1].key).to.equal("coins")
            expect(store.calls[1].value).to.equal(42)
        end)

        -- Instances are independent — no shared state between cases.
        it("test_instances_are_isolated", function()
            local a = FakeDataStore.new({ coins = 1 })
            local b = FakeDataStore.new({ coins = 2 })
            a:SetAsync("coins", 99)
            expect(b:GetAsync("coins")).to.equal(2)
        end)
    end)
end
```

- [ ] **Step 2: Run the gate to verify the new test fails (module missing)**

Run: `./tools/run-unit-tests.sh; echo "exit=$?"`
Expected: `exit=1` — the new test module errors on require because `helpers/FakeDataStore` doesn't exist yet (surfaces as load/runtime errors or failures; either non-zero verdict is correct).

- [ ] **Step 3: Write the helper**

Create `tests/helpers/FakeDataStore.luau`:

```lua
--!strict
-- Test stub: in-memory DataStore double for unit tests. Real DataStores are
-- unavailable/rate-limited in headless Studio, and unit tests must never touch
-- them anyway. Matches the GlobalDataStore call shape (colon methods) and
-- records every write so tests can assert on interactions.
--
-- This is the seed pattern for stubbing any external service (remotes,
-- MarketplaceService, HttpService): a plain class satisfying the interface the
-- module under test uses, injected via constructor/parameter.
local FakeDataStore = {}
FakeDataStore.__index = FakeDataStore

export type Call = { key: string, value: any }
export type ClassType = typeof(setmetatable(
    {} :: {
        calls: { Call },
        _data: { [string]: any },
    },
    FakeDataStore
))

function FakeDataStore.new(initial: { [string]: any }?): ClassType
    local self = setmetatable({} :: any, FakeDataStore)
    self._data = initial or {}
    self.calls = {}
    return self
end

function FakeDataStore.GetAsync(self: ClassType, key: string): any
    return self._data[key]
end

function FakeDataStore.SetAsync(self: ClassType, key: string, value: any)
    table.insert(self.calls, { key = key, value = value })
    self._data[key] = value
end

return FakeDataStore
```

- [ ] **Step 4: Add the helpers mapping**

In `default.project.json`, extend the `Tests` entry (from Task 2) to:

```json
"Tests": {
    "$className": "Folder",
    "RunTests": { "$path": "tests/RunTests.luau" },
    "unit": { "$path": "tests/unit" },
    "helpers": { "$path": "tests/helpers" }
},
```

- [ ] **Step 5: Run the gate to verify everything passes**

Run: `./tools/run-unit-tests.sh; echo "exit=$?"`
Expected: `exit=0`, verdict `[test-runner] PASS — 6 test(s), 0 failures` (2 smoke + 4 FakeDataStore).

- [ ] **Step 6: Commit**

```bash
git add tests/helpers/FakeDataStore.luau tests/unit/smoke/FakeDataStore_behavior_test.luau default.project.json
git commit -m "feat: Add FakeDataStore test stub and helpers mapping

Spec: docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 5: Workflow documentation (`tests/README.md` + CLAUDE.md correction)

**Files:**
- Create: `tests/README.md`
- Modify: `CLAUDE.md` (one line in the Technology Stack section)

**Interfaces:**
- Consumes: everything built in Tasks 1–4 (documents it).
- Produces: the doc every future session reads before writing/running tests.

- [ ] **Step 1: Write `tests/README.md`**

Insert the actual selene warning-count baseline recorded in Task 1 where marked `<N>` below (that is the only substitution — everything else is verbatim):

````markdown
# Unit Tests — Workflow & Doctrine

TestEZ suite. One set of test files, two ways to run them.
Design: `docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md`.

## Run paths

### 1. In-Studio via MCP (primary, day-to-day iteration)

With Studio open and `rojo serve` syncing:

1. Start a Play session (MCP: `start_stop_play`).
2. Execute on the **server** DataModel (MCP: `execute_luau`):

   ```lua
   return require(game:GetService("ServerStorage").Tests.RunTests)()
   ```

   Narrow to one spec while iterating:

   ```lua
   return require(game:GetService("ServerStorage").Tests.RunTests)({ filter = "FakeDataStore" })
   ```

3. Read per-test lines + the `[test-runner]` verdict from the console
   (MCP: `get_console_output`). Structured totals are the return value.
4. Restart Play between runs when module-level state must reset — `require`
   caches modules per Play session.

Caveats: Play runs the live DataModel (including unsaved Studio edits) and the
game's entry scripts boot alongside the tests. Fine for iteration; the headless
gate is the authority.

### 2. Headless gate (authoritative — run before claiming work done)

```bash
./tools/run-unit-tests.sh
```

- Builds `unit-place.rbxl` from `default.project.json` (fresh place from the
  working tree), drives it with `run-in-roblox`, reads the verdict from the
  Studio log (the stdout relay is unreliable — see comments in the script).
- **Exit codes:** 0 = pass, 1 = test failures, 2 = timeout/no verdict
  (environment problem — Studio crashed/logged out — NOT a test failure).
- **Do NOT wrap in `timeout`** — the script has its own watchdog
  (`WATCH_TIMEOUT_SECONDS`, default 180s), a global lock, and cleanup traps.
- Full TestEZ failure trees live in the Studio log the script identified; grep
  the newest `~/Library/Logs/Roblox/*_Studio_*.log` for `_test` to locate
  failing assertions.
- The script temporarily stashes MCP plugin files during the run (they wedge
  run-in-roblox's relay) and restores them on exit. An already-open Studio
  keeps its loaded plugin in memory, so live MCP sessions survive.
- If the gate exits 2 repeatedly: fall back to `selene src/` + code review and
  say the tests were NOT executed. Never claim tests pass when they were only
  written.

## Writing tests

- **Location/naming:** `tests/unit/[system]/[System]_[feature]_test.luau`.
  Discovery is by the `_test` suffix — never `.spec` (vendored dependencies
  ship `.spec.luau` files that must not be collected).
- **Shape:** file returns `function() describe(...) it(...) end`; cases named
  `it("test_[scenario]_[expected]", ...)`; Arrange/Act/Assert; one behavior
  per case; behavior-based names.
- **Contract-first:** derive expected values from docstrings, names, callers,
  and design intent — never from observed output. A test that fails because
  the module is genuinely wrong is a SUCCESS: report it as a suspected bug
  (input, expected, actual). Never rewrite expectations to match wrong output,
  and never weaken/delete a valid assertion to go green.
- **Only ModuleScripts are testable.** Extract logic out of entry Scripts and
  LocalScripts to test it.
- **Isolation:** stub external services (DataStore, remotes, Marketplace,
  HttpService) with fakes from `tests/helpers/` — see `FakeDataStore.luau`
  for the seed pattern. Fresh instances per case; no dependence on execution
  order or other cases' state.
- **Determinism:** no `os.time`, `math.random`, `tick`, or real waits —
  inject or seed them.

## Environmental baseline

Headless Studio has no marketplace/asset/DataStore/HTTP access. Tests touching
those produce a STABLE set of environmental failures. Record that baseline here
when it first appears and diff subsequent runs against it — only NEW failures
are regressions. Never delete baseline tests to make the run green.

Current baseline: none — all tests pass in headless Studio.

## Lint gate (always available)

`selene src/` must report 0 errors. Warning baseline: <N> warnings — only NEW
warnings are regressions.
````

- [ ] **Step 2: Correct the stale Testing line in CLAUDE.md**

In `CLAUDE.md`'s Technology Stack section, replace:

```markdown
- **Testing**: Manual verification in Roblox Studio via `rojo serve` (no automated CI tests)
```

with:

```markdown
- **Testing**: TestEZ unit tests in `tests/` — run `./tools/run-unit-tests.sh` (headless gate, exit 0/1/2) or in-Studio via MCP (see `tests/README.md`). Manual verification in Studio for visual/feel work.
```

- [ ] **Step 3: Commit**

```bash
git add tests/README.md CLAUDE.md
git commit -m "docs: Add unit test workflow doc; correct stale CLAUDE.md testing line

Spec: docs/superpowers/specs/2026-08-07-unit-test-workflow-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 6: Verify the MCP in-Studio path (advisory — needs an open Studio)

**Files:** none (verification only).

**Interfaces:**
- Consumes: `RunTests` signature from Task 2; the mappings synced by `rojo serve`.
- Produces: confirmation that the primary daily loop works end-to-end.

- [ ] **Step 1: Confirm a Studio session with the MCP plugin is connected**

Use MCP `get_studio_state` (or `list_roblox_studios`). If no Studio/MCP session is available, mark this task SKIPPED — do not fake it — and tell the user to run it next time Studio is open: the check is Steps 2–4 below.

- [ ] **Step 2: Ensure rojo serve has synced the new mappings**

`rojo serve` must be running against `default.project.json` and the Studio session connected to it. Verify via MCP `search_game_tree` (or `inspect_instance`) that `ServerStorage.Tests.RunTests` and `ReplicatedStorage.Packages.testez` exist. If `Tests` is missing, the serve session predates the project.json change — reconnect the Rojo plugin session.

- [ ] **Step 3: Run the suite in Play**

1. MCP `start_stop_play` → start Play.
2. MCP `execute_luau` (server DataModel):

```lua
local results = require(game:GetService("ServerStorage").Tests.RunTests)()
return { successCount = results.successCount, failureCount = results.failureCount, errorCount = #results.errors }
```

Expected return: `successCount = 6, failureCount = 0, errorCount = 0`.

- [ ] **Step 4: Verify console output and the filter option**

1. MCP `get_console_output` — confirm the `[test-runner] PASS — 6 test(s), 0 failures` line and per-test lines are present.
2. MCP `execute_luau`:

```lua
local results = require(game:GetService("ServerStorage").Tests.RunTests)({ filter = "FakeDataStore" })
return results.successCount
```

Expected return: `4`.
3. MCP `start_stop_play` → stop Play.

- [ ] **Step 5: Report**

No commit (nothing changed). Report pass/fail/skipped status for this task to the user, including the exact counts observed.
