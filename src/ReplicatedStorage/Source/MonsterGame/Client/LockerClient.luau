--!strict

--[[
	Being inside a locker, and watching one shake (design/gdd/chamber-lockers.md).

	Two independent jobs, both driven entirely by Attribute.LockerState — no
	remotes, no per-frame replication, same model as Attribute.RelayCalling:

	  - The local player's hide. Their character carries the attribute, so this
	    module drops the camera to the vent slit, makes their own body
	    invisible to them (it is between the camera and the door), and binds
	    the get-out input. During a Rattling it shakes the view, because the
	    only warning the occupant gets is what they can feel through the door.

	  - Every locker in the world. The locker MODEL carries the attribute too,
	    so a rattling door shakes for anybody who can see it — the tell belongs
	    to the room, not just to the person inside.

	The camera pose is derived from the character's own root rather than read
	off the locker: the server anchors the occupant facing out at a known
	height, so the slit is exactly CameraHeightStuds - 3 studs above the root,
	looking the way they face. That keeps this module from needing to find
	which locker it is in.
--]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Connections = require(ReplicatedStorage.Source.Connections)
local Network = require(ReplicatedStorage.Source.Network)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local LockerState = require(ReplicatedStorage.Source.MonsterGame.LockerState)
local UISurvivalHud = require(ReplicatedStorage.Source.UI.UILayers.UISurvivalHud)

local LEAVE_ACTION = "MonsterGameLeaveLocker"
-- The character's root is anchored 3 studs above the locker floor by
-- ChamberLockerServer; the slit is at GameConfig.Locker.CameraHeightStuds.
local ROOT_HEIGHT_STUDS = 3
local TAU = math.pi * 2

local LockerClient = {}

LockerClient._connections = Connections.new()
LockerClient._characterConnection = nil :: RBXScriptConnection?
LockerClient._renderConnection = nil :: RBXScriptConnection?
LockerClient._watchedDoors = {} :: { [Model]: RBXScriptConnection }
-- Doors currently shaking, each with the pose to shake around and settle back
-- to. The base is captured when the rattle starts, because the shake is a
-- purely local animation on a server-owned anchored part.
LockerClient._rattlingDoors = {} :: { [Model]: { door: Part, baseCFrame: CFrame } }
LockerClient._doorRenderConnection = nil :: RBXScriptConnection?
LockerClient._state = nil :: LockerState.EnumType?
LockerClient._hiddenParts = {} :: { BasePart }

local function getLocalCharacter(): Model?
	return Players.LocalPlayer.Character
end

local function getRoot(): BasePart?
	local character = getLocalCharacter()
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Eyes at the slit, facing the way the anchored character faces.
local function computeCameraCFrame(root: BasePart): CFrame
	local eye = root.Position + Vector3.new(0, GameConfig.Locker.CameraHeightStuds - ROOT_HEIGHT_STUDS, 0)
	local look = root.CFrame.LookVector
	return CFrame.lookAt(eye, eye + Vector3.new(look.X, 0, look.Z))
end

-- The occupant's own body sits between the camera and the door, so it is
-- hidden from them alone. LocalTransparencyModifier is client-only, so nobody
-- else's view of them changes.
local function setOwnCharacterVisible(isVisible: boolean)
	if isVisible then
		for _, part in LockerClient._hiddenParts do
			if part.Parent then
				part.LocalTransparencyModifier = 0
			end
		end
		table.clear(LockerClient._hiddenParts)
		return
	end

	local character = getLocalCharacter()
	if not character then
		return
	end
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			local part = descendant :: any
			part.LocalTransparencyModifier = 1
			table.insert(LockerClient._hiddenParts, part)
		end
	end
end

local function requestLeave(): Enum.ContextActionResult
	Network.fireServer(Network.RemoteEvents.RequestLeaveLocker)
	return Enum.ContextActionResult.Sink
end

local function bindLeaveInput()
	ContextActionService:BindAction(LEAVE_ACTION, function(_name, inputState: Enum.UserInputState)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		return requestLeave()
	end, true, Enum.KeyCode.E, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle(LEAVE_ACTION, GameString.ChamberLockerPromptAction)
end

local function unbindLeaveInput()
	ContextActionService:UnbindAction(LEAVE_ACTION)
end

local function stopHiding()
	local renderConnection = LockerClient._renderConnection
	if renderConnection then
		renderConnection:Disconnect()
		LockerClient._renderConnection = nil
	end
	unbindLeaveInput()
	setOwnCharacterVisible(true)

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		local character = getLocalCharacter()
		if character then
			camera.CameraSubject = character:FindFirstChildOfClass("Humanoid")
		end
	end
end

local function startHiding()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	setOwnCharacterVisible(false)
	bindLeaveInput()

	local config = GameConfig.Locker
	LockerClient._renderConnection = RunService.RenderStepped:Connect(function()
		local root = getRoot()
		local activeCamera = Workspace.CurrentCamera
		if not root or not activeCamera then
			return
		end
		local cframe = computeCameraCFrame(root)
		if LockerClient._state == LockerState.Rattling then
			-- Everything the occupant knows comes through the door.
			local phase = os.clock() * config.RattleShakeHz * TAU
			cframe = cframe
				* CFrame.new(math.sin(phase) * config.CameraShakeStuds, math.cos(phase * 1.7) * config.CameraShakeStuds, 0)
		end
		activeCamera.CFrame = cframe
	end)
end

local function applyState(state: LockerState.EnumType?)
	local previous = LockerClient._state
	if state == previous then
		return
	end
	LockerClient._state = state

	if state == nil then
		stopHiding()
		return
	end
	if previous == nil then
		startHiding()
		UISurvivalHud.showHitFeedback(GameString.LockerHidingHintKeyboard)
	end
	if state == LockerState.Rattling then
		UISurvivalHud.showHitFeedback(GameString.LockerBailHint)
	end
end

local function watchCharacter(character: Model)
	local connection = LockerClient._characterConnection
	if connection then
		connection:Disconnect()
	end
	LockerClient._characterConnection = character
		:GetAttributeChangedSignal(Attribute.LockerState)
		:Connect(function()
			applyState(character:GetAttribute(Attribute.LockerState) :: LockerState.EnumType?)
		end)
	applyState(character:GetAttribute(Attribute.LockerState) :: LockerState.EnumType?)
end

-- Every locker in the world: a rattling door shakes for anybody watching.
local function refreshDoor(model: Model)
	local state = model:GetAttribute(Attribute.LockerState)
	local door = model:FindFirstChild(ArenaObjectName.ChamberLockerDoor) :: Part?
	if state == LockerState.Rattling and door then
		if not LockerClient._rattlingDoors[model] then
			LockerClient._rattlingDoors[model] = { door = door, baseCFrame = door.CFrame }
		end
		return
	end

	local shaking = LockerClient._rattlingDoors[model]
	LockerClient._rattlingDoors[model] = nil
	-- Settle it back shut. The server owns the authoritative pose, but the
	-- shake was ours, so undoing it has to be ours too.
	if shaking and shaking.door.Parent then
		shaking.door.CFrame = shaking.baseCFrame
	end
end

local function watchLocker(model: Model)
	if LockerClient._watchedDoors[model] then
		return
	end
	LockerClient._watchedDoors[model] = model
		:GetAttributeChangedSignal(Attribute.LockerState)
		:Connect(function()
			refreshDoor(model)
		end)
	refreshDoor(model)
end

local function forgetLocker(model: Model)
	local connection = LockerClient._watchedDoors[model]
	if connection then
		connection:Disconnect()
		LockerClient._watchedDoors[model] = nil
	end
	LockerClient._rattlingDoors[model] = nil
end

local function isLockerModel(instance: Instance): boolean
	return instance:IsA("Model") and instance.Name == ArenaObjectName.ChamberLockerModel
end

function LockerClient.start()
	local player = Players.LocalPlayer
	if player.Character then
		watchCharacter(player.Character)
	end
	LockerClient._connections:add(player.CharacterAdded:Connect(function(character: Model)
		-- A fresh character is never hidden; drop any leftover locker camera.
		applyState(nil)
		watchCharacter(character)
	end))

	for _, descendant in Workspace:GetDescendants() do
		if isLockerModel(descendant) then
			watchLocker(descendant :: Model)
		end
	end
	LockerClient._connections:add(Workspace.DescendantAdded:Connect(function(descendant: Instance)
		if isLockerModel(descendant) then
			watchLocker(descendant :: Model)
		end
	end))
	LockerClient._connections:add(Workspace.DescendantRemoving:Connect(function(descendant: Instance)
		if isLockerModel(descendant) then
			forgetLocker(descendant :: Model)
		end
	end))

	local config = GameConfig.Locker
	LockerClient._doorRenderConnection = RunService.RenderStepped:Connect(function()
		local phase = os.clock() * config.RattleShakeHz * TAU
		local offset = math.sin(phase) * config.RattleShakeStuds
		for model, shaking in LockerClient._rattlingDoors do
			if shaking.door.Parent then
				-- Around the captured base pose, along the door's own normal:
				-- it strains outward against whatever is holding it shut.
				-- Offsetting from the base (never from the current CFrame)
				-- keeps the shake from walking the door out of its frame.
				shaking.door.CFrame = shaking.baseCFrame * CFrame.new(0, 0, offset)
			else
				forgetLocker(model)
			end
		end
	end)
end

function LockerClient.stop()
	LockerClient._connections:disconnect()
	local characterConnection = LockerClient._characterConnection
	if characterConnection then
		characterConnection:Disconnect()
		LockerClient._characterConnection = nil
	end
	local doorRenderConnection = LockerClient._doorRenderConnection
	if doorRenderConnection then
		doorRenderConnection:Disconnect()
		LockerClient._doorRenderConnection = nil
	end
	for model in LockerClient._watchedDoors do
		forgetLocker(model)
	end
	applyState(nil)
end

return LockerClient
