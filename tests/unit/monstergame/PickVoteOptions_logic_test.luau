--!strict
-- Unit tests for ballot building: right number of cards, nothing already
-- installed, always one Attack and one Passive to choose between, and the same
-- seed always builds the same ballot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationId)
local MutationRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MutationRules)
local pickVoteOptions = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.pickVoteOptions)

local FULL_POOL: { MutationId.EnumType } = {
    MutationId.LaserEye,
    MutationId.RocketLegs,
    MutationId.BombBelly,
    MutationId.OverclockedLegs,
    MutationId.StaticHide,
}

local function countOccurrences(options: { MutationId.EnumType }, wanted: MutationId.EnumType): number
    local count = 0
    for _, mutationId in options do
        if mutationId == wanted then
            count += 1
        end
    end
    return count
end

return function()
    describe("pickVoteOptions", function()
        it("test_pickvoteoptions_returns_requested_option_count", function()
            -- Arrange: nothing installed yet, five in the pool
            local random = Random.new(1234)

            -- Act
            local options = pickVoteOptions(FULL_POOL, {}, 3, random)

            -- Assert
            expect(#options).to.equal(3)
        end)

        it("test_pickvoteoptions_never_offers_an_installed_mutation", function()
            -- Arrange: two rounds' worth already bolted on
            local installed = { MutationId.LaserEye, MutationId.StaticHide }

            -- Act + Assert: try many seeds, none may re-offer an installed part
            for seed = 1, 50 do
                local options = pickVoteOptions(FULL_POOL, installed, 3, Random.new(seed))
                expect(countOccurrences(options, MutationId.LaserEye)).to.equal(0)
                expect(countOccurrences(options, MutationId.StaticHide)).to.equal(0)
            end
        end)

        it("test_pickvoteoptions_never_repeats_a_mutation_on_one_ballot", function()
            -- Act + Assert: every card on a ballot is a distinct mutation
            for seed = 1, 50 do
                local options = pickVoteOptions(FULL_POOL, {}, 3, Random.new(seed))
                for _, mutationId in options do
                    expect(countOccurrences(options, mutationId)).to.equal(1)
                end
            end
        end)

        it("test_pickvoteoptions_ballot_always_mixes_attack_and_passive", function()
            -- Act + Assert: a vote is never all-attack or all-passive, so there
            -- is always a real trade-off on the card table
            for seed = 1, 50 do
                local options = pickVoteOptions(FULL_POOL, {}, 3, Random.new(seed))
                expect(#MutationRules.getAttackIds(options) > 0).to.equal(true)
                expect(#MutationRules.getPassiveIds(options) > 0).to.equal(true)
            end
        end)

        it("test_pickvoteoptions_offers_all_candidates_when_pool_runs_low", function()
            -- Arrange: only two mutations left uninstalled
            local installed = { MutationId.LaserEye, MutationId.RocketLegs, MutationId.StaticHide }

            -- Act
            local options = pickVoteOptions(FULL_POOL, installed, 3, Random.new(7))

            -- Assert: both remaining are offered, even though 3 were asked for
            expect(#options).to.equal(2)
            expect(countOccurrences(options, MutationId.BombBelly)).to.equal(1)
            expect(countOccurrences(options, MutationId.OverclockedLegs)).to.equal(1)
        end)

        it("test_pickvoteoptions_last_mutation_returns_single_option", function()
            -- Arrange: the auto-attach case — one candidate left
            local installed = {
                MutationId.LaserEye,
                MutationId.RocketLegs,
                MutationId.BombBelly,
                MutationId.StaticHide,
            }

            -- Act
            local options = pickVoteOptions(FULL_POOL, installed, 3, Random.new(9))

            -- Assert
            expect(#options).to.equal(1)
            expect(options[1]).to.equal(MutationId.OverclockedLegs)
        end)

        it("test_pickvoteoptions_empty_pool_returns_no_options", function()
            -- Arrange: everything installed
            local options = pickVoteOptions(FULL_POOL, FULL_POOL, 3, Random.new(11))

            -- Assert: the caller skips the vote entirely
            expect(#options).to.equal(0)
        end)

        it("test_pickvoteoptions_same_seed_builds_same_ballot", function()
            -- Act: identical inputs, identical seeds
            local first = pickVoteOptions(FULL_POOL, {}, 3, Random.new(2026))
            local second = pickVoteOptions(FULL_POOL, {}, 3, Random.new(2026))

            -- Assert: ballots ride the run's seed, so a run is reproducible
            expect(#first).to.equal(#second)
            for index, mutationId in first do
                expect(second[index]).to.equal(mutationId)
            end
        end)

        it("test_pickvoteoptions_two_card_ballot_still_mixes_kinds", function()
            -- Arrange: the narrower ballot the arena-style vote uses
            for seed = 1, 30 do
                local options = pickVoteOptions(FULL_POOL, {}, 2, Random.new(seed))

                -- Assert
                expect(#options).to.equal(2)
                expect(#MutationRules.getAttackIds(options)).to.equal(1)
                expect(#MutationRules.getPassiveIds(options)).to.equal(1)
            end
        end)
    end)
end
