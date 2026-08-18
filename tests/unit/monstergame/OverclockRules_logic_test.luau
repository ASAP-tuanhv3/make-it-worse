--!strict
-- Unit tests for Overclocked Legs' chase-and-vent cycle: chasing burns the
-- heat budget, running it out forces a full vent, prowling buys budget back,
-- and one long frame can never skip a vent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local OverclockRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.OverclockRules)

local CONFIG = GameConfig.OverclockedLegs

-- Runs `seconds` of think ticks at a fixed step, so tests read as elapsed time
local function stepFor(state: OverclockRules.StateType, seconds: number, isChasing: boolean)
    local stepSeconds = 0.1
    local ticks = math.floor(seconds / stepSeconds + 0.5)
    local current = state
    for _ = 1, ticks do
        current = OverclockRules.step(current, stepSeconds, isChasing)
    end
    return current
end

return function()
    describe("OverclockRules", function()
        it("test_overclockrules_newstate_is_cool_with_full_budget", function()
            -- Act
            local state = OverclockRules.newState()

            -- Assert
            expect(state.isVenting).to.equal(false)
            expect(state.budgetRemaining).to.equal(CONFIG.VentAfterChaseSeconds)
            expect(state.ventRemaining).to.equal(0)
        end)

        it("test_overclockrules_short_chase_does_not_vent", function()
            -- Arrange + Act: chase for half the budget
            local state = stepFor(OverclockRules.newState(), CONFIG.VentAfterChaseSeconds / 2, true)

            -- Assert: still sprinting, budget partly spent
            expect(state.isVenting).to.equal(false)
            expect(state.budgetRemaining < CONFIG.VentAfterChaseSeconds).to.equal(true)
            expect(state.budgetRemaining > 0).to.equal(true)
        end)

        it("test_overclockrules_budget_runs_out_into_a_full_vent", function()
            -- Arrange + Act: chase past the budget
            local state = stepFor(OverclockRules.newState(), CONFIG.VentAfterChaseSeconds + 0.5, true)

            -- Assert: venting, with the whole vent window ahead of it
            expect(state.isVenting).to.equal(true)
            expect(state.ventRemaining <= CONFIG.VentSeconds).to.equal(true)
            expect(state.ventRemaining > 0).to.equal(true)
        end)

        it("test_overclockrules_vent_runs_its_full_length_then_cools", function()
            -- Arrange: a monster that has just started venting
            local venting = stepFor(OverclockRules.newState(), CONFIG.VentAfterChaseSeconds + 0.1, true)
            expect(venting.isVenting).to.equal(true)

            -- Act: keep chasing — the vent must not be cut short by target sight
            local midVent = stepFor(venting, CONFIG.VentSeconds / 2, true)
            local afterVent = stepFor(midVent, CONFIG.VentSeconds, false)

            -- Assert: still venting halfway, cool and refilled afterwards
            expect(midVent.isVenting).to.equal(true)
            expect(afterVent.isVenting).to.equal(false)
            expect(afterVent.budgetRemaining).to.equal(CONFIG.VentAfterChaseSeconds)
        end)

        it("test_overclockrules_not_chasing_regains_budget_slowly", function()
            -- Arrange: burn a known chunk of budget
            local burned = stepFor(OverclockRules.newState(), 4, true)

            -- Act: prowl for the same length of time
            local recovered = stepFor(burned, 4, false)

            -- Assert: budget came back, but breaking sight is not a free reset
            expect(recovered.budgetRemaining > burned.budgetRemaining).to.equal(true)
            expect(recovered.isVenting).to.equal(false)
        end)

        it("test_overclockrules_budget_never_exceeds_the_maximum", function()
            -- Arrange + Act: prowl for far longer than a full refill takes
            local state = stepFor(OverclockRules.newState(), 60, false)

            -- Assert
            expect(state.budgetRemaining).to.equal(CONFIG.VentAfterChaseSeconds)
        end)

        it("test_overclockrules_long_hitch_cannot_skip_a_vent", function()
            -- Arrange: one absurd frame while chasing
            local state = OverclockRules.step(OverclockRules.newState(), 100, true)

            -- Assert: a hitch is clamped, so it cannot burn straight through
            expect(state.isVenting).to.equal(false)
            expect(state.budgetRemaining > 0).to.equal(true)

            -- Act: burn the budget, then hitch again mid-vent
            local venting = stepFor(state, CONFIG.VentAfterChaseSeconds, true)
            expect(venting.isVenting).to.equal(true)
            local afterHitch = OverclockRules.step(venting, 100, true)

            -- Assert: clamped the same way, so a lag spike cannot swallow the
            -- vent whole — the window still has to be waited out, it just
            -- advances by one clamped step
            expect(afterHitch.isVenting).to.equal(true)
            expect(afterHitch.ventRemaining < venting.ventRemaining).to.equal(true)

            -- Act + Assert: waiting the window out cools normally
            local afterVent = stepFor(afterHitch, CONFIG.VentSeconds, false)
            expect(afterVent.isVenting).to.equal(false)
            expect(afterVent.budgetRemaining).to.equal(CONFIG.VentAfterChaseSeconds)
        end)

        it("test_overclockrules_vent_fraction_reports_the_tell", function()
            -- Arrange: fresh vent vs cool
            local cool = OverclockRules.newState()
            local venting = stepFor(cool, CONFIG.VentAfterChaseSeconds + 0.1, true)

            -- Act
            local coolFraction = OverclockRules.getVentFraction(cool)
            local ventingFraction = OverclockRules.getVentFraction(venting)

            -- Assert
            expect(coolFraction).to.equal(0)
            expect(ventingFraction > 0).to.equal(true)
            expect(ventingFraction <= 1).to.equal(true)
        end)
    end)
end
