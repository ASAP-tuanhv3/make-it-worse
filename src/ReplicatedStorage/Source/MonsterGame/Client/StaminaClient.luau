--!strict

--[[
	Sprint input + stamina simulation for the local player.

	The player walks at GameConfig.Stamina.WalkSpeedStuds by default and sprints
	at SprintSpeedStuds while the sprint input is held and stamina lasts. The
	rules themselves live in the pure StaminaRules module; this module owns the
	Roblox side: input binding, the per-frame step, and pushing the resulting
	speed through LocalWalkJumpManager's walk ValueManager (never Humanoid
	.WalkSpeed directly).

	Sprint is bound to Shift on keyboard, ButtonL2 on gamepad, and — via
	setTouchSprintHeld — the HUD's on-screen hold button on touch devices.

	Stamina is simulated on the client that owns the character: it drives that
	client's own movement speed and its own HUD, and nothing on the server
	depends on it. `changed` fires whenever the meter or its state moves so the
	HUD can render it.
--]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Connections = require(ReplicatedStorage.Source.Connections)
local LocalWalkJumpManager = require(ReplicatedStorage.Source.LocalWalkJumpManager)
local Signal = require(ReplicatedStorage.Source.Signal)
local CharacterLoadedWrapper = require(ReplicatedStorage.Source.CharacterLoadedWrapper)
local StaminaRules = require(ReplicatedStorage.Source.MonsterGame.StaminaRules)

local localPlayer = Players.LocalPlayer :: Player

local SPRINT_ACTION_NAME = "MonsterGameSprint"
local SPEED_MULTIPLIER_KEY = "MonsterGameStamina"
local MOVE_THRESHOLD = 0.1 -- MoveDirection magnitude that counts as "actually moving"
local FRACTION_EPSILON = 0.002 -- smallest bar change worth telling the HUD about

local StaminaClient = {}
StaminaClient.changed = Signal.new() :: Signal.ClassType -- (fraction: number, isSprinting: boolean, isExhausted: boolean)
StaminaClient._state = StaminaRules.newState()
StaminaClient._isKeyHeld = false
StaminaClient._isTouchHeld = false
StaminaClient._isSprintAllowed = true
StaminaClient._connections = Connections.new()
StaminaClient._characterLoadedWrapper = nil :: CharacterLoadedWrapper.ClassType?
StaminaClient._lastReportedFraction = -1
StaminaClient._lastReportedSprinting = false
StaminaClient._lastReportedExhausted = false

local function getHumanoid(): Humanoid?
	local character = localPlayer.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

-- Moves the walk ValueManager onto the target speed. The manager's base value
-- is StarterPlayer.CharacterWalkSpeed, so the stamina system contributes a
-- named multiplier rather than writing WalkSpeed itself.
local function applySpeed(targetSpeedStuds: number)
	local baseSpeed = StarterPlayer.CharacterWalkSpeed
	local multiplier = if baseSpeed > 0 then targetSpeedStuds / baseSpeed else 1
	LocalWalkJumpManager.getWalkValueManager():setMultiplier(SPEED_MULTIPLIER_KEY, multiplier)
end

local function reportIfChanged()
	local state = StaminaClient._state
	local fraction = StaminaRules.getFraction(state)

	local hasChanged = state.isSprinting ~= StaminaClient._lastReportedSprinting
		or state.isExhausted ~= StaminaClient._lastReportedExhausted
		or math.abs(fraction - StaminaClient._lastReportedFraction) >= FRACTION_EPSILON
	if not hasChanged then
		return
	end

	StaminaClient._lastReportedFraction = fraction
	StaminaClient._lastReportedSprinting = state.isSprinting
	StaminaClient._lastReportedExhausted = state.isExhausted
	StaminaClient.changed:Fire(fraction, state.isSprinting, state.isExhausted)
end

function StaminaClient._step(deltaSeconds: number)
	local humanoid = getHumanoid()
	local wantsSprint = StaminaClient._isSprintAllowed
		and (StaminaClient._isKeyHeld or StaminaClient._isTouchHeld)
		and humanoid ~= nil
	local isMoving = humanoid ~= nil and (humanoid :: Humanoid).MoveDirection.Magnitude > MOVE_THRESHOLD

	StaminaClient._state = StaminaRules.step(StaminaClient._state, deltaSeconds, wantsSprint, isMoving)

	applySpeed(StaminaRules.getSpeedStuds(StaminaClient._state))
	reportIfChanged()
end

function StaminaClient._bindSprintAction()
	ContextActionService:BindAction(SPRINT_ACTION_NAME, function(_actionName, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			StaminaClient._isKeyHeld = true
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			StaminaClient._isKeyHeld = false
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL2)
end

-- Called by the HUD's on-screen hold button (touch devices)
function StaminaClient.setTouchSprintHeld(isHeld: boolean)
	StaminaClient._isTouchHeld = isHeld
end

-- Captured players (and anyone else who must not sprint) are gated here rather
-- than by unbinding input, so releasing the gate resumes an already-held key.
function StaminaClient.setSprintAllowed(isAllowed: boolean)
	StaminaClient._isSprintAllowed = isAllowed
end

function StaminaClient.getState(): StaminaRules.StateType
	return StaminaClient._state
end

function StaminaClient.start()
	LocalWalkJumpManager.setup()
	StaminaClient._bindSprintAction()
	applySpeed(StaminaRules.getSpeedStuds(StaminaClient._state))

	-- A fresh character starts with a full bar and no lockout
	local characterLoadedWrapper = CharacterLoadedWrapper.new(localPlayer)
	StaminaClient._characterLoadedWrapper = characterLoadedWrapper
	StaminaClient._connections:add(characterLoadedWrapper.loaded:Connect(function()
		StaminaClient._state = StaminaRules.newState()
		applySpeed(StaminaRules.getSpeedStuds(StaminaClient._state))
		reportIfChanged()
	end))

	StaminaClient._connections:add(RunService.Heartbeat:Connect(function(deltaSeconds: number)
		StaminaClient._step(deltaSeconds)
	end))

	reportIfChanged()
end

function StaminaClient.stop()
	ContextActionService:UnbindAction(SPRINT_ACTION_NAME)
	StaminaClient._connections:disconnect()

	local characterLoadedWrapper = StaminaClient._characterLoadedWrapper
	if characterLoadedWrapper then
		characterLoadedWrapper:destroy()
		StaminaClient._characterLoadedWrapper = nil
	end

	StaminaClient._isKeyHeld = false
	StaminaClient._isTouchHeld = false
	LocalWalkJumpManager.getWalkValueManager():removeMultiplier(SPEED_MULTIPLIER_KEY)
end

return StaminaClient
