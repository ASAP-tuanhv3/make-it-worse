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
    local loadErrors: { string } = {}
    for _, descendant in testsRoot:GetDescendants() do
        if
            descendant:IsA("ModuleScript")
            and descendant.Name:match("_test$") ~= nil
            and (filter == nil or descendant.Name:find(filter, 1, true) ~= nil)
        then
            local segments = { descendant.Name }
            local node = descendant.Parent
            while node ~= nil and node ~= testsRoot do
                table.insert(segments, node.Name)
                node = node.Parent
            end

            -- A load error (e.g. a syntax error) in a test module must not throw
            -- here — an unprotected require aborts the whole discovery loop before
            -- any verdict line prints, which the headless gate's watchdog then
            -- reports as a 180s timeout (exit 2, "environment problem") instead of
            -- a fast, genuine test failure. Collect it and fold it into the results
            -- below instead.
            local okRequire, methodOrErr = pcall(require, descendant)
            if not okRequire then
                table.insert(loadErrors, descendant:GetFullName() .. ": " .. tostring(methodOrErr))
            else
                table.insert(modules, {
                    method = methodOrErr :: any,
                    path = segments,
                    pathStringForSorting = table.concat(segments, "."),
                })
            end
        end
    end

    if #modules == 0 then
        warn("[test-runner] no '_test' modules matched under ServerStorage.Tests")
    end

    local plan = TestEZ.TestPlanner.createPlan(modules)
    local results = TestEZ.TestRunner.runPlan(plan)

    for _, loadError in loadErrors do
        warn("[test-runner] load error: " .. loadError)
        table.insert(results.errors, loadError)
    end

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
