--!strict

--[[
	Relay Hunger's drain rules (design/gdd/monster-mutations.md).

	Left alone at a relay the group has already pressed, the monster works it
	back to red. The guardrails are the design: a run must always converge, and
	losing progress must never feel arbitrary.

	  - It must be standing at ONE pressed relay (DrainRadiusStuds) and not be
	    watched: any player with line of sight to it interrupts the drain, and
	    the hold restarts from full. Watch it and your work is safe.
	  - Moving to a different relay restarts the hold too, so it cannot bank
	    progress across the chamber.
	  - MaxDrainsPerChamber is a hard cap on how much a single chamber can lose.
	  - Once every relay is pressed the exit is open and nothing can be drained:
	    the last stretch is never taken back. That check lives with the caller,
	    which owns the relay tallies (canDrain).

	Pure and free of Roblox instance dependencies so it is unit-testable. All
	tuning lives in GameConfig.RelayHunger.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

-- A tick this long is a hitch, not gameplay: never let one finish a drain
local MAX_STEP_SECONDS = 0.5

export type StateType = {
	relayIndex: number?, -- the relay currently being worked on (nil = none)
	holdRemaining: number, -- seconds of unwatched work left before it flips
	drainsUsed: number, -- completed drains this chamber
}

local RelayHungerRules = {}

--- Fresh state: nothing drained yet this chamber.
function RelayHungerRules.newState(): StateType
	return {
		relayIndex = nil,
		holdRemaining = GameConfig.RelayHunger.DrainSeconds,
		drainsUsed = 0,
	}
end

--- True once this chamber has given up all the progress it is allowed to.
function RelayHungerRules.isExhausted(state: StateType): boolean
	return state.drainsUsed >= GameConfig.RelayHunger.MaxDrainsPerChamber
end

--[[
	May the monster drain anything right now?

	@param state -- current drain state
	@param relaysPressed -- how many relays are currently green
	@param relayTotal -- how many relays the chamber has
]]
function RelayHungerRules.canDrain(state: StateType, relaysPressed: number, relayTotal: number): boolean
	if RelayHungerRules.isExhausted(state) then
		return false
	end
	if relaysPressed <= 0 then
		return false -- nothing to undo
	end
	-- Exit open: progress is locked in for good.
	return relaysPressed < relayTotal
end

--[[
	Advances the drain by one think tick. Never mutates `state`.

	@param state -- previous drain state
	@param deltaSeconds -- time since the previous tick; clamped to MAX_STEP_SECONDS
	@param relayIndex -- the pressed relay it is standing at, or nil if none
	@param isWatched -- any player has line of sight to it this tick
	@return the next state, and whether a drain completed on this tick
]]
function RelayHungerRules.step(
	state: StateType,
	deltaSeconds: number,
	relayIndex: number?,
	isWatched: boolean
): (StateType, boolean)
	local fullHold = GameConfig.RelayHunger.DrainSeconds

	-- Not at a relay, being watched, or switched targets: the hold resets. There
	-- is no partial credit — interrupting it is a real save.
	if relayIndex == nil or isWatched or relayIndex ~= state.relayIndex then
		return {
			relayIndex = relayIndex,
			holdRemaining = fullHold,
			drainsUsed = state.drainsUsed,
		}, false
	end

	local holdRemaining = state.holdRemaining - math.clamp(deltaSeconds, 0, MAX_STEP_SECONDS)
	if holdRemaining > 0 then
		return {
			relayIndex = relayIndex,
			holdRemaining = holdRemaining,
			drainsUsed = state.drainsUsed,
		}, false
	end

	-- Done: the relay flips back and the cap moves one closer.
	return {
		relayIndex = nil,
		holdRemaining = fullHold,
		drainsUsed = state.drainsUsed + 1,
	}, true
end

--[[
	0..1 progress through the current drain, for the relay's warning light.
	0 when it is not working on anything.
]]
function RelayHungerRules.getDrainProgress(state: StateType): number
	local fullHold = GameConfig.RelayHunger.DrainSeconds
	if state.relayIndex == nil or fullHold <= 0 then
		return 0
	end
	return math.clamp(1 - state.holdRemaining / fullHold, 0, 1)
end

return RelayHungerRules
