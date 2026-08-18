--!strict
-- Unit tests for the pure sprint/stamina state machine: sprinting drains,
-- standing still does not, regen waits out a pause, and running the bar dry
-- locks sprint out until it has refilled to the unlock fraction.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local StaminaRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.StaminaRules)

local STEP_SECONDS = 1 / 60
local HELD, RELEASED = true, false
local MOVING, STILL = true, false

-- Runs `seconds` worth of fixed steps so tests read in game time, not frames
local function advance(
    state: StaminaRules.StateType,
    seconds: number,
    wantsSprint: boolean,
    isMoving: boolean
): StaminaRules.StateType
    local remaining = seconds
    while remaining > 0 do
        local delta = math.min(STEP_SECONDS, remaining)
        state = StaminaRules.step(state, delta, wantsSprint, isMoving)
        remaining -= delta
    end
    return state
end

return function()
    describe("StaminaRules.newState", function()
        it("test_staminarules_new_state_starts_full_and_ready", function()
            -- Act
            local state = StaminaRules.newState()

            -- Assert
            expect(state.stamina).to.equal(GameConfig.Stamina.MaxStamina)
            expect(state.isSprinting).to.equal(false)
            expect(state.isExhausted).to.equal(false)
            expect(StaminaRules.getFraction(state)).to.equal(1)
        end)
    end)

    describe("StaminaRules.step while sprinting", function()
        it("test_staminarules_sprint_drains_at_configured_rate", function()
            -- Arrange
            local config = GameConfig.Stamina

            -- Act: one second of sprinting
            local state = advance(StaminaRules.newState(), 1, HELD, MOVING)

            -- Assert
            expect(state.isSprinting).to.equal(true)
            expect(math.abs(state.stamina - (config.MaxStamina - config.DrainPerSecond)) < 0.5).to.equal(true)
        end)

        it("test_staminarules_full_bar_lasts_the_configured_duration", function()
            -- Arrange: MaxStamina / DrainPerSecond seconds of sprint
            local config = GameConfig.Stamina
            local expectedSeconds = config.MaxStamina / config.DrainPerSecond

            -- Act: just short of empty, then past it
            local nearlyEmpty = advance(StaminaRules.newState(), expectedSeconds - 0.2, HELD, MOVING)
            local empty = advance(nearlyEmpty, 0.4, HELD, MOVING)

            -- Assert
            expect(nearlyEmpty.stamina > 0).to.equal(true)
            expect(nearlyEmpty.isExhausted).to.equal(false)
            expect(empty.stamina).to.equal(0)
            expect(empty.isExhausted).to.equal(true)
        end)

        it("test_staminarules_holding_sprint_while_still_costs_nothing", function()
            -- Arrange
            local drained = advance(StaminaRules.newState(), 1, HELD, MOVING)

            -- Act: keep holding sprint but stop moving, past the regen delay
            local afterStanding = advance(drained, GameConfig.Stamina.RegenDelaySeconds, HELD, STILL)

            -- Assert: not sprinting, and no further drain
            expect(afterStanding.isSprinting).to.equal(false)
            expect(afterStanding.stamina >= drained.stamina).to.equal(true)
        end)

        it("test_staminarules_sprint_speed_is_faster_than_walk", function()
            -- Arrange
            local sprinting = advance(StaminaRules.newState(), 0.5, HELD, MOVING)
            local walking = advance(StaminaRules.newState(), 0.5, RELEASED, MOVING)

            -- Assert
            expect(StaminaRules.getSpeedStuds(sprinting)).to.equal(GameConfig.Stamina.SprintSpeedStuds)
            expect(StaminaRules.getSpeedStuds(walking)).to.equal(GameConfig.Stamina.WalkSpeedStuds)
        end)
    end)

    describe("StaminaRules.step regeneration", function()
        it("test_staminarules_regen_waits_out_the_delay", function()
            -- Arrange: sprint for a second, then release
            local drained = advance(StaminaRules.newState(), 1, HELD, MOVING)

            -- Act: less time than the delay has passed
            local duringDelay = advance(drained, GameConfig.Stamina.RegenDelaySeconds - 0.2, RELEASED, MOVING)

            -- Assert: nothing has come back yet
            expect(duringDelay.stamina).to.equal(drained.stamina)
        end)

        it("test_staminarules_regen_refills_after_the_delay", function()
            -- Arrange
            local config = GameConfig.Stamina
            local drained = advance(StaminaRules.newState(), 2, HELD, MOVING)

            -- Act: delay plus one second of regen
            local recovered = advance(drained, config.RegenDelaySeconds + 1, RELEASED, MOVING)

            -- Assert
            local expected = math.min(config.MaxStamina, drained.stamina + config.RegenPerSecond)
            expect(math.abs(recovered.stamina - expected) < 0.5).to.equal(true)
        end)

        it("test_staminarules_regen_stops_at_maximum", function()
            -- Arrange
            local config = GameConfig.Stamina

            -- Act: idle far longer than a full refill takes
            local state = advance(StaminaRules.newState(), 10, RELEASED, STILL)

            -- Assert
            expect(state.stamina).to.equal(config.MaxStamina)
        end)
    end)

    describe("StaminaRules.step exhaustion lockout", function()
        it("test_staminarules_cannot_sprint_below_the_unlock_fraction", function()
            -- Arrange: run the bar dry
            local config = GameConfig.Stamina
            local empty = advance(StaminaRules.newState(), config.MaxStamina / config.DrainPerSecond + 0.1, HELD, MOVING)
            expect(empty.isExhausted).to.equal(true)

            -- Act: regen just short of the unlock fraction, still holding sprint.
            -- The wait comes from the state's own remaining delay, since emptying
            -- the bar already burned part of it.
            local unlockStamina = config.MaxStamina * config.SprintUnlockFraction
            local secondsToJustBelow = empty.regenDelayRemaining
                + (unlockStamina - 1) / config.RegenPerSecond
            local lockedOut = advance(empty, secondsToJustBelow, HELD, MOVING)

            -- Assert: stamina is coming back but sprint is still refused
            expect(lockedOut.stamina > 0).to.equal(true)
            expect(lockedOut.stamina < unlockStamina).to.equal(true)
            expect(lockedOut.isExhausted).to.equal(true)
            expect(lockedOut.isSprinting).to.equal(false)
            expect(StaminaRules.getSpeedStuds(lockedOut)).to.equal(config.WalkSpeedStuds)
        end)

        it("test_staminarules_sprint_returns_at_the_unlock_fraction", function()
            -- Arrange
            local config = GameConfig.Stamina
            local empty = advance(StaminaRules.newState(), config.MaxStamina / config.DrainPerSecond + 0.1, HELD, MOVING)

            -- Act: wait out the remaining delay and refill past the unlock fraction
            local secondsToUnlock = empty.regenDelayRemaining
                + (config.MaxStamina * config.SprintUnlockFraction) / config.RegenPerSecond
                + 0.1
            local unlocked = advance(empty, secondsToUnlock, RELEASED, MOVING)

            -- Assert
            expect(unlocked.isExhausted).to.equal(false)

            -- And sprint engages again on the very next step
            local sprintingAgain = StaminaRules.step(unlocked, STEP_SECONDS, HELD, MOVING)
            expect(sprintingAgain.isSprinting).to.equal(true)
        end)
    end)

    describe("StaminaRules.step frame hitches", function()
        it("test_staminarules_clamps_a_long_frame", function()
            -- Arrange: a 5 second hitch must not empty the whole bar
            local config = GameConfig.Stamina

            -- Act
            local state = StaminaRules.step(StaminaRules.newState(), 5, HELD, MOVING)

            -- Assert: at most a quarter second of drain was applied
            expect(state.stamina >= config.MaxStamina - config.DrainPerSecond * 0.25).to.equal(true)
        end)

        it("test_staminarules_ignores_negative_delta", function()
            -- Arrange
            local drained = advance(StaminaRules.newState(), 1, HELD, MOVING)

            -- Act
            local state = StaminaRules.step(drained, -1, HELD, MOVING)

            -- Assert
            expect(state.stamina).to.equal(drained.stamina)
        end)
    end)
end
