--!strict
-- Unit tests for how fast the monster is at any moment: the precedence
-- between venting, chasing, rushing a relay call, and prowling, and the rule
-- that speed sources never stack — the fastest single one wins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local MonsterSpeedRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MonsterSpeedRules)

local BASE = GameConfig.Monster.WalkSpeedStuds
local EPSILON = 1e-6

-- Every flag off; each test turns on only what it is about.
local function input(overrides: { [string]: boolean }): MonsterSpeedRules.InputType
    local base = {
        isVenting = false,
        isChasing = false,
        isRushingCall = false,
        hasRocketLegs = false,
        hasOverclockedLegs = false,
    }
    for key, value in overrides do
        base[key] = value
    end
    return base :: any
end

local function expectClose(actual: number, expected: number)
    expect(math.abs(actual - expected) < EPSILON).to.equal(true)
end

return function()
    describe("MonsterSpeedRules.compute", function()
        it("test_compute_chasing_uses_the_base_walk_speed", function()
            expectClose(MonsterSpeedRules.compute(input({ isChasing = true })), BASE)
        end)

        it("test_compute_prowling_is_slower_than_chasing", function()
            -- Arrange / Act
            local prowling = MonsterSpeedRules.compute(input({}))

            -- Assert
            expectClose(prowling, BASE * GameConfig.Monster.PatrolSpeedMultiplier)
            expect(prowling < BASE).to.equal(true)
        end)

        it("test_compute_venting_stops_it_dead_even_while_chasing", function()
            -- Overclocked Legs' vent outranks everything, including a chase.
            expectClose(MonsterSpeedRules.compute(input({ isVenting = true, isChasing = true })), 0)
        end)

        it("test_compute_venting_stops_it_dead_even_mid_rush", function()
            expectClose(MonsterSpeedRules.compute(input({ isVenting = true, isRushingCall = true })), 0)
        end)

        it("test_compute_rocket_legs_scales_the_chase", function()
            expectClose(
                MonsterSpeedRules.compute(input({ isChasing = true, hasRocketLegs = true })),
                BASE * GameConfig.Monster.RocketSpeedMultiplier
            )
        end)

        it("test_compute_overclocked_legs_replaces_the_chase_speed", function()
            expectClose(
                MonsterSpeedRules.compute(input({ isChasing = true, hasOverclockedLegs = true })),
                GameConfig.OverclockedLegs.ChaseSpeedStuds
            )
        end)

        it("test_compute_speed_sources_never_stack", function()
            -- The invariant: two speed mutations at once yield the faster one,
            -- not their product.
            local both = MonsterSpeedRules.compute(input({
                isChasing = true,
                hasRocketLegs = true,
                hasOverclockedLegs = true,
            }))

            expectClose(both, GameConfig.OverclockedLegs.ChaseSpeedStuds)
            expect(both < BASE * GameConfig.Monster.RocketSpeedMultiplier * GameConfig.OverclockedLegs.ChaseSpeedStuds)
                .to.equal(true)
        end)

        it("test_compute_rushing_a_call_uses_the_rush_speed", function()
            expectClose(MonsterSpeedRules.compute(input({ isRushingCall = true })), GameConfig.Relay.RushSpeedStuds)
        end)

        it("test_compute_rushing_matches_a_sprinting_player", function()
            -- The tuning tie the rush is built on: sprinting holds distance
            -- from an incoming rush, but never gains any.
            expectClose(GameConfig.Relay.RushSpeedStuds, GameConfig.Stamina.SprintSpeedStuds)
        end)

        it("test_compute_rushing_is_far_faster_than_prowling", function()
            -- Regression guard: a called monster used to inherit the patrol
            -- multiplier and amble over slower than a walking player.
            local rushing = MonsterSpeedRules.compute(input({ isRushingCall = true }))
            local prowling = MonsterSpeedRules.compute(input({}))

            expect(rushing > prowling).to.equal(true)
            expect(rushing > GameConfig.Stamina.WalkSpeedStuds).to.equal(true)
        end)

        it("test_compute_rocket_legs_does_not_slow_a_rush", function()
            -- max(), not replace: whichever is faster wins.
            expectClose(
                MonsterSpeedRules.compute(input({ isRushingCall = true, hasRocketLegs = true })),
                math.max(GameConfig.Relay.RushSpeedStuds, BASE * GameConfig.Monster.RocketSpeedMultiplier)
            )
        end)

        it("test_compute_chasing_outranks_a_rush_flag", function()
            -- Seeing somebody ends the rush: the chase speed is what applies,
            -- not the rush speed, even if both flags arrive on the same tick.
            expectClose(MonsterSpeedRules.compute(input({ isChasing = true, isRushingCall = true })), BASE)
        end)
    end)
end
