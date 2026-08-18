--!strict

--[[
	Every survivor carries a flashlight.

	The chamber is lit only by narrow lamp cones (GameConfig.Lighting), so the
	flashlight is how a player reads the dark between them: a focused beam that
	sweeps where they look, plus a faint spill so their own feet are not pitch
	black.

	Replication model — lights created by a client are local to that client, so
	each client builds a rig for EVERY character and the shared truth is one
	replicated attribute:

	  local toggle -> Attribute.FlashlightOn on the character (server-owned,
	  FlashlightServer) -> every client shows/hides that character's beam.

	The local toggle also flips its own rig immediately, so pressing F feels
	instant instead of waiting on the round trip.

	Aim: the local player's beam follows their camera (pitch included, so you
	can sweep a floor or a ceiling) whenever the camera is looking through
	their own character; remote players' beams follow their head's facing,
	which is all the server replicates. A remote player looking straight down
	therefore reads as looking level to everyone else.

	Input: F on keyboard, ButtonY on gamepad, and the HUD's touch button
	(MonsterGameClient wires UISurvivalHud.flashlightToggleRequested in).

	Static Hide: while that passive is installed on the monster
	(MonsterGameClient calls setStaticHideActive), every beam degrades the
	closer its holder is to the monster — shorter throw, dimmer bulb, and a
	flicker that becomes a blackout strobe for whoever it is chasing. The curve
	is pure (StaticHideRules) and the inputs are things every client already
	has (the rig's world position, the holder's replicated alert attribute), so
	the whole effect costs no remotes and shows on teammates' beams too.
--]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Connections = require(ReplicatedStorage.Source.Connections)
local Network = require(ReplicatedStorage.Source.Network)
local Signal = require(ReplicatedStorage.Source.Signal)
local SoundManager = require(ReplicatedStorage.Source.SoundManager)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local SoundName = require(ReplicatedStorage.Source.SharedConstants.SoundName)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MonsterAlertMode = require(ReplicatedStorage.Source.MonsterGame.MonsterAlertMode)
local StaticHideRules = require(ReplicatedStorage.Source.MonsterGame.StaticHideRules)

local localPlayer = Players.LocalPlayer :: Player

local ACTION_NAME = "MonsterGameFlashlight"
local RIG_FOLDER_NAME = "LocalFlashlights"
local EMITTER_NAME = "FlashlightEmitter"

type Rig = {
	character: Model,
	head: BasePart,
	emitter: Part,
	beam: SpotLight,
	spill: PointLight,
	connections: Connections.ClassType,
}

local FlashlightClient = {}
FlashlightClient.changed = Signal.new() :: Signal.ClassType -- (isOn: boolean) local player's flashlight, for the HUD
FlashlightClient._rigByPlayer = {} :: { [Player]: Rig }
FlashlightClient._isLocalOn = GameConfig.Flashlight.StartsOn
FlashlightClient._connections = Connections.new()
FlashlightClient._rigFolder = nil :: Folder?
FlashlightClient._isStaticHideActive = false
FlashlightClient._monsterRoot = nil :: BasePart?

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function getRigFolder(): Folder
	local existing = FlashlightClient._rigFolder
	if existing and existing.Parent then
		return existing
	end
	-- Client-created and never replicated: emitters live outside the character
	-- so nothing that walks a character's descendants has to know about them.
	local folder = Instance.new("Folder")
	folder.Name = RIG_FOLDER_NAME
	folder.Parent = Workspace
	FlashlightClient._rigFolder = folder
	return folder
end

-- The monster's anchored root, cached until it is torn down. nil before the
-- rig exists (lobby) — Static Hide simply has nothing to measure against.
local function getMonsterRoot(): BasePart?
	local cached = FlashlightClient._monsterRoot
	if cached and cached.Parent then
		return cached
	end
	FlashlightClient._monsterRoot = nil

	local model = Workspace:FindFirstChild(ArenaObjectName.MonsterModel)
	if not model then
		return nil
	end
	local root = model:FindFirstChild(ArenaObjectName.MonsterRoot)
	if root and root:IsA("BasePart") then
		FlashlightClient._monsterRoot = root
		return root
	end
	return nil
end

