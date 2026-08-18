--!strict
-- Unit tests for Relay Hunger's drain rules. These are the guardrails that keep
-- a run winnable: watching the monster saves your work, moving between relays
-- banks nothing, a chamber can only lose so much, and once the exit is open
-- nothing can be taken back at all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local RelayHungerRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.RelayHungerRules)

local CONFIG = GameConfig.RelayHunger
local RELAY_A = 1
local RELAY_B = 2

-- Runs think ticks at a relay, stopping at the first completed drain (feeding
-- the same relay afterwards would immediately start a fresh hold, which would
-- hide the state the drain itself produced). Returns the state and drain count.
local function stepFor(
    state: RelayHungerRules.StateType,
    seconds: number,
    relayIndex: number?,
    isWatched: boolean
): (RelayHungerRules.StateType, number)
    local stepSeconds = 0.1
    local ticks = math.floor(seconds / stepSeconds + 0.5)
    local current = state
    local drains = 0
    for _ = 1, ticks do
        local nextState, didDrain = RelayHungerRules.step(current, stepSeconds, relayIndex, isWatched)
        current = nextState
        if didDrain then
            drains += 1
            break
        end
    end
    return current, drains
end

return function()
    describe("RelayHungerRules.canDrain", function()
        it("test_relayhunger_can_drain_with_progress_on_the_board", function()
            -- Arrange: 3 of 5 pressed, nothing drained yet
            local state = RelayHungerRules.newState()

            -- Assert
            expect(RelayHungerRules.canDrain(state, 3, 5)).to.equal(true)
        end)

        it("test_relayhunger_cannot_drain_with_nothing_pressed", function()
            -- Assert: there is nothing to undo
            expect(RelayHungerRules.canDrain(RelayHungerRules.newState(), 0, 5)).to.equal(false)
        end)

        it("test_relayhunger_cannot_drain_once_every_relay_is_pressed", function()
            -- Assert: exit open means progress is locked in for good
            expect(RelayHungerRules.canDrain(RelayHungerRules.newState(), 5, 5)).to.equal(false)
        end)

        it("test_relayhunger_cannot_drain_past_the_chamber_cap", function()
            -- Arrange: drain the cap's worth
            local state = RelayHungerRules.newState()
            for _ = 1, CONFIG.MaxDrainsPerChamber do
                local drained = stepFor(state, CONFIG.DrainSeconds * 2, RELAY_A, false)
                state = drained
            end

            -- Assert: the run has given up all it is allowed to
            expect(RelayHungerRules.isExhausted(state)).to.equal(true)
            expect(RelayHungerRules.canDrain(state, 3, 5)).to.equal(false)
        end)
    end)

    describe("RelayHungerRules.step", function()
        it("test_relayhunger_unwatched_hold_drains_the_relay", function()
            -- Act: stand at a relay, unwatched, long enough to finish the hold
            local state, drains = stepFor(RelayHungerRules.newState(), CONFIG.DrainSeconds * 2, RELAY_A, false)

            -- Assert: exactly one drain, and the counter moved
            expect(drains).to.equal(1)
            expect(state.drainsUsed).to.equal(1)
            expect(state.relayIndex).to.equal(nil)
        end)

        it("test_relayhunger_short_visit_drains_nothing", function()
            -- Act: leave before the hold is up
            local state, drains = stepFor(RelayHungerRules.newState(), CONFIG.DrainSeconds / 2, RELAY_A, false)

            -- Assert
            expect(drains).to.equal(0)
            expect(state.drainsUsed).to.equal(0)
            expect(state.holdRemaining > 0).to.equal(true)
        end)

        it("test_relayhunger_being_watched_never_drains", function()
            -- Act: stand there for ages while someone watches it
            local state, drains = stepFor(RelayHungerRules.newState(), CONFIG.DrainSeconds * 3, RELAY_A, true)

            -- Assert: keeping eyes on it is a complete save
            expect(drains).to.equal(0)
            expect(state.drainsUsed).to.equal(0)
            expect(state.holdRemaining).to.equal(CONFIG.DrainSeconds)
        end)

        it("test_relayhunger_being_seen_resets_progress_with_no_partial_credit", function()
            -- Arrange: almost finished draining
            local almost = stepFor(RelayHungerRules.newState(), CONFIG.DrainSeconds - 0.5, RELAY_A, false)
            expect(almost.holdRemaining < CONFIG.DrainSeconds).to.equal(true)

            -- Act: a player rounds the corner for a single tick
            local interrupted = RelayHungerRules.step(almost, 0.1, RELAY_A, true)

            -- Assert: back to a full hold — interrupting it is a real save
            expect(interrupted.holdRemaining).to.equal(CONFIG.DrainSeconds)
        end)

        it("test_relayhunger_leaving_the_relay_resets_progress", function()
            -- Arrange: partway through a drain
            local almost = stepFor(RelayHungerRules.newState(), CONFIG.DrainSeconds - 0.5, RELAY_A, false)
            expect(almost.holdRemaining < CONFIG.DrainSeconds).to.equal(true)

            -- Act: it wanders off (no relay in reach), comes back, and works one
            -- more tick
            local away = RelayHungerRules.step(almost, 0.1, nil, false)
            local back = RelayHungerRules.step(away, 0.1, RELAY_A, false)
            local working = RelayHungerRules.step(back, 0.1, RELAY_A, false)

            -- Assert: returning restarts the hold at full — no resuming where it
            -- left off — and only then does it start counting down again
            expect(away.holdRemaining).to.equal(CONFIG.DrainSeconds)
            expect(back.holdRemaining).to.equal(CONFIG.DrainSeconds)
            expect(working.holdRemaining < CONFIG.DrainSeconds).to.equal(true)
            expect(working.drainsUsed).to.equal(0)
        end)

        it("test_relayhunger_switching_relays_banks_nothing", function()
            -- Arrange: nearly done with relay A
            local almost = stepFor(RelayHungerRules.newState(), CONFIG.DrainSeconds - 0.5, RELAY_A, false)

            -- Act: move to relay B
            local switched = RelayHungerRules.step(almost, 0.1, RELAY_B, false)

            -- Assert: full hold again, now on B
            expect(switched.relayIndex).to.equal(RELAY_B)
            expect(switched.holdRemaining).to.equal(CONFIG.DrainSeconds)
        end)

        it("test_relayhunger_long_hitch_cannot_finish_a_drain", function()
            -- Act: one absurd frame at a relay
            local state, didDrain = RelayHungerRules.step(RelayHungerRules.newState(), 100, RELAY_A, false)

            -- Assert: the step is clamped, so a lag spike cannot cost a relay
            expect(didDrain).to.equal(false)
            expect(state.drainsUsed).to.equal(0)
            expect(state.holdRemaining > 0).to.equal(true)
        end)

        it("test_relayhunger_progress_reports_the_warning_light", function()
            -- Arrange
            local fresh = RelayHungerRules.newState()
            local halfway = stepFor(fresh, CONFIG.DrainSeconds / 2, RELAY_A, false)

            -- Assert: 0 when idle, climbing while it works
            expect(RelayHungerRules.getDrainProgress(fresh)).to.equal(0)
            expect(RelayHungerRules.getDrainProgress(halfway) > 0).to.equal(true)
            expect(RelayHungerRules.getDrainProgress(halfway) < 1).to.equal(true)
        end)
    end)
end
