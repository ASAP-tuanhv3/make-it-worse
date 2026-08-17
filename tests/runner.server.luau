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