--- Writes one beam state onto a rig; every value is the configured value
--- scaled, so a clean beam restores the flashlight exactly.
local function applyBeam(rig: Rig, beam: StaticHideRules.BeamType)
	local config = GameConfig.Flashlight
	rig.beam.Range = config.BeamRangeStuds * beam.rangeFraction
	rig.beam.Brightness = config.BeamBrightness * beam.brightnessFraction
	rig.spill.Range = config.SpillRangeStuds * beam.rangeFraction
	rig.spill.Brightness = config.SpillBrightness * beam.brightnessFraction
end

-- Static Hide's per-frame degradation for one rig. Distance is measured from
-- the holder rather than the emitter, and the alert attribute is that holder's
-- own, so the strobe belongs to whoever is being chased.
local function applyStaticHide(rig: Rig)
	local monsterRoot = getMonsterRoot()
	if not monsterRoot then
		applyBeam(rig, StaticHideRules.getCleanBeam())
		return
	end

	local isChaseAlert = rig.character:GetAttribute(Attribute.MonsterAlert) == MonsterAlertMode.Chase
	applyBeam(
		rig,
		StaticHideRules.computeBeam(
			(monsterRoot.Position - rig.head.Position).Magnitude,
			isChaseAlert,
			os.clock()
		)
	)
end

local function setRigEnabled(rig: Rig, isOn: boolean)
	rig.beam.Enabled = isOn
	rig.spill.Enabled = isOn
end

local function destroyRig(player: Player)
	local rig = FlashlightClient._rigByPlayer[player]
	if not rig then
		return
	end
	FlashlightClient._rigByPlayer[player] = nil
	rig.connections:disconnect()
	rig.emitter:Destroy()
end

--- Builds the (client-local) emitter for one character and starts tracking its
--- replicated on/off attribute.
local function buildRig(player: Player, character: Model)
	destroyRig(player)

	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end

	local config = GameConfig.Flashlight
	local beamColor = toColor3(config.BeamColorRGB)

	-- Anchored and unwelded: the emitter is teleported each frame, so it must
	-- never take part in the character's physics.
	local emitter = Instance.new("Part")
	emitter.Name = EMITTER_NAME
	emitter.Size = Vector3.new(0.2, 0.2, 0.2)
	emitter.Anchored = true
	emitter.CanCollide = false
	emitter.CanQuery = false
	emitter.CanTouch = false
	emitter.CastShadow = false
	emitter.Transparency = 1
	emitter.CFrame = head.CFrame
	emitter.Parent = getRigFolder()

	local beam = Instance.new("SpotLight")
	beam.Name = "FlashlightBeam"
	beam.Color = beamColor
	beam.Brightness = config.BeamBrightness
	beam.Range = config.BeamRangeStuds
	beam.Angle = config.BeamAngleDegrees
	beam.Face = Enum.NormalId.Front -- the part's LookVector
	beam.Shadows = config.BeamCastsShadows
	beam.Parent = emitter

	-- Unshadowed so it cannot silhouette the holder; kept short-range because
	-- a shadowless light leaks through walls.
	local spill = Instance.new("PointLight")
	spill.Name = "FlashlightSpill"
	spill.Color = beamColor
	spill.Brightness = config.SpillBrightness
	spill.Range = config.SpillRangeStuds
	spill.Shadows = false
	spill.Parent = emitter

	local rig: Rig = {
		character = character,
		head = head,
		emitter = emitter,
		beam = beam,
		spill = spill,
		connections = Connections.new(),
	}
	FlashlightClient._rigByPlayer[player] = rig

	local function applyAttribute()
		local isOn = character:GetAttribute(Attribute.FlashlightOn)
		if isOn == nil then
			-- Attribute not replicated yet: assume the configured default so a
			-- fresh character is never briefly dark.
			isOn = GameConfig.Flashlight.StartsOn
		end
		setRigEnabled(rig, isOn == true)
		if player == localPlayer then
			FlashlightClient._setLocalState(isOn == true, false)
		end
	end

	rig.connections:add(character:GetAttributeChangedSignal(Attribute.FlashlightOn):Connect(function()
		applyAttribute()
		-- Only for other players: the local click is 2D and already fired from
		-- _setLocalState the moment F was pressed. Wrapped instead of folded
		-- into applyAttribute so the initial call below stays silent.
		if player ~= localPlayer then
			SoundManager:PlayLocalSound(SoundName.FlashlightToggle, rig.head)
		end
	end))
	rig.connections:add(head.Destroying:Connect(function()
		destroyRig(player)
	end))
	applyAttribute()

	-- The local player's own toggle wins until the server echoes it back.
	if player == localPlayer then
		setRigEnabled(rig, FlashlightClient._isLocalOn)
	end
