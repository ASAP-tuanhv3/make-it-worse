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
