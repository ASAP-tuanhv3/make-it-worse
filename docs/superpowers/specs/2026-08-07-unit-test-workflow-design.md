# Unit Test Workflow — Design Spec

**Date:** 2026-08-07
**Status:** Approved (pending implementation)
**References:** Roblox Studio MCP `rbx-unit-test` skill; BuildAFishTank2 headless TestEZ handoff doc; `.claude/rules/test-standards.md`; `.claude/docs/coding-standards.md`

## Overview

This repo mandates TestEZ unit tests as a blocking gate for Logic stories but ships zero
test infrastructure: no `tests/` directory, no runner, and TestEZ declared in `wally.toml`
but (until this work) not installed. This spec defines a hybrid workflow: **one TestEZ
suite** in `tests/`, runnable two ways — an **in-Studio MCP path** for fast day-to-day
iteration (the developer always has Studio open with `rojo serve` and the MCP plugin
connected) and a **headless `run-in-roblox` gate** that produces a machine-readable
exit code for pre-commit verification, story-done checks, and sessions where Studio
is unavailable.

## Goals

- A single test suite, written once, executed identically by both run paths.
- Sub-10-second red/green iteration during live Studio sessions via MCP
  (`start_stop_play` → `execute_luau` → `get_console_output`).
- An authoritative CLI gate with exit codes (0 = pass, 1 = fail, 2 = no verdict) that
  Claude can run autonomously, ported from the hardened BuildAFishTank2 driver script.
- Test-quality doctrine (contract-first, isolation, determinism) codified in-repo so
  every future session writes tests the same way.

## Non-goals (deferred)

- Integration test suite (`tests/integration/`) — deferred until the first integration
  test exists. The runner and layout accommodate it without redesign.
- CI configuration — requires a self-hosted runner with a logged-in Studio; out of scope.
- `tools/run-tests.sh` full-suite wrapper — pointless until integration tests exist.

## Current state (audited 2026-08-07)

- Framework: TestEZ 0.4.1 declared in `wally.toml`; installed to `Packages/` during this
  work after fixing `package_dir` (was `src/shared` — nonexistent, contradicted CLAUDE.md).
- `Packages/` is gitignored; `wally.lock` is committed. `*.rbxl` is gitignored, which
  covers the headless test build artifact.
- Toolchain binaries (rojo 7.5.1-uplift, selene 0.26.1, wally 0.3.2, run-in-roblox 0.3.0)
  resolve from `~/.rokit/bin`. `aftman.toml` is the manifest rokit reads; it does not yet
  pin `run-in-roblox`.
- No `selene.toml` exists, so the lint gate cannot run.
- Only `.spec.luau` files in the repo are vendored dependencies' own tests (Freeze, t) —
  not part of our suite and not run by our runner (discovery uses the `_test` suffix
  precisely to avoid picking them up).

## Design

### 1. Prerequisites (repo fixes)

| Fix | File | Detail |
|---|---|---|
| Wally install dir | `wally.toml` | `package_dir = "Packages"` — **done** |
| Packages in DataModel | `default.project.json` | Add `"Packages": { "$path": "Packages" }` under `ReplicatedStorage` |
| Pin runner tool | `aftman.toml` | `run-in-roblox = "rojo-rbx/run-in-roblox@0.3.0"` |
| Lint config | `selene.toml` (new) | `std = "roblox"`; exclude `Packages/` and `src/ReplicatedStorage/Dependencies/` (vendored) |

Require path for the framework becomes `ReplicatedStorage.Packages.testez`, matching
CLAUDE.md's documented `Packages.*` convention.

### 2. One project file, two runners

Tests are mapped into `default.project.json` — the same file used for `rojo serve` and
for the headless build — under `ServerStorage.Tests` (ServerStorage never replicates to
clients). No separate test project JSON. Explicit folder mapping keeps the headless
entry script out of the DataModel:

```json
"ServerStorage": {
    "$ignoreUnknownInstances": true,
    "$path": "src/ServerStorage",
    "Tests": {
        "$className": "Folder",
        "RunTests": { "$path": "tests/RunTests.luau" },
        "unit":     { "$path": "tests/unit" },
        "helpers":  { "$path": "tests/helpers" }
    }
}
```

Trade-off (accepted): tests bake into published places. Harmless — server-only, small,
and strippable by a future publish step if it ever matters.

### 3. Shared runner module — `tests/RunTests.luau`

A ModuleScript (synced to `ServerStorage.Tests.RunTests`) that is the single source of
truth for discovery, execution, and verdict formatting. Both run paths call it.

- Discovers every ModuleScript named `*_test` under `ServerStorage.Tests` (custom
  discovery via `TestEZ.TestPlanner.createPlan`, NOT `TestBootstrap:run` — TestBootstrap
  hardcodes the `.spec` suffix, which would collect vendored dependency specs and miss
  our `_test` files).
- Accepts an optional options table: `{ filter: string? }` — substring match on module
  name, for narrowing to one spec while iterating.
- Reports via `TestEZ.Reporters.TextReporter`, then prints load-bearing verdict lines
  (greppable by the headless driver):
  - `[test-runner] PASS — N test(s), 0 failures`
  - `[test-runner] N test(s) FAILED` / `[test-runner] N load/runtime error(s)`
- Returns the results table (success/failure counts) so the MCP path gets structured
  data back from `execute_luau`.

### 4. Headless gate — `tests/runner.server.luau` + `tools/run-unit-tests.sh`

**`tests/runner.server.luau`** (the `run-in-roblox --script` entry; never synced into
the place): waits for `ServerStorage.Tests` with a bounded timeout, calls
`require(ServerStorage.Tests.RunTests)()`, and `error()`s on any failure so the process
exits non-zero.

