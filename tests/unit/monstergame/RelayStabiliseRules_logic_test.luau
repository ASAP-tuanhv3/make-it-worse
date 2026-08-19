--!strict
-- Unit tests for the relay stabilise minigame. These pin down the two
-- invariants that decide whether a relay is a challenge or a wall — the needle
-- can always be outrun, and centring always outpaces drifting — plus the
-- promise that a bad stretch costs you time and never the run.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local RelayStabiliseRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.RelayStabiliseRules)

local CONFIG = GameConfig.Relay.Stabilise
local HOLD_SECONDS = GameConfig.Relay.HoldSeconds
local SEED = 0.37
local EPSILON = 1e-6

-- Steps with no input at all: the drift has the needle entirely to itself.
local function driftFor(
    state: RelayStabiliseRules.StateType,
    seconds: number,
    stepSeconds: number
): RelayStabiliseRules.StateType
    local current = state
    for _ = 1, math.floor(seconds / stepSeconds + 0.5) do
        current = RelayStabiliseRules.step(current, stepSeconds, 0)
    end
    return current
end

-- Steps with the exact input that cancels this frame's drift, which is what
-- flawless play looks like: the needle never leaves dead centre.
local function stabiliseFor(
    state: RelayStabiliseRules.StateType,
    seconds: number,
    stepSeconds: number
): RelayStabiliseRules.StateType
    local current = state
    for _ = 1, math.floor(seconds / stepSeconds + 0.5) do
        local cancelling = -RelayStabiliseRules.getDriftVelocity(current) / CONFIG.NudgeSpeedPerSecond
        current = RelayStabiliseRules.step(current, stepSeconds, cancelling)
    end
    return current
end