end

-- Aim: camera for the local player (so the beam sweeps with the view), head
-- facing for everyone else. The emitter sits ahead of the head so the holder's
-- own body is not standing inside its beam.
local function updateRig(player: Player, rig: Rig)
	if not rig.head.Parent then
		destroyRig(player)
		return
	end

	local lookVector = rig.head.CFrame.LookVector
	if player == localPlayer then
		-- Only follow the camera while it is actually looking through this
		-- character. While spectating (CameraDirector) or during a scripted
		-- camera move, the view sits elsewhere and a camera-aimed beam would
		-- swing off the jarred body for everyone watching.
		local camera = Workspace.CurrentCamera
		local subject = if camera then camera.CameraSubject else nil
		if camera and subject and subject:IsDescendantOf(rig.character) then
			lookVector = camera.CFrame.LookVector
		end
	end

	local origin = rig.head.Position + lookVector * GameConfig.Flashlight.OffsetStuds
	rig.emitter.CFrame = CFrame.lookAt(origin, origin + lookVector)

	if FlashlightClient._isStaticHideActive then
		applyStaticHide(rig)
	end
end

--[[
	Turns Static Hide's light corruption on or off for every beam. Called from
	MonsterGameClient whenever the snapshot's installed mutations change;
	switching it off restores every rig to the configured beam at once instead
	of leaving a rig stuck at whatever fraction it was last drawn with.
]]
function FlashlightClient.setStaticHideActive(isActive: boolean)
	if FlashlightClient._isStaticHideActive == isActive then
		return
	end
	FlashlightClient._isStaticHideActive = isActive
	if not isActive then
		for _, rig in FlashlightClient._rigByPlayer do
			applyBeam(rig, StaticHideRules.getCleanBeam())
		end
	end
end

function FlashlightClient._setLocalState(isOn: boolean, shouldTellServer: boolean)
	if shouldTellServer then
		Network.fireServer(Network.RemoteEvents.SetFlashlightOn, isOn)
	end
	if FlashlightClient._isLocalOn == isOn then
		return
	end
	FlashlightClient._isLocalOn = isOn
	SoundManager:PlaySFX1(SoundName.FlashlightToggle)

	local rig = FlashlightClient._rigByPlayer[localPlayer]
	if rig then
		setRigEnabled(rig, isOn)
	end
	FlashlightClient.changed:Fire(isOn)
end

--- Flips the local flashlight. Applied locally at once, then sent to the
--- server, which republishes it to everyone else.
function FlashlightClient.toggle()
	FlashlightClient._setLocalState(not FlashlightClient._isLocalOn, true)
end

function FlashlightClient.isOn(): boolean
	return FlashlightClient._isLocalOn
end

local function watchPlayer(player: Player)
	FlashlightClient._connections:add(player.CharacterAdded:Connect(function(character: Model)
		buildRig(player, character)
	end))
	FlashlightClient._connections:add(player.CharacterRemoving:Connect(function()
		destroyRig(player)
	end))
	local character = player.Character
	if character then
		buildRig(player, character)
	end
end

function FlashlightClient.start()
	ContextActionService:BindAction(ACTION_NAME, function(_actionName, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			FlashlightClient.toggle()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonY)

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	FlashlightClient._connections:add(Players.PlayerAdded:Connect(watchPlayer))
	FlashlightClient._connections:add(Players.PlayerRemoving:Connect(destroyRig))

	FlashlightClient._connections:add(RunService.RenderStepped:Connect(function()
		for player, rig in FlashlightClient._rigByPlayer do
			updateRig(player, rig)
		end
	end))

	FlashlightClient.changed:Fire(FlashlightClient._isLocalOn)
end

function FlashlightClient.stop()
	FlashlightClient._isStaticHideActive = false
	FlashlightClient._monsterRoot = nil
	ContextActionService:UnbindAction(ACTION_NAME)
	FlashlightClient._connections:disconnect()
	for player in FlashlightClient._rigByPlayer do
		destroyRig(player)
	end
	local folder = FlashlightClient._rigFolder
	if folder then
		folder:Destroy()
		FlashlightClient._rigFolder = nil
	end
end

return FlashlightClient
