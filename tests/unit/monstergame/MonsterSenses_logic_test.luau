--!strict
-- Unit tests for the monster's perception and alert state machine: what it
-- can sense (cone, range, line of sight, close-range awareness) and how it
-- moves between patrolling, chasing, and investigating a lost target.
-- Also covers the per-senser config used by the Third Eye mutation, whose
-- detached eye reuses this same geometry with wider, shorter sight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local MonsterAlertMode = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MonsterAlertMode)
local MonsterSenses = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MonsterSenses)

local SIGHTED, BLOCKED = true, false
local SENSED, UNSEEN = true, false
local REACHED, NOT_REACHED = true, false

local ORIGIN = Vector3.new(0, 0, 0)
local FACING_NORTH = Vector3.new(0, 0, -1) -- the monster looks down -Z
local TICK_SECONDS = 0.1

-- A point `distance` studs from the origin, `degrees` off the facing direction
-- (positive turns toward +X). Y is deliberately non-zero: sensing is flat.
local function pointOffFacing(distance: number, degrees: number): Vector3
    local radians = math.rad(degrees)
    return Vector3.new(math.sin(radians) * distance, 7, -math.cos(radians) * distance)
end

return function()
    describe("MonsterSenses.canSense", function()
        it("test_cansense_player_ahead_within_range_is_sensed", function()
            -- Arrange
            local target = pointOffFacing(GameConfig.Monster.SightRangeStuds / 2, 0)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)).to.equal(true)
        end)

        it("test_cansense_without_line_of_sight_is_never_sensed", function()
            -- Arrange: dead ahead and very close, but a wall is in the way
            local target = pointOffFacing(2, 0)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, BLOCKED)).to.equal(false)
        end)

        it("test_cansense_player_beyond_sight_range_is_not_sensed", function()
            -- Arrange
            local target = pointOffFacing(GameConfig.Monster.SightRangeStuds + 1, 0)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)).to.equal(false)
        end)

        it("test_cansense_player_behind_is_not_sensed", function()
            -- Arrange: directly behind, well inside sight range
            local target = pointOffFacing(GameConfig.Monster.SightRangeStuds / 2, 180)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)).to.equal(false)
        end)

        it("test_cansense_player_behind_but_adjacent_is_felt", function()
            -- Arrange: behind it, but inside the close-range awareness radius
            local target = pointOffFacing(GameConfig.Monster.ProximitySenseRadiusStuds - 1, 180)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)).to.equal(true)
        end)

        it("test_cansense_inside_cone_edge_is_sensed", function()
            -- Arrange: one degree inside the half-cone, past the awareness radius
            local halfCone = GameConfig.Monster.SightConeDegrees / 2
            local target = pointOffFacing(GameConfig.Monster.SightRangeStuds / 2, halfCone - 1)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)).to.equal(true)
        end)

        it("test_cansense_outside_cone_edge_is_not_sensed", function()
            -- Arrange: one degree outside the same half-cone
            local halfCone = GameConfig.Monster.SightConeDegrees / 2
            local target = pointOffFacing(GameConfig.Monster.SightRangeStuds / 2, halfCone + 1)

            -- Act / Assert
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)).to.equal(false)
        end)
    end)

    describe("MonsterSenses.canSense with a Third Eye sense config", function()
        it("test_cansense_third_eye_uses_its_own_shorter_range", function()
            -- Arrange: dead ahead, past the eye's range but inside the body's
            local target = pointOffFacing(GameConfig.ThirdEye.SightRangeStuds + 5, 0)

            -- Act
            local bodySensed = MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)
            local eyeSensed = MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED, GameConfig.ThirdEye)

            -- Assert: the eye is outranged where the body is not
            expect(bodySensed).to.equal(true)
            expect(eyeSensed).to.equal(false)
        end)

        it("test_cansense_third_eye_uses_its_own_wider_cone", function()
            -- Arrange: off to the side, inside the eye's cone but outside the
            -- body's, and within both sight ranges
            local sideAngle = GameConfig.Monster.SightConeDegrees / 2
                + (GameConfig.ThirdEye.SightConeDegrees / 2 - GameConfig.Monster.SightConeDegrees / 2) / 2
            local distance = GameConfig.ThirdEye.SightRangeStuds / 2
            local target = pointOffFacing(distance, sideAngle)

            -- Act
            local bodySensed = MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED)
            local eyeSensed = MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, SIGHTED, GameConfig.ThirdEye)

            -- Assert: the eye catches a flank the body misses
            expect(bodySensed).to.equal(false)
            expect(eyeSensed).to.equal(true)
        end)

        it("test_cansense_third_eye_still_needs_line_of_sight", function()
            -- Arrange: right next to it, but behind a wall
            local target = pointOffFacing(2, 0)

            -- Act / Assert: walls hide you from the eye exactly as from the body
            expect(MonsterSenses.canSense(ORIGIN, FACING_NORTH, target, BLOCKED, GameConfig.ThirdEye))
                .to.equal(false)
        end)
    end)

    describe("MonsterSenses.step", function()
        it("test_step_new_state_starts_on_patrol", function()
            -- Act
            local state = MonsterSenses.newState()

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Patrol)
            expect(state.graceRemaining).to.equal(0)
        end)

        it("test_step_sensing_a_player_while_patrolling_starts_the_chase", function()
            -- Act
            local state = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Chase)
        end)

        it("test_step_losing_sight_while_chasing_starts_investigating", function()
            -- Arrange
            local chasing = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)

            -- Act
            local state = MonsterSenses.step(chasing, TICK_SECONDS, UNSEEN, NOT_REACHED)

            -- Assert: the full grace window opens, undiminished by this tick
            expect(state.mode).to.equal(MonsterAlertMode.Investigate)
            expect(state.graceRemaining).to.equal(GameConfig.Monster.LoseSightGraceSeconds)
        end)

        it("test_step_investigation_expires_back_to_patrol", function()
            -- Arrange
            local state = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)
            state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)

            -- Act: burn just past the grace window without ever arriving
            local elapsed = 0
            while elapsed < GameConfig.Monster.LoseSightGraceSeconds + TICK_SECONDS do
                state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)
                elapsed += TICK_SECONDS
            end

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Patrol)
            expect(state.graceRemaining).to.equal(0)
        end)

        it("test_step_investigation_holds_while_grace_remains", function()
            -- Arrange
            local state = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)
            state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)

            -- Act: one tick short of the grace window
            local elapsed = 0
            while elapsed < GameConfig.Monster.LoseSightGraceSeconds - (2 * TICK_SECONDS) do
                state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)
                elapsed += TICK_SECONDS
            end

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Investigate)
            expect(state.graceRemaining > 0).to.equal(true)
        end)

        it("test_step_reaching_the_last_known_position_gives_up_to_patrol", function()
            -- Arrange
            local state = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)
            state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)

            -- Act: nothing there when it arrives, long before the grace expires
            state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, REACHED)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Patrol)
        end)

        it("test_step_resighting_during_investigation_resumes_the_chase", function()
            -- Arrange
            local state = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)
            state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)

            -- Act
            state = MonsterSenses.step(state, TICK_SECONDS, SENSED, NOT_REACHED)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Chase)
            expect(state.graceRemaining).to.equal(GameConfig.Monster.LoseSightGraceSeconds)
        end)

        it("test_step_never_mutates_the_previous_state", function()
            -- Arrange
            local patrolling = MonsterSenses.newState()

            -- Act
            MonsterSenses.step(patrolling, TICK_SECONDS, SENSED, NOT_REACHED)

            -- Assert
            expect(patrolling.mode).to.equal(MonsterAlertMode.Patrol)
            expect(patrolling.graceRemaining).to.equal(0)
        end)
    end)

    describe("MonsterSenses.lure", function()
        local LURE_SECONDS = GameConfig.Relay.SummonGraceSeconds

        it("test_lure_while_patrolling_starts_investigating_with_the_given_grace", function()
            -- Arrange
            local patrolling = MonsterSenses.newState()

            -- Act: a relay hold calls it to a point it has never seen a player at
            local state = MonsterSenses.lure(patrolling, LURE_SECONDS)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Investigate)
            expect(state.graceRemaining).to.equal(LURE_SECONDS)
        end)

        it("test_lure_grace_outlasts_a_normal_lost_sight_investigation", function()
            -- The call has to survive the walk across a chamber, so it must be
            -- the longer of the two windows or the monster gives up en route.

            -- Act / Assert
            expect(LURE_SECONDS > GameConfig.Monster.LoseSightGraceSeconds).to.equal(true)
        end)

        it("test_lure_while_chasing_is_ignored", function()
            -- Arrange: it already has someone in its sights
            local chasing = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)

            -- Act: the bell rings somewhere else
            local state = MonsterSenses.lure(chasing, LURE_SECONDS)

            -- Assert: a live chase outranks the call
            expect(state.mode).to.equal(MonsterAlertMode.Chase)
            expect(state.graceRemaining).to.equal(GameConfig.Monster.LoseSightGraceSeconds)
        end)

        it("test_lure_while_investigating_refreshes_the_grace", function()
            -- Arrange: mid-search, most of the grace already burned off
            local state = MonsterSenses.step(MonsterSenses.newState(), TICK_SECONDS, SENSED, NOT_REACHED)
            state = MonsterSenses.step(state, TICK_SECONDS, UNSEEN, NOT_REACHED)
            state = MonsterSenses.step(state, GameConfig.Monster.LoseSightGraceSeconds / 2, UNSEEN, NOT_REACHED)

            -- Act
            state = MonsterSenses.lure(state, LURE_SECONDS)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Investigate)
            expect(state.graceRemaining).to.equal(LURE_SECONDS)
        end)

        it("test_lure_then_step_decays_back_to_patrol_when_nothing_is_there", function()
            -- Arrange
            local state = MonsterSenses.lure(MonsterSenses.newState(), LURE_SECONDS)

            -- Act: it walks the whole way and finds an empty room
            state = MonsterSenses.step(state, LURE_SECONDS + TICK_SECONDS, UNSEEN, NOT_REACHED)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Patrol)
            expect(state.graceRemaining).to.equal(0)
        end)

        it("test_lure_then_sensing_a_player_starts_the_chase", function()
            -- Arrange: called to the relay, and the caller is still standing there
            local state = MonsterSenses.lure(MonsterSenses.newState(), LURE_SECONDS)

            -- Act
            state = MonsterSenses.step(state, TICK_SECONDS, SENSED, NOT_REACHED)

            -- Assert
            expect(state.mode).to.equal(MonsterAlertMode.Chase)
        end)

        it("test_lure_never_mutates_the_previous_state", function()
            -- Arrange
            local patrolling = MonsterSenses.newState()

            -- Act
            MonsterSenses.lure(patrolling, LURE_SECONDS)

            -- Assert
            expect(patrolling.mode).to.equal(MonsterAlertMode.Patrol)
            expect(patrolling.graceRemaining).to.equal(0)
        end)
    end)
end
