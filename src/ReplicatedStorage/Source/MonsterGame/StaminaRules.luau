--!strict

--[[
	Pure stamina/sprint state machine. One `step` per frame decides whether the
	player is sprinting this instant and how much stamina is left.

	Rules:
	  - Sprinting requires the sprint input held, the player actually moving,
	    stamina above zero, and no exhaustion lockout.
	  - Sprinting drains stamina; anything else regenerates it after a short
	    pause (RegenDelaySeconds) so tapping sprint cannot dodge the cost.
	  - Hitting zero sets the exhaustion lockout: no sprint at all until
	    stamina climbs back to SprintUnlockFraction of maximum.
	  - Holding sprint while standing still costs nothing.

	Kept free of Roblox instance dependencies so it is unit-testable. All
	tuning lives in GameConfig.Stamina.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

-- A frame this long is a hitch, not gameplay: never let one eat the whole bar
local MAX_STEP_SECONDS = 0.25

export type StateType = {
	stamina: number, -- 0 .. GameConfig.Stamina.MaxStamina
	isSprinting: boolean, -- sprinting during the step that produced this state
	isExhausted: boolean, -- ran dry; no sprint until SprintUnlockFraction refills
	regenDelayRemaining: number, -- seconds left before stamina starts coming back
}

local StaminaRules = {}

-- Fresh state: full bar, standing, no lockout
function StaminaRules.newState(): StateType
	return {
		stamina = GameConfig.Stamina.MaxStamina,
		isSprinting = false,
		isExhausted = false,
		regenDelayRemaining = 0,
	}
end

--[[
	Advances the stamina state by one frame.

	@param state -- previous state (never mutated)
	@param deltaSeconds -- frame time; clamped to MAX_STEP_SECONDS
	@param wantsSprint -- sprint input held this frame
	@param isMoving -- the character is actually moving under its own power
	@return the new state
--]]
function StaminaRules.step(
	state: StateType,
	deltaSeconds: number,
	wantsSprint: boolean,
	isMoving: boolean
): StateType
	local config = GameConfig.Stamina
	local delta = math.clamp(deltaSeconds, 0, MAX_STEP_SECONDS)

	local stamina = state.stamina
	local isExhausted = state.isExhausted
	local regenDelayRemaining = state.regenDelayRemaining

	local isSprinting = wantsSprint and isMoving and not isExhausted and stamina > 0

	if isSprinting then
		stamina = math.max(0, stamina - config.DrainPerSecond * delta)
		regenDelayRemaining = config.RegenDelaySeconds
		if stamina <= 0 then
			isExhausted = true
		end
	else
		regenDelayRemaining = math.max(0, regenDelayRemaining - delta)
		if regenDelayRemaining <= 0 then
			stamina = math.min(config.MaxStamina, stamina + config.RegenPerSecond * delta)
		end
	end

	if isExhausted and stamina >= config.MaxStamina * config.SprintUnlockFraction then
		isExhausted = false
	end

	return {
		stamina = stamina,
		isSprinting = isSprinting,
		isExhausted = isExhausted,
		regenDelayRemaining = regenDelayRemaining,
	}
end

-- Move speed this state implies, in studs/second
function StaminaRules.getSpeedStuds(state: StateType): number
	return if state.isSprinting then GameConfig.Stamina.SprintSpeedStuds else GameConfig.Stamina.WalkSpeedStuds
end

-- 0..1 bar fill for the HUD
function StaminaRules.getFraction(state: StateType): number
	return math.clamp(state.stamina / GameConfig.Stamina.MaxStamina, 0, 1)
end

return StaminaRules
