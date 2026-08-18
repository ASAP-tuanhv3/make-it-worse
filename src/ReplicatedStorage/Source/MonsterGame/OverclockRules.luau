--!strict

--[[
	Overclocked Legs' chase-and-vent cycle (design/gdd/monster-mutations.md).

	With this passive installed the monster chases at OverclockedLegs
	.ChaseSpeedStuds — faster than a sprinting player — but it cannot hold that
	pace: chasing burns a heat budget, and when the budget runs out it stops
	dead and vents for VentSeconds, unable to move or attack. The counterplay
	is not to outrun it but to outlast it.

	  - Chasing drains the budget one second per second.
	  - Not chasing (patrol, investigate) refills it at BudgetRegenPerSecond,
	    so breaking line of sight buys back some of its next sprint but a
	    two-second corner does not reset the whole cycle.
	  - Venting always runs its full length, then hands back a full budget.

	Kept free of Roblox instance dependencies so it is unit-testable; all
	tuning lives in GameConfig.OverclockedLegs.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

-- A tick this long is a hitch, not gameplay: never let one skip a whole vent
local MAX_STEP_SECONDS = 0.5

export type StateType = {
	isVenting: boolean, -- stopped and venting: no movement, no attacks
	budgetRemaining: number, -- seconds of chase left before it must vent
	ventRemaining: number, -- seconds of vent left (0 unless venting)
}

local OverclockRules = {}

--- Fresh state: cool, full budget, not venting.
function OverclockRules.newState(): StateType
	return {
		isVenting = false,
		budgetRemaining = GameConfig.OverclockedLegs.VentAfterChaseSeconds,
		ventRemaining = 0,
	}
end

--[[
	Advances the cycle by one think tick. Never mutates `state`.

	@param state -- previous cycle state
	@param deltaSeconds -- time since the previous tick; clamped to MAX_STEP_SECONDS
	@param isChasing -- the monster is in Chase this tick
	@return the next cycle state
]]
function OverclockRules.step(state: StateType, deltaSeconds: number, isChasing: boolean): StateType
	local config = GameConfig.OverclockedLegs
	local delta = math.clamp(deltaSeconds, 0, MAX_STEP_SECONDS)

	if state.isVenting then
		local ventRemaining = state.ventRemaining - delta
		if ventRemaining > 0 then
			return {
				isVenting = true,
				budgetRemaining = 0,
				ventRemaining = ventRemaining,
			}
		end
		-- Vent finished: cool again, ready for another sprint.
		return OverclockRules.newState()
	end

	if isChasing then
		local budgetRemaining = state.budgetRemaining - delta
		if budgetRemaining <= 0 then
			return {
				isVenting = true,
				budgetRemaining = 0,
				ventRemaining = config.VentSeconds,
			}
		end
		return {
			isVenting = false,
			budgetRemaining = budgetRemaining,
			ventRemaining = 0,
		}
	end

	-- Prowling: heat bleeds off, but slower than it built up.
	return {
		isVenting = false,
		budgetRemaining = math.min(
			config.VentAfterChaseSeconds,
			state.budgetRemaining + config.BudgetRegenPerSecond * delta
		),
		ventRemaining = 0,
	}
end

--- Fraction of the vent still to run (1 at the start, 0 when cool). For tells.
function OverclockRules.getVentFraction(state: StateType): number
	if not state.isVenting or GameConfig.OverclockedLegs.VentSeconds <= 0 then
		return 0
	end
	return math.clamp(state.ventRemaining / GameConfig.OverclockedLegs.VentSeconds, 0, 1)
end

return OverclockRules
