--!strict

--[[
	Static Hide's light corruption (design/gdd/monster-mutations.md).

	With this passive installed the monster's hide drinks light: the closer it
	is, the worse every survivor's flashlight behaves — shorter throw, dimmer
	bulb, and a flicker that gets faster and deeper. While it is actively
	chasing you the flicker becomes a strobe with brief full blackouts.

	The trade is deliberate: your torch is worse, but its stutter is also a
	through-wall proximity warning you would not otherwise get. Counterplay is
	to stop relying on the beam and move between the chamber's lamp pools.

	Pure and deterministic — the same (distance, alert, time) always produces
	the same beam, which is what makes it unit-testable. FlashlightClient calls
	this once per rig per frame and multiplies the configured beam values by
	the fractions it returns; nothing about it is server state, so it costs no
	remotes. All tuning lives in GameConfig.StaticHide.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local TAU = math.pi * 2
-- Second, incommensurate flicker frequency: two summed sines read as an
-- unstable bulb, where one alone reads as a metronome.
local WOBBLE_RATIO = 0.37

export type BeamType = {
	rangeFraction: number, -- multiply GameConfig.Flashlight.BeamRangeStuds by this
	brightnessFraction: number, -- multiply BeamBrightness / SpillBrightness by this
}

local CLEAN_BEAM: BeamType = {
	rangeFraction = 1,
	brightnessFraction = 1,
}

local StaticHideRules = {}

--- An untouched beam: what every flashlight uses when this mutation is absent.
function StaticHideRules.getCleanBeam(): BeamType
	return CLEAN_BEAM
end

--[[
	The beam a flashlight should show this instant.

	@param distanceStuds -- from the light's holder to the monster
	@param isChaseAlert -- the monster is chasing this holder right now
	       (Attribute.MonsterAlert == MonsterAlertMode.Chase)
	@param timeSeconds -- any continuous clock; drives the flicker phase
]]
function StaticHideRules.computeBeam(distanceStuds: number, isChaseAlert: boolean, timeSeconds: number): BeamType
	local config = GameConfig.StaticHide

	-- Out of reach of the hide: a completely normal flashlight.
	if distanceStuds >= config.CorruptRadiusStuds or config.CorruptRadiusStuds <= 0 then
		return CLEAN_BEAM
	end

	-- 0 at the edge of the radius, 1 standing on top of it.
	local proximity = math.clamp(1 - math.max(distanceStuds, 0) / config.CorruptRadiusStuds, 0, 1)

	local hertz = if isChaseAlert then config.ChaseFlickerHz else config.FlickerHz
	local wave = 0.5 * (math.sin(timeSeconds * hertz * TAU) + math.sin(timeSeconds * hertz * TAU * WOBBLE_RATIO))
	local dip = math.clamp((1 - wave) * 0.5, 0, 1) -- 0 at the brightest instant, 1 at the darkest

	-- Even at the wave's brightest instant, being close costs BaseDipFraction:
	-- proximity sets the floor, the flicker adds the stutter on top.
	local severity = proximity * (config.BaseDipFraction + (1 - config.BaseDipFraction) * dip)

	local brightnessFraction = 1 - severity * (1 - config.MinBrightnessFraction)
	-- Deep in a strobe while it is actually chasing you: the bulb cuts out.
	if isChaseAlert and severity >= config.BlackoutSeverity then
		brightnessFraction = 0
	end

	return {
		rangeFraction = 1 - severity * (1 - config.MinRangeFraction),
		brightnessFraction = brightnessFraction,
	}
end

return StaticHideRules