return function()
    describe("RelayStabiliseRules tuning invariants", function()
        it("test_nudge_outruns_peak_drift_so_the_needle_is_always_recoverable", function()
            -- Worst case is the far end of the bar with the wander shoving the
            -- same way. If the relay could out-pull the player there, no amount
            -- of skill would bring the needle back and the chamber would be
            -- unwinnable. This is the invariant that forbids it.
            local peakDrift = CONFIG.WanderAmplitude + CONFIG.Instability
            expect(peakDrift < CONFIG.NudgeSpeedPerSecond).to.equal(true)
        end)

        it("test_instability_outweighs_the_wander_so_an_abandoned_needle_settles", function()
            -- Otherwise the wander can hold the needle off the wall and an
            -- abandoned relay keeps drifting back through the centre band,
            -- charging itself while nobody is playing it.
            expect(CONFIG.Instability > CONFIG.WanderAmplitude).to.equal(true)
        end)

        it("test_decay_is_slower_than_gain_so_progress_trends_forward", function()
            -- Bleeding faster than charging would mean a shaky player loses
            -- ground on net no matter how long they stand there.
            expect(CONFIG.DecaySecondsToZero > HOLD_SECONDS).to.equal(true)
        end)

        it("test_centre_band_is_a_real_target_not_a_pixel", function()
            expect(CONFIG.CentreHalfWidth > 0).to.equal(true)
            expect(CONFIG.CentreHalfWidth < 1).to.equal(true)
        end)
    end)

    describe("RelayStabiliseRules.newState", function()
        it("test_newstate_starts_centred_with_an_empty_bar", function()
            -- Act
            local state = RelayStabiliseRules.newState(SEED)

            -- Assert
            expect(state.needle).to.equal(0)
            expect(state.progress).to.equal(0)
            expect(state.elapsed).to.equal(0)
            expect(RelayStabiliseRules.isCentred(state)).to.equal(true)
            expect(RelayStabiliseRules.isComplete(state)).to.equal(false)
        end)
    end)

    describe("RelayStabiliseRules drift", function()
        it("test_wander_never_exceeds_the_configured_amplitude", function()
            -- The amplitude is what the recoverability invariant is checked
            -- against, so the waveform must actually respect it.
            local state = RelayStabiliseRules.newState(SEED)
            local peak = 0
            for _ = 1, 2000 do
                peak = math.max(peak, math.abs(RelayStabiliseRules.getWanderVelocity(state)))
                state = RelayStabiliseRules.step(state, 1 / 60, 0)
            end

            -- Assert: it gets close to the cap without ever passing it
            expect(peak <= CONFIG.WanderAmplitude + EPSILON).to.equal(true)
            expect(peak > CONFIG.WanderAmplitude * 0.8).to.equal(true)
        end)

        it("test_total_drift_stays_inside_what_a_nudge_can_answer", function()
            -- Sampled across the whole bar, not just where free drift happens
            -- to wander, because the player can be anywhere on it.
            local state = RelayStabiliseRules.newState(SEED)
            for _ = 1, 2000 do
                for _, needle in { -1, -0.5, 0, 0.5, 1 } do
                    local probe = {
                        elapsed = state.elapsed,
                        needle = needle,
                        progress = 0,
                        seed = SEED,
                    }
                    local drift = math.abs(RelayStabiliseRules.getDriftVelocity(probe))
                    expect(drift < CONFIG.NudgeSpeedPerSecond).to.equal(true)
                end
                state = RelayStabiliseRules.step(state, 1 / 60, 0)
            end
        end)

        it("test_the_centre_is_unstable_so_a_small_slip_keeps_going", function()
            -- The heart of the minigame: centre is a balancing point, not a
            -- groove. A needle just outside the band, left alone, keeps leaving.
            local slipped = {
                elapsed = 0,
                needle = CONFIG.CentreHalfWidth + 0.05,
                progress = 0,
                seed = SEED,
            }

            -- Act
            local later = driftFor(slipped, 1, 1 / 60)

            -- Assert
            expect(later.needle > slipped.needle).to.equal(true)
        end)

        it("test_the_same_seed_reproduces_the_same_drift", function()
            -- Determinism is what lets these tests exist at all, and what lets
            -- a desync be a bug rather than a shrug.
            local first = driftFor(RelayStabiliseRules.newState(SEED), 2, 1 / 60)
            local second = driftFor(RelayStabiliseRules.newState(SEED), 2, 1 / 60)

            expect(math.abs(first.needle - second.needle) < EPSILON).to.equal(true)
        end)

        it("test_different_seeds_pull_the_needle_differently", function()
            -- Otherwise every relay in the run feels like the same relay.
            local first = driftFor(RelayStabiliseRules.newState(0.1), 2, 1 / 60)
            local second = driftFor(RelayStabiliseRules.newState(0.6), 2, 1 / 60)

            expect(math.abs(first.needle - second.needle) > 0.05).to.equal(true)
        end)

        it("test_an_untouched_needle_leaves_the_centre_band", function()
            -- Standing there doing nothing must not quietly power the relay.
            local state = driftFor(RelayStabiliseRules.newState(SEED), 4, 1 / 60)

            expect(RelayStabiliseRules.isCentred(state)).to.equal(false)
            expect(state.progress).to.equal(0)
        end)
    end)

    describe("RelayStabiliseRules.step needle", function()
        it("test_needle_never_leaves_the_bar", function()
            -- Held hard against one end for far longer than any real session.
            local state = RelayStabiliseRules.newState(SEED)
            for _ = 1, 600 do
                state = RelayStabiliseRules.step(state, 1 / 60, 1)
                expect(state.needle <= 1 + EPSILON).to.equal(true)
                expect(state.needle >= -1 - EPSILON).to.equal(true)
            end
            expect(state.needle > 0.99).to.equal(true)
        end)

        it("test_reaching_the_edge_does_not_end_the_session", function()
            -- The bar's ends are not a fail state: the punishment for a bad
            -- stretch is lost time, never a lost hold.
            local pinned = RelayStabiliseRules.newState(SEED)
            for _ = 1, 300 do
                pinned = RelayStabiliseRules.step(pinned, 1 / 60, 1)
            end

            -- Act: fight it back from the wall, stopping the moment it lands
            local recovered = pinned
            local cameHome = false
            for _ = 1, 300 do
                recovered = RelayStabiliseRules.step(recovered, 1 / 60, -1)
                if RelayStabiliseRules.isCentred(recovered) then
                    cameHome = true
                    break
                end
            end

            -- Assert: the needle came home, so the session was never lost
            expect(cameHome).to.equal(true)
        end)

        it("test_a_frame_hitch_cannot_fling_the_needle_across_the_bar", function()
            -- A two-second hitch is a stall, not two seconds of gameplay.
            local state = RelayStabiliseRules.step(RelayStabiliseRules.newState(SEED), 2, 1)
            local capped = RelayStabiliseRules.step(RelayStabiliseRules.newState(SEED), 0.25, 1)

            expect(math.abs(state.needle - capped.needle) < EPSILON).to.equal(true)
        end)
    end)

    describe("RelayStabiliseRules.step progress", function()
        it("test_flawless_centring_powers_the_relay_in_holdseconds", function()
            -- HoldSeconds is the best case, and the best case must actually be
            -- reachable — otherwise the config comment is a lie. Bracketed to a
            -- frame either side rather than an exact float landing.
            local stepSeconds = 0.05
            local justShort =
                stabiliseFor(RelayStabiliseRules.newState(SEED), HOLD_SECONDS - stepSeconds * 2, stepSeconds)
            expect(RelayStabiliseRules.isComplete(justShort)).to.equal(false)

            -- Act: play out the last couple of frames
            local finished = stabiliseFor(justShort, stepSeconds * 3, stepSeconds)

            -- Assert
            expect(RelayStabiliseRules.isComplete(finished)).to.equal(true)
            expect(finished.progress).to.equal(1)
        end)

        it("test_drifting_off_centre_bleeds_progress_back", function()
            -- Arrange: half a bar earned honestly, then shoved off-centre
            local charged = stabiliseFor(RelayStabiliseRules.newState(SEED), HOLD_SECONDS / 2, 0.05)
            local earned = charged.progress
            expect(earned > 0.4).to.equal(true)
            local offCentre = { elapsed = charged.elapsed, needle = 0.9, progress = earned, seed = SEED }

            -- Act: one second held out of the band
            local bled = offCentre
            for _ = 1, 60 do
                bled = RelayStabiliseRules.step(bled, 1 / 60, 1)
            end

            -- Assert
            expect(bled.progress < earned).to.equal(true)
        end)

        it("test_letting_go_costs_the_bar_after_a_moment_of_grace", function()
            -- Releasing from dead centre is not a hair trigger: the needle takes
            -- a beat to escape the band, and that beat still charges. What must
            -- be true is that walking away from a half-charged relay loses it.
            local charged = stabiliseFor(RelayStabiliseRules.newState(SEED), HOLD_SECONDS / 2, 0.05)

            -- Act
            local abandoned = driftFor(charged, 12, 1 / 60)

            -- Assert
            expect(abandoned.progress).to.equal(0)
            expect(RelayStabiliseRules.isCentred(abandoned)).to.equal(false)
        end)

        it("test_bleeding_is_slower_than_charging", function()
            -- Same wall-clock spent well and spent badly: the good stretch must
            -- move the bar further than the bad one takes away.
            local stepSeconds = 0.05
            local gained = stabiliseFor(RelayStabiliseRules.newState(SEED), 1, stepSeconds).progress

            local charged = stabiliseFor(RelayStabiliseRules.newState(SEED), HOLD_SECONDS, stepSeconds)
            -- Pinned fully off-centre so none of the second is spent charging
            local pinned = charged
            for _ = 1, math.floor(1 / stepSeconds + 0.5) do
                pinned = RelayStabiliseRules.step(pinned, stepSeconds, 1)
            end
            local lost = charged.progress - pinned.progress

            expect(lost < gained).to.equal(true)
        end)

        it("test_progress_floors_at_zero", function()
            -- A long bad stretch empties the bar and then stops. It never goes
            -- negative, so the relay cannot dig you into a hole.
            local state = driftFor(RelayStabiliseRules.newState(SEED), 30, 1 / 60)

            expect(state.progress).to.equal(0)
        end)

        it("test_progress_caps_at_one", function()
            -- Overshooting the finish must not bank credit toward the next relay.
            local state = stabiliseFor(RelayStabiliseRules.newState(SEED), HOLD_SECONDS * 2, 0.05)

            expect(state.progress).to.equal(1)
        end)
    end)

    describe("RelayStabiliseRules.isCentred", function()
        it("test_the_band_edge_still_counts_as_centred", function()
            local state = RelayStabiliseRules.newState(SEED)
            state = { elapsed = 0, needle = CONFIG.CentreHalfWidth, progress = 0, seed = SEED }
            expect(RelayStabiliseRules.isCentred(state)).to.equal(true)

            state = { elapsed = 0, needle = CONFIG.CentreHalfWidth + 0.01, progress = 0, seed = SEED }
            expect(RelayStabiliseRules.isCentred(state)).to.equal(false)
        end)

        it("test_the_band_is_symmetric", function()
            local left = { elapsed = 0, needle = -CONFIG.CentreHalfWidth, progress = 0, seed = SEED }
            expect(RelayStabiliseRules.isCentred(left)).to.equal(true)
        end)
    end)
end
