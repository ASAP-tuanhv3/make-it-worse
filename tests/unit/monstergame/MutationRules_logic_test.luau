--!strict
-- Unit tests for Mutation kind queries. These are what keep Passive mutations
-- out of the attack rotation: everything that schedules an attack filters the
-- installed list through getAttackIds first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationId)
local MutationKind = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationKind)
local MutationRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationRules)

return function()
    describe("MutationRules", function()
        it("test_mutationrules_attack_mutations_are_attack_kind", function()
            -- Assert: every mutation with a runner in Attacks/ reports Attack
            expect(MutationRules.getKind(MutationId.LaserEye)).to.equal(MutationKind.Attack)
            expect(MutationRules.getKind(MutationId.RocketLegs)).to.equal(MutationKind.Attack)
            expect(MutationRules.getKind(MutationId.BombBelly)).to.equal(MutationKind.Attack)
            expect(MutationRules.isAttack(MutationId.LaserEye)).to.equal(true)
        end)

        it("test_mutationrules_passive_mutations_are_not_attacks", function()
            -- Assert: passives must never be scheduled as attacks
            expect(MutationRules.getKind(MutationId.OverclockedLegs)).to.equal(MutationKind.Passive)
            expect(MutationRules.getKind(MutationId.StaticHide)).to.equal(MutationKind.Passive)
            expect(MutationRules.isAttack(MutationId.OverclockedLegs)).to.equal(false)
            expect(MutationRules.isAttack(MutationId.StaticHide)).to.equal(false)
        end)

        it("test_mutationrules_getattackids_keeps_only_attacks_in_order", function()
            -- Arrange: a mixed install order, oldest first
            local installed = {
                MutationId.StaticHide,
                MutationId.LaserEye,
                MutationId.OverclockedLegs,
                MutationId.BombBelly,
            }

            -- Act
            local attackIds = MutationRules.getAttackIds(installed)

            -- Assert: passives dropped, install order preserved
            expect(#attackIds).to.equal(2)
            expect(attackIds[1]).to.equal(MutationId.LaserEye)
            expect(attackIds[2]).to.equal(MutationId.BombBelly)
        end)

        it("test_mutationrules_getpassiveids_keeps_only_passives_in_order", function()
            -- Arrange
            local installed = {
                MutationId.StaticHide,
                MutationId.LaserEye,
                MutationId.OverclockedLegs,
            }

            -- Act
            local passiveIds = MutationRules.getPassiveIds(installed)

            -- Assert
            expect(#passiveIds).to.equal(2)
            expect(passiveIds[1]).to.equal(MutationId.StaticHide)
            expect(passiveIds[2]).to.equal(MutationId.OverclockedLegs)
        end)

        it("test_mutationrules_passive_only_install_yields_no_attacks", function()
            -- Arrange: a run whose every vote went passive
            local installed = { MutationId.StaticHide, MutationId.OverclockedLegs }

            -- Act
            local attackIds = MutationRules.getAttackIds(installed)

            -- Assert: the caller must handle an empty rotation, not crash
            expect(#attackIds).to.equal(0)
        end)
    end)
end
