--!strict
-- Unit tests for Static Hide's light corruption curve: outside its radius a
-- flashlight is untouched, inside it degrades the closer the monster gets,
-- never past the configured floors, and only a chase can black the bulb out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local StaticHideRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.StaticHideRules)

local CONFIG = GameConfig.StaticHide
local SAMPLE_STEP_SECONDS = 0.002 -- fine enough to land inside a strobe trough
local SAMPLE_SECONDS = 1

return function()
    describe("StaticHideRules", function()
        it("test_statichiderules_beyond_radius_leaves_the_beam_clean", function()
            -- Act: standing well outside the hide's reach
            local beam = StaticHideRules.computeBeam(CONFIG.CorruptRadiusStuds + 10, false, 0.37)
            local atEdge = StaticHideRules.computeBeam(CONFIG.CorruptRadiusStuds, true, 0.37)

            -- Assert: exactly the configured flashlight, no flicker at all
            expect(beam.rangeFraction).to.equal(1)
            expect(beam.brightnessFraction).to.equal(1)
            expect(atEdge.rangeFraction).to.equal(1)
            expect(atEdge.brightnessFraction).to.equal(1)
        end)

        it("test_statichiderules_inside_radius_degrades_the_beam", function()
            -- Act: right on top of the monster
            local beam = StaticHideRules.computeBeam(0, false, 0)

            -- Assert: dimmer and shorter than normal
            expect(beam.rangeFraction < 1).to.equal(true)
            expect(beam.brightnessFraction < 1).to.equal(true)
        end)

        it("test_statichiderules_never_falls_below_the_configured_floors", function()
            -- Act + Assert: sweep a whole second of flicker at point blank
            local sampleCount = math.floor(SAMPLE_SECONDS / SAMPLE_STEP_SECONDS)
            for index = 0, sampleCount do
                local beam = StaticHideRules.computeBeam(0, false, index * SAMPLE_STEP_SECONDS)
                expect(beam.rangeFraction >= CONFIG.MinRangeFraction).to.equal(true)
                expect(beam.rangeFraction <= 1).to.equal(true)
                expect(beam.brightnessFraction >= CONFIG.MinBrightnessFraction).to.equal(true)
                expect(beam.brightnessFraction <= 1).to.equal(true)
            end
        end)

        it("test_statichiderules_closer_is_never_brighter_at_the_same_instant", function()
            -- Arrange: three distances inside the radius, same flicker phase
            local timeSeconds = 0.123
            local far = StaticHideRules.computeBeam(CONFIG.CorruptRadiusStuds * 0.8, false, timeSeconds)
            local middle = StaticHideRules.computeBeam(CONFIG.CorruptRadiusStuds * 0.5, false, timeSeconds)
            local near = StaticHideRules.computeBeam(CONFIG.CorruptRadiusStuds * 0.1, false, timeSeconds)

            -- Assert: the beam only ever gets worse as it closes in
            expect(middle.brightnessFraction <= far.brightnessFraction).to.equal(true)
            expect(near.brightnessFraction <= middle.brightnessFraction).to.equal(true)
            expect(middle.rangeFraction <= far.rangeFraction).to.equal(true)
            expect(near.rangeFraction <= middle.rangeFraction).to.equal(true)
        end)

        it("test_statichiderules_chase_strobe_blacks_the_bulb_out", function()
            -- Act: sweep a second at point blank while being chased
            local sampleCount = math.floor(SAMPLE_SECONDS / SAMPLE_STEP_SECONDS)
            local blackoutCount = 0
            for index = 0, sampleCount do
                local beam = StaticHideRules.computeBeam(0, true, index * SAMPLE_STEP_SECONDS)
                if beam.brightnessFraction == 0 then
                    blackoutCount += 1
                end
            end

            -- Assert: the deepest troughs cut out entirely
            expect(blackoutCount > 0).to.equal(true)
        end)

        it("test_statichiderules_never_blacks_out_when_not_chased", function()
            -- Act + Assert: the same sweep without a chase keeps the bulb lit
            local sampleCount = math.floor(SAMPLE_SECONDS / SAMPLE_STEP_SECONDS)
            for index = 0, sampleCount do
                local beam = StaticHideRules.computeBeam(0, false, index * SAMPLE_STEP_SECONDS)
                expect(beam.brightnessFraction > 0).to.equal(true)
            end
        end)

        it("test_statichiderules_is_deterministic", function()
            -- Act: identical inputs twice
            local first = StaticHideRules.computeBeam(12, true, 3.5)
            local second = StaticHideRules.computeBeam(12, true, 3.5)

            -- Assert: every client watching the same holder sees the same beam
            expect(first.rangeFraction).to.equal(second.rangeFraction)
            expect(first.brightnessFraction).to.equal(second.brightnessFraction)
        end)

        it("test_statichiderules_clean_beam_is_untouched", function()
            -- Act
            local clean = StaticHideRules.getCleanBeam()

            -- Assert: what a flashlight restores to when the mutation is gone
            expect(clean.rangeFraction).to.equal(1)
            expect(clean.brightnessFraction).to.equal(1)
        end)
    end)
end
