--!strict
-- Unit tests for the pure mutation-vote resolution logic, including the
-- clearly-communicated tie rule: most votes wins; tie or no votes -> lower
-- danger wins; equal danger -> the first card wins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationId)
local resolveVote = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.resolveVote)

local DANGER_BY_MUTATION_ID = {
    [MutationId.LaserEye] = 1,
    [MutationId.RocketLegs] = 2,
    [MutationId.BombBelly] = 2,
}

return function()
    describe("resolveVote", function()
        it("test_resolvevote_majority_wins", function()
            -- Arrange
            local options = { MutationId.LaserEye, MutationId.RocketLegs }
            local votes = {
                [1] = MutationId.RocketLegs,
                [2] = MutationId.RocketLegs,
                [3] = MutationId.LaserEye,
            }

            -- Act
            local result = resolveVote(options, votes, DANGER_BY_MUTATION_ID)

            -- Assert
            expect(result.winnerMutationId).to.equal(MutationId.RocketLegs)
            expect(#result.winnerVoterUserIds).to.equal(2)
            expect(result.winnerVoterUserIds[1]).to.equal(1)
            expect(result.winnerVoterUserIds[2]).to.equal(2)
        end)

        it("test_resolvevote_tie_picks_lower_danger", function()
            -- Arrange
            local options = { MutationId.RocketLegs, MutationId.LaserEye }
            local votes = {
                [1] = MutationId.RocketLegs,
                [2] = MutationId.LaserEye,
            }

            -- Act
            local result = resolveVote(options, votes, DANGER_BY_MUTATION_ID)

            -- Assert: 1-1 tie -> Laser Eye (danger 1) beats Rocket Legs (danger 2)
            expect(result.winnerMutationId).to.equal(MutationId.LaserEye)
        end)

        it("test_resolvevote_no_votes_picks_lower_danger", function()
            -- Arrange
            local options = { MutationId.RocketLegs, MutationId.LaserEye }
            local votes: { [number]: any } = {}

            -- Act
            local result = resolveVote(options, votes, DANGER_BY_MUTATION_ID)

            -- Assert
            expect(result.winnerMutationId).to.equal(MutationId.LaserEye)
            expect(#result.winnerVoterUserIds).to.equal(0)
        end)

        it("test_resolvevote_tie_with_equal_danger_picks_first_option", function()
            -- Arrange: Bomb Belly and Rocket Legs are both danger 2
            local options = { MutationId.BombBelly, MutationId.RocketLegs }
            local votes = {
                [1] = MutationId.BombBelly,
                [2] = MutationId.RocketLegs,
            }

            -- Act
            local result = resolveVote(options, votes, DANGER_BY_MUTATION_ID)

            -- Assert
            expect(result.winnerMutationId).to.equal(MutationId.BombBelly)
        end)

        it("test_resolvevote_ignores_votes_for_unoffered_mutations", function()
            -- Arrange: a vote for Bomb Belly when it is not on the ballot
            local options = { MutationId.LaserEye, MutationId.RocketLegs }
            local votes = {
                [1] = MutationId.BombBelly,
                [2] = MutationId.RocketLegs,
            }

            -- Act
            local result = resolveVote(options, votes, DANGER_BY_MUTATION_ID)

            -- Assert
            expect(result.winnerMutationId).to.equal(MutationId.RocketLegs)
            expect(#result.winnerVoterUserIds).to.equal(1)
        end)
    end)
end
