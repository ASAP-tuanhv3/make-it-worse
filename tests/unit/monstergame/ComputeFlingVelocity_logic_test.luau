--!strict
-- Unit tests for the pure hit knockback math: players are launched straight
-- away from the hit's source point with an upward pop, scaled per cause, and
-- a player standing on top of the source is pushed backwards along their own
-- facing rather than straight up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local HitCause = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.HitCause)
local computeFlingVelocity = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.computeFlingVelocity)

local TOLERANCE = 0.001

local function expectClose(actual: number, expected: number)
    expect(math.abs(actual - expected) <= TOLERANCE).to.equal(true)
end

return function()
    describe("computeFlingVelocity", function()
        it("test_computeflingvelocity_pushes_away_from_source", function()
            -- Arrange: monster at the origin, player 4 studs east of it
            local config = GameConfig.Player

            -- Act
            local velocity = computeFlingVelocity(
                HitCause.Monster,
                Vector3.zero,
                Vector3.new(4, 3, 0),
                Vector3.new(0, 0, -1)
            )

            -- Assert: launched east (away), with the configured upward pop
            expectClose(velocity.X, config.FlingSpeedStuds)
            expectClose(velocity.Y, config.FlingUpSpeedStuds)
            expectClose(velocity.Z, 0)
        end)

        it("test_computeflingvelocity_ignores_height_difference", function()
            -- Arrange: bomb markers sit at Y = 0 while the player is above them
            local highPlayer = computeFlingVelocity(
                HitCause.Monster,
                Vector3.zero,
                Vector3.new(0, 40, 6),
                Vector3.new(0, 0, -1)
            )
            local groundPlayer = computeFlingVelocity(
                HitCause.Monster,
                Vector3.zero,
                Vector3.new(0, 0, 6),
                Vector3.new(0, 0, -1)
            )

            -- Assert: only the horizontal offset steers the launch
            expectClose(highPlayer.X, groundPlayer.X)
            expectClose(highPlayer.Y, groundPlayer.Y)
            expectClose(highPlayer.Z, groundPlayer.Z)
        end)

        it("test_computeflingvelocity_scales_by_cause", function()
            -- Arrange: the dash hits hardest, the beam softest
            local config = GameConfig.Player
            local source = Vector3.zero
            local playerPosition = Vector3.new(5, 0, 0)
            local look = Vector3.new(0, 0, -1)

            -- Act
            local dash = computeFlingVelocity(HitCause.RocketLegs, source, playerPosition, look)
            local beam = computeFlingVelocity(HitCause.LaserEye, source, playerPosition, look)

            -- Assert
            local dashMultiplier = config.FlingSpeedMultiplierByCause[HitCause.RocketLegs]
            local beamMultiplier = config.FlingSpeedMultiplierByCause[HitCause.LaserEye]
            expectClose(dash.X, config.FlingSpeedStuds * dashMultiplier)
            expectClose(beam.X, config.FlingSpeedStuds * beamMultiplier)
            expect(dash.Magnitude > beam.Magnitude).to.equal(true)
        end)

        it("test_computeflingvelocity_uses_facing_when_standing_on_source", function()
            -- Arrange: player is inside the monster's body, no offset to push along
            local config = GameConfig.Player

            -- Act: facing north (-Z), so the launch goes south (+Z)
            local velocity = computeFlingVelocity(
                HitCause.Monster,
                Vector3.new(10, 0, 10),
                Vector3.new(10, 0, 10),
                Vector3.new(0, 0, -1)
            )

            -- Assert
            expectClose(velocity.X, 0)
            expectClose(velocity.Z, config.FlingSpeedStuds)
            expectClose(velocity.Y, config.FlingUpSpeedStuds)
        end)

        it("test_computeflingvelocity_falls_back_when_facing_is_degenerate", function()
            -- Arrange: no offset and a straight-up facing (nothing horizontal to use)
            local config = GameConfig.Player

            -- Act
            local velocity = computeFlingVelocity(
                HitCause.Monster,
                Vector3.zero,
                Vector3.zero,
                Vector3.new(0, 1, 0)
            )

            -- Assert: still travels horizontally rather than popping in place
            expectClose(velocity.Magnitude, Vector3.new(config.FlingSpeedStuds, config.FlingUpSpeedStuds, 0).Magnitude)
            expect(Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 0).to.equal(true)
        end)
    end)
end
