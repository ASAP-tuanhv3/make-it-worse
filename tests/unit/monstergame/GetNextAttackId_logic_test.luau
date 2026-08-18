--!strict
-- Unit tests for the monster's pure attack scheduling rules:
-- newest mutation attacks first, never the same attack twice in a row with
-- two installed, and a single mutation simply attacks again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationId)
local getNextAttackId = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.getNextAttackId)

return function()
    describe("getNextAttackId", function()
        it("test_getnextattackid_newest_mutation_attacks_first", function()
            -- Arrange: Laser Eye installed round 1, Bomb Belly just attached
            local installed = { MutationId.LaserEye, MutationId.BombBelly }

            -- Act
            local nextAttackId = getNextAttackId(installed, nil)

            -- Assert
            expect(nextAttackId).to.equal(MutationId.BombBelly)
        end)

        it("test_getnextattackid_alternates_between_two_mutations", function()
            -- Arrange
            local installed = { MutationId.LaserEye, MutationId.RocketLegs }

            -- Act
            local afterRocket = getNextAttackId(installed, MutationId.RocketLegs)
            local afterLaser = getNextAttackId(installed, MutationId.LaserEye)

            -- Assert: never the same attack twice in a row
            expect(afterRocket).to.equal(MutationId.LaserEye)
            expect(afterLaser).to.equal(MutationId.RocketLegs)
        end)

        it("test_getnextattackid_single_mutation_repeats", function()
            -- Arrange: round 1 has only one installed mutation
            local installed = { MutationId.LaserEye }

            -- Act
            local firstAttack = getNextAttackId(installed, nil)
            local secondAttack = getNextAttackId(installed, MutationId.LaserEye)

            -- Assert
            expect(firstAttack).to.equal(MutationId.LaserEye)
            expect(secondAttack).to.equal(MutationId.LaserEye)
        end)
    end)
end
