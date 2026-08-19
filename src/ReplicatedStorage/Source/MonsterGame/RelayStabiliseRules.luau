--!strict

--[[
	Pure state machine for the relay stabilise minigame
	(design/gdd/procedural-chamber.md).

	A relay does not want to be powered. Once grabbed, a needle drifts back and
	forth across a bar and only the centre band charges it. Hold it centred and
	the bar climbs; let it wander and the bar bleeds back down.

	Rules:
	  - The needle spans -1 .. 1. Anything within CentreHalfWidth of zero is
	    "centred" and charges the relay at 1 / HoldSeconds per second, so
	    flawless play powers it in exactly HoldSeconds and nothing beats that.
	  - Off-centre drains at 1 / DecaySecondsToZero per second — deliberately
	    slower than it charges, so a shaky player still trends forward. The
	    floor is zero: a bad stretch costs time, never the run.
	  - The needle clamps to the ends of the bar. Hitting an end is not a fail
	    state; it is just the worst place to be standing.
	  - Peak drift is held below NudgeSpeedPerSecond, so the needle can always
	    be dragged home. Both of those relationships are unit-tested.

	The drift is two forces added together:

	  - a WANDER: a pair of out-of-phase sine waves rather than random noise,
	    so it reads as a living, unpredictable shove while staying exactly
	    reproducible from (seed, elapsed) — which is what makes this module
	    testable without seeding an RNG, and what lets two clients draw the
	    same relay the same way.
	  - an INSTABILITY proportional to the current offset, which is what turns
	    the centre into a balancing act. Without it a pure wave just rocks the
	    needle around the middle, and standing there doing nothing would
	    slowly power the relay by itself. With it, letting go falls away.

	Kept free of Roblox instance dependencies so it is unit-testable. All
	tuning lives in GameConfig.Relay (HoldSeconds and the Stabilise table).
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

-- A frame this long is a hitch, not gameplay: never let one swing the needle
-- across the whole bar while the player was looking at a loading pause.
local MAX_STEP_SECONDS = 0.25

-- Second wave phase offset. Irrational-ish multiple of the first so the two
-- waves never line back up into an obvious repeating beat.
local SECONDARY_PHASE_RATIO = 1.618

export type StateType = {
	elapsed: number, -- seconds this session has run; drives the drift waveform
	needle: number, -- -1 .. 1, where 0 is dead centre
	progress: number, -- 0 .. 1, the relay's charge
	seed: number, -- 0 .. 1, fixes this session's drift phase
}

local RelayStabiliseRules = {}

--[[
	Fresh session: needle dead centre, bar empty.

	@param seed -- 0..1; picks which drift pattern this relay pulls with. Two
	              sessions with the same seed drift identically.
--]]
function RelayStabiliseRules.newState(seed: number): StateType
	return {
		elapsed = 0,
		needle = 0,
		progress = 0,
		seed = seed,
	}
end

--[[
	The wave-pair shove this instant, in needle units per second, independent of
	where the needle currently is. Positive pushes right.

	Bounded by WanderAmplitude — the two waves are normalised by their combined
	weight so their sum can never exceed it.
--]]
function RelayStabiliseRules.getWanderVelocity(state: StateType): number
	local config = GameConfig.Relay.Stabilise
	local phase = state.seed * math.pi * 2
	local primary = math.sin(state.elapsed * math.pi * 2 * config.DriftPrimaryHz + phase)
	local secondary = math.sin(
		state.elapsed * math.pi * 2 * config.DriftSecondaryHz + phase * SECONDARY_PHASE_RATIO
	)
	local weight = config.DriftSecondaryWeight
	return config.WanderAmplitude * (primary + weight * secondary) / (1 + weight)
end

--[[
	The relay's total pull this instant, in needle units per second: the wander
	plus the instability that grows with how far off-centre the needle already
	is. Positive drags the needle right.

	Exposed because the UI leans the dial into the pull, and because the tests
	use it to synthesise flawless play.
--]]
function RelayStabiliseRules.getDriftVelocity(state: StateType): number
	return RelayStabiliseRules.getWanderVelocity(state)
		+ GameConfig.Relay.Stabilise.Instability * state.needle
end

--- True while the needle is inside the band that charges the relay.
function RelayStabiliseRules.isCentred(state: StateType): boolean
	return math.abs(state.needle) <= GameConfig.Relay.Stabilise.CentreHalfWidth
end

--- True once the relay is fully powered.
function RelayStabiliseRules.isComplete(state: StateType): boolean
	return state.progress >= 1
end

--[[
	Advances the session by one frame.

	@param state -- previous state (never mutated)
	@param deltaSeconds -- frame time; clamped to MAX_STEP_SECONDS
	@param nudgeAxis -- player input, -1 (left) .. 1 (right). Clamped, and
	                    analog on purpose so a thumbstick can feather it.
	@return the new state
--]]
function RelayStabiliseRules.step(state: StateType, deltaSeconds: number, nudgeAxis: number): StateType
	local config = GameConfig.Relay.Stabilise
	local delta = math.clamp(deltaSeconds, 0, MAX_STEP_SECONDS)

	-- Drift is read at the start of the step, before elapsed advances, so a
	-- caller can predict this frame's pull from the state it already holds.
	local velocity = RelayStabiliseRules.getDriftVelocity(state)
		+ math.clamp(nudgeAxis, -1, 1) * config.NudgeSpeedPerSecond
	local needle = math.clamp(state.needle + velocity * delta, -1, 1)

	local progress = state.progress
	if math.abs(needle) <= config.CentreHalfWidth then
		progress = math.min(1, progress + delta / GameConfig.Relay.HoldSeconds)
	else
		progress = math.max(0, progress - delta / config.DecaySecondsToZero)
	end

	return {
		elapsed = state.elapsed + delta,
		needle = needle,
		progress = progress,
		seed = state.seed,
	}
end

return RelayStabiliseRules
