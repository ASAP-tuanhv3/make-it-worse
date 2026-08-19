--!strict

--[[
	The relay stabilise minigame, for the local player
	(design/gdd/procedural-chamber.md).

	Grabbing a relay with its ProximityPrompt starts a session here. From that
	moment the relay is shouting — the server calls the monster to that exact
	spot on the first frame — and the player has to hold a drifting needle
	inside a centre band until the bar fills. The rules themselves live in the
	pure RelayStabiliseRules module; this module owns the Roblox side: input
	binding, the per-frame step, pinning the character, and telling the server
	how it ended.

	The relay PINS YOU. Walk and jump go to zero through LocalWalkJumpManager's
	value managers (never Humanoid.WalkSpeed directly) for as long as the
	session lasts. That is the point of the mechanic, not a side effect: the
	cost of powering a relay is standing still and loud while something comes
	for you. It also frees the strafe keys to drive the needle.

	Input, bound only while a session is live:
	  - keyboard: A / D and the arrow keys
	  - gamepad: the left thumbstick's X axis, analog so it can be feathered
	  - touch: setTouchNudge, driven by the HUD's on-screen buttons
	  - cancel: E, ButtonB, or Backspace — walking away is not an option

	Who decides what: this client simulates the needle and the bar, because a
	60Hz balancing act cannot be replicated without a remote per frame. The
	server never sees the needle. What it does check, when this module reports a
	finish, is that the player was on the relay long enough for even flawless
	play to have completed and is still standing there (ChamberServer
	._resolveSession). So the most a forged completion can buy is what a perfect
	player already gets, which is a trade worth making for a co-op PvE game.

	`sessionChanged` fires every frame of a live session, and once with nil when
	it ends. MonsterGameClient feeds it to the HUD dial.
--]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Connections = require(ReplicatedStorage.Source.Connections)
local LocalWalkJumpManager = require(ReplicatedStorage.Source.LocalWalkJumpManager)
local Network = require(ReplicatedStorage.Source.Network)
local Signal = require(ReplicatedStorage.Source.Signal)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local RelayStabiliseRules = require(ReplicatedStorage.Source.MonsterGame.RelayStabiliseRules)

local localPlayer = Players.LocalPlayer :: Player

local NUDGE_ACTION_NAME = "MonsterGameRelayNudge"
local CANCEL_ACTION_NAME = "MonsterGameRelayCancel"
local PIN_KEY = "MonsterGameRelayStabilise"
-- Thumbsticks rest a little off zero; below this the player is not asking for
-- anything and the relay should not be fighting a phantom input.
local GAMEPAD_DEADZONE = 0.15

type Session = {
	button: BasePart,
	state: RelayStabiliseRules.StateType,
}

local RelayStabiliseClient = {}

--- (state: RelayStabiliseRules.StateType?, wasCompleted: boolean?) the local
--- player's live stabilise. state is nil the moment the session ends, and
--- wasCompleted then says whether the relay was powered or given up on. Wired
--- to the HUD dial by MonsterGameClient.
RelayStabiliseClient.sessionChanged = Signal.new() :: Signal.ClassType

RelayStabiliseClient._connections = Connections.new()
RelayStabiliseClient._session = nil :: Session?
-- Each keyboard direction is tracked separately so that holding both and
-- releasing one leaves the other still driving the needle — in a timing
-- minigame, a dead key after a panicky double-press is a lost relay.
RelayStabiliseClient._keyHeld = { [-1] = false, [1] = false }
RelayStabiliseClient._gamepadAxis = 0
RelayStabiliseClient._touchAxis = 0
-- Seeds are only ever local, so a plain counter is enough to make consecutive
-- relays drift differently without reaching for math.random.
RelayStabiliseClient._nextSeed = 0

local function isRelayButton(instance: Instance?): boolean
	return instance ~= nil
		and instance:IsA("BasePart")
		and instance.Name == ArenaObjectName.ChamberRelayButton
end

--- Nudge input this frame, -1 .. 1. The sources are summed rather than
--- prioritised so a player on a hybrid device is never fighting themselves,
--- and holding both keyboard directions cancels out rather than picking one.
local function getNudgeAxis(): number
	local keyboard = 0
	if RelayStabiliseClient._keyHeld[-1] then
		keyboard -= 1
	end
	if RelayStabiliseClient._keyHeld[1] then
		keyboard += 1
	end
	return math.clamp(
		keyboard + RelayStabiliseClient._gamepadAxis + RelayStabiliseClient._touchAxis,
		-1,
		1
	)
end

--- Freeze or release the character. A pinned player cannot walk or jump, which
--- is the whole cost of powering a relay.
local function setPinned(isPinned: boolean)
	local walk = LocalWalkJumpManager.getWalkValueManager()
	local jump = LocalWalkJumpManager.getJumpValueManager()
	if isPinned then
		walk:setMultiplier(PIN_KEY, 0)
		jump:setMultiplier(PIN_KEY, 0)
	else
		walk:removeMultiplier(PIN_KEY)
		jump:removeMultiplier(PIN_KEY)
	end
end

--[[
	Ends the live session, unpins the player, and tells the server how it went.

	The server re-checks the claim before powering anything, so this is a report
	rather than an instruction. Idempotent: every path that can end a session
	(finished, cancelled, died, chamber gone) may call it.
--]]
function RelayStabiliseClient.endSession(didComplete: boolean)
	local session = RelayStabiliseClient._session
	if not session then
		return
	end
	RelayStabiliseClient._session = nil

	ContextActionService:UnbindAction(NUDGE_ACTION_NAME)
	ContextActionService:UnbindAction(CANCEL_ACTION_NAME)
	RelayStabiliseClient._keyHeld[-1] = false
	RelayStabiliseClient._keyHeld[1] = false
	RelayStabiliseClient._gamepadAxis = 0
	RelayStabiliseClient._touchAxis = 0
	setPinned(false)

	Network.fireServer(Network.RemoteEvents.RelayStabiliseEnded, session.button, didComplete)
	RelayStabiliseClient.sessionChanged:Fire(nil, didComplete)
end

local function bindInput()
	ContextActionService:BindAction(NUDGE_ACTION_NAME, function(
		_actionName,
		inputState: Enum.UserInputState,
		inputObject: InputObject
	)
		if inputObject.KeyCode == Enum.KeyCode.Thumbstick1 then
			local x = inputObject.Position.X
			RelayStabiliseClient._gamepadAxis = if math.abs(x) < GAMEPAD_DEADZONE then 0 else x
			return Enum.ContextActionResult.Sink
		end

		local direction = if inputObject.KeyCode == Enum.KeyCode.A
				or inputObject.KeyCode == Enum.KeyCode.Left
			then -1
			elseif inputObject.KeyCode == Enum.KeyCode.D or inputObject.KeyCode == Enum.KeyCode.Right then 1
			else 0
		if direction ~= 0 then
			RelayStabiliseClient._keyHeld[direction] = inputState == Enum.UserInputState.Begin
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Thumbstick1)

	ContextActionService:BindAction(CANCEL_ACTION_NAME, function(_actionName, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			RelayStabiliseClient.endSession(false)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
end

--[[
	Somebody grabbed a relay. The server has already started shouting; from here
	the needle is the player's problem.

	Re-grabbing the relay you are already on is ignored rather than restarted.
	The prompt stays live during a session, so it can be retriggered under your
	own feet — and a restart would both throw away your progress and race the
	cancel it would send for the old session.
--]]
local function beginSession(button: BasePart)
	local live = RelayStabiliseClient._session
	if live and live.button == button then
		return
	end
	RelayStabiliseClient.endSession(false)

	-- Fractional part of a golden-ratio walk: consecutive relays get seeds that
	-- are far apart, so no two in a row pull the same way.
	RelayStabiliseClient._nextSeed = (RelayStabiliseClient._nextSeed + 0.618034) % 1
	RelayStabiliseClient._session = {
		button = button,
		state = RelayStabiliseRules.newState(RelayStabiliseClient._nextSeed),
	}
	setPinned(true)
	bindInput()
	RelayStabiliseClient.sessionChanged:Fire(RelayStabiliseClient._session.state)
end

--- The HUD's on-screen nudge buttons (touch devices), -1 .. 1.
function RelayStabiliseClient.setTouchNudge(axis: number)
	RelayStabiliseClient._touchAxis = math.clamp(axis, -1, 1)
end

--- The live session's state, or nil when the player is not on a relay.
function RelayStabiliseClient.getState(): RelayStabiliseRules.StateType?
	local session = RelayStabiliseClient._session
	return if session then session.state else nil
end

local function step(deltaSeconds: number)
	local session = RelayStabiliseClient._session
	if not session then
		return
	end
	-- The relay went away underneath us (chamber torn down, or it was drained
	-- and rebuilt). Nothing to stabilise.
	if not session.button.Parent then
		RelayStabiliseClient.endSession(false)
		return
	end

	session.state = RelayStabiliseRules.step(session.state, deltaSeconds, getNudgeAxis())
	if RelayStabiliseRules.isComplete(session.state) then
		RelayStabiliseClient.endSession(true)
		return
	end
	RelayStabiliseClient.sessionChanged:Fire(session.state)
end

function RelayStabiliseClient.start()
	-- On the client this only fires for prompts THIS player triggered, so there
	-- is nothing to filter by player — only by "is this a relay".
	RelayStabiliseClient._connections:add(
		ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
			if player ~= localPlayer or not isRelayButton(prompt.Parent) then
				return
			end
			beginSession(prompt.Parent :: BasePart)
		end)
	)

	-- Dying mid-stabilise ends it. The server sweeps for this too, but the
	-- local player should not be left pinned to a relay they are no longer at.
	RelayStabiliseClient._connections:add(localPlayer.CharacterRemoving:Connect(function()
		RelayStabiliseClient.endSession(false)
	end))

	RelayStabiliseClient._connections:add(RunService.RenderStepped:Connect(step))
end

function RelayStabiliseClient.stop()
	RelayStabiliseClient.endSession(false)
	RelayStabiliseClient._connections:disconnect()
end

return RelayStabiliseClient