**`tools/run-unit-tests.sh`** — ported from BuildAFishTank2 with three adaptations:
builds `unit-place.rbxl` from `default.project.json` (no test-specific project), the
tests root is `ServerStorage.Tests`, and there is no integration variant yet. All
hardening carries over verbatim, because every failure mode it guards against exists on
this machine too:

- **Global lock** (`/tmp/roblox-unit-tests.lock`) with stale-owner stealing — serializes
  concurrent runs (worktrees) that would otherwise pkill each other.
- **MCP plugin stash** — moves `MCP*Plugin.rbxm(x)` out of `~/Documents/Roblox/Plugins`
  for the run and restores on EXIT, with self-heal for kill -9'd prior runs. Critical
  here: the developer *always* has the MCP plugin installed, and it saturates
  HttpService in the headless Studio, wedging run-in-roblox's relay. The already-open
  interactive Studio keeps its loaded plugin in memory, so the live MCP session
  survives the stash window.
- **Stale process/port cleanup** (port 50312) + leftover injected-plugin sweep.
- **Verdict-from-Studio-log watching** — run-in-roblox 0.3.0's stdout relay can hang
  forever even on green runs; the script backgrounds it, finds the Studio log containing
  our verdict line (correct even with multiple Studio windows open — the interactive
  session is always running here), and exits on the verdict. 180s watchdog
  (`WATCH_TIMEOUT_SECONDS` override). Never wrap the script in `timeout`.
- **Exit codes:** 0 = pass, 1 = test failures, 2 = timeout/no verdict (environment
  problem, not a test failure).

### 5. MCP iteration path (primary daily loop)

With `rojo serve` syncing and Studio open:

1. Ensure files are saved/synced (rojo serve is live).
2. `start_stop_play` → start a Play session.
3. `execute_luau` (server DataModel):
   `return require(game:GetService("ServerStorage").Tests.RunTests)({ filter = "SoundManager" })`
   (omit options to run everything).
4. Read per-test lines and the `[test-runner]` verdict from `get_console_output`;
   structured totals come back as the `execute_luau` return value.
5. Iterate; stop Play when done. Restart Play between runs when module-level state
   must reset (`require` caches per session).

Caveats: a Play run executes the live DataModel (including unsaved Studio edits), and
the game's entry scripts boot alongside tests. Both are accepted for iteration speed —
the headless gate is the authority because it builds a fresh place from the committed
working tree.

### 6. Test conventions (doctrine, codified in `tests/README.md`)

From `.claude/rules/test-standards.md` + the `rbx-unit-test` skill:

- **Layout/naming:** `tests/unit/[system]/[System]_[feature]_test.luau`; cases
  `it("test_[scenario]_[expected]", ...)`; Arrange/Act/Assert; one behavior per case.
- **Contract-first:** derive expectations from docstrings, names, callers, and design
  intent — never from observed output. A test failing because the module is wrong is
  reported as a suspected bug (input, expected, actual), never rewritten to pass.
- **Isolation:** only ModuleScripts are testable — extract logic from entry Scripts to
  test it. Stub DataStore/remotes/HttpService with fakes from `tests/helpers/`
  (fake-store pattern from the skill). Fresh instances per case; no reliance on
  execution order or state from other cases.
- **Determinism:** no `os.time`/`math.random`/`tick`/real waits — inject or seed.
- **Environmental baseline:** headless Studio lacks marketplace/DataStore/HTTP access.
  Tests touching those produce stable environmental failures; record the baseline once
  and treat only NEW failures as regressions. Never delete baseline tests to go green.
- **Fallback discipline:** if the headless runner is flaky (logged-out Studio), fall
  back to `selene src/` + review and say so — never claim tests pass when they were
  only written, not executed.

### 7. Deliverables

1. `default.project.json` — Packages mapping + `ServerStorage.Tests` mapping
2. `aftman.toml` — `run-in-roblox` pin
3. `selene.toml` — new
4. `tests/RunTests.luau` — shared runner module
5. `tests/runner.server.luau` — headless entry
6. `tests/unit/smoke/Smoke_sanity_test.luau` — pipeline-validation test (trivial
   assertions + one require of a real shared module)
7. `tests/helpers/` — seeded with the fake-DataStore stub pattern
8. `tests/README.md` — workflow + doctrine doc (both run paths, exit codes, baseline)
9. `tools/run-unit-tests.sh` — headless driver (executable)

## Acceptance criteria

- `./tools/run-unit-tests.sh` exits 0 with the smoke test passing, with the interactive
  Studio session left open and MCP-functional afterward.
- Making the smoke test assert a falsehood → exit 1; reverting → exit 0.
- The MCP path runs the same suite in an open Studio session and returns totals from
  `execute_luau`, with verdict lines visible in `get_console_output`.
- `selene src/` runs with 0 errors (warning count recorded as baseline).
- Vendored `.spec.luau` files (Freeze, t) are NOT collected by the runner.
- `rojo serve` + normal gameplay in Studio are unaffected by the new mappings.

## Risks / known issues

- **run-in-roblox opens a second Studio window** during gate runs while the interactive
  one is open. The verdict-log detection handles multiple windows; the script kills only
  processes it owns (plus stale run-in-roblox instances — acceptable, they're always ours).
- **MCP plugin stash window:** a headless run temporarily removes the MCP plugin file;
  a Studio *launched during that window* would lack MCP until restored. Accepted (rare,
  self-healing).
- **Entry scripts boot in the test place** (ProfileStore in mock mode, etc.). Tolerated;
  if boot noise or side effects ever pollute results, add a boot gate keyed on a test
  marker in a follow-up.
