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

`selene src/` must report 0 errors. Warning baseline: 6 warnings — only NEW
warnings are regressions.
    (5x unused_variable: Players in UIExampleHud.luau, index in
    findFirstChildWithAttribute.luau, AnalyticsService in CustomAnalytics.luau,
    player in Stage1FtueStage.luau, player in Stage2FtueStage.luau;
    1x roblox_manual_fromscale_or_fromoffset in UIExampleHud.luau)
