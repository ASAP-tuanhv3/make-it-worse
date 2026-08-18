--!strict

--[[
	The monster's perception and alert state machine
	(design/gdd/monster-in-chamber.md, ADR-004).

	Two pure pieces, both free of Roblox instance dependencies so they can be
	unit-tested headlessly:

	  - canSense: is this player perceivable right now? A player is sensed
	    when the grid says there is line of sight AND either they are inside
	    the forward vision cone within SightRangeStuds, or they are close
	    enough to be felt regardless of facing (ProximitySenseRadiusStuds —
	    you cannot stand silently at its shoulder).
	  - step: one tick of Patrol -> Chase -> Investigate -> Patrol. Sensing a
	    player always means Chase. Losing them means Investigate, which
	    survives LoseSightGraceSeconds or until the monster reaches their
	    last known position — whichever comes first — so a single corner is
	    not enough to shake it.

	All tuning lives in GameConfig.Monster.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MonsterAlertMode = require(ReplicatedStorage.Source.MonsterGame.MonsterAlertMode)

local EPSILON = 1e-4

export type StateType = {
	mode: MonsterAlertMode.EnumType,
	graceRemaining: number, -- seconds of Investigate left before giving up (0 outside Investigate)
}

local MonsterSenses = {}

local function flatten(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

--[[
	True when the monster perceives a target at this instant.

	@param fromPosition -- the monster's world position
	@param lookDirection -- the direction it faces (its root CFrame LookVector)
	@param targetPosition -- the player's world position
	@param hasLineOfSight -- grid line of sight, from ChamberNav.hasLineOfSight;
	       required for every kind of sensing, so walls always hide
]]
function MonsterSenses.canSense(
	fromPosition: Vector3,
	lookDirection: Vector3,
	targetPosition: Vector3,
	hasLineOfSight: boolean
): boolean
	if not hasLineOfSight then
		return false
	end

	local offset = flatten(targetPosition - fromPosition)
	local distance = offset.Magnitude

	-- Close enough to hear/feel: facing does not matter this near.
	if distance <= GameConfig.Monster.ProximitySenseRadiusStuds then
		return true
	end
	if distance > GameConfig.Monster.SightRangeStuds then
		return false
	end

	local look = flatten(lookDirection)
	if look.Magnitude <= EPSILON then
		return false
	end

	-- Inside the forward cone: half the total cone angle to either side.
	local cosineToTarget = look.Unit:Dot(offset.Unit)
	return cosineToTarget >= math.cos(math.rad(GameConfig.Monster.SightConeDegrees / 2))
end

--- Fresh alert state: patrolling, nobody seen yet.
function MonsterSenses.newState(): StateType
	return {
		mode = MonsterAlertMode.Patrol,
		graceRemaining = 0,
	}
end

--[[
	Advances the alert state by one think tick. Never mutates `state`.

	@param state -- previous alert state
	@param deltaSeconds -- time since the previous tick
	@param isTargetSensed -- canSense() was true for some active player
	@param hasReachedLastKnown -- the monster stands at the position where it
	       last saw its target (only meaningful while investigating)
	@return the next alert state
]]
function MonsterSenses.step(
	state: StateType,
	deltaSeconds: number,
	isTargetSensed: boolean,
	hasReachedLastKnown: boolean
): StateType
	-- Sight beats everything: re-acquiring mid-investigation resumes the chase.
	if isTargetSensed then
		return {
			mode = MonsterAlertMode.Chase,
			graceRemaining = GameConfig.Monster.LoseSightGraceSeconds,
		}
	end

	if state.mode == MonsterAlertMode.Chase then
		-- Lost them this tick: start the full grace window at their last position.
		return {
			mode = MonsterAlertMode.Investigate,
			graceRemaining = GameConfig.Monster.LoseSightGraceSeconds,
		}
	end

	if state.mode == MonsterAlertMode.Investigate then
		if hasReachedLastKnown then
			return MonsterSenses.newState()
		end
		local remaining = state.graceRemaining - math.max(0, deltaSeconds)
		if remaining <= 0 then
			return MonsterSenses.newState()
		end
		return {
			mode = MonsterAlertMode.Investigate,
			graceRemaining = remaining,
		}
	end

	return MonsterSenses.newState()
end

return MonsterSenses
