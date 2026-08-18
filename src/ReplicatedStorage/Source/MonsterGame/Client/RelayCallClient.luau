--!strict

--[[
	The "you are calling it here" tell for relay holds
	(design/gdd/procedural-chamber.md).

	Powering a relay takes a GameConfig.Relay.HoldSeconds hold, and the hold
	broadcasts: the monster is called to that exact spot on the first frame of
	it. This module draws what that broadcast looks like, and it draws it for
	EVERY relay anyone is holding, not just the local player's — the whole team
	needs to see which room just rang the bell.

	The shared truth is one replicated attribute, Attribute.RelayCalling, set on
	the relay's button by ChamberBuilder for as long as somebody is holding it.
	Same model as Attribute.FlashlightOn: no remotes, and every client animates
	locally instead of the server pushing part properties every frame.

	Two things are drawn per live call:
	  - a column of light standing over the relay, pulsing on an alarm beat
	  - rings travelling outward across the floor, one leaving on every beat,
	    fading as they go — the broadcast made visible

	Separately, the local player's own hold drives `holdChanged`, which
	MonsterGameClient feeds to the HUD banner ("CALLING IT HERE").
--]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Connections = require(ReplicatedStorage.Source.Connections)
local Signal = require(ReplicatedStorage.Source.Signal)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local localPlayer = Players.LocalPlayer :: Player

local FOLDER_NAME = "MonsterRelayCallVisuals"
local FLOOR_Y = 0.08 -- rings sit just above the chamber floor slab (top at Y = 0)
local RING_MIN_TRANSPARENCY = 0.15
local BEACON_BASE_TRANSPARENCY = 0.45
local BEACON_PULSE_DEPTH = 0.3 -- how far the beacon fades on each alarm beat

type CallVisual = {
	model: Model,
	beacon: Part,
	light: PointLight,
	rings: { { Part } }, -- one list of segment parts per travelling ring
	startClock: number,
}

local RelayCallClient = {}

--- (progressFraction: number?, wasCompleted: boolean?) the local player's own
--- relay hold. progressFraction is nil the moment the hold ends, and
--- wasCompleted then says whether it finished or was abandoned. Wired to the
--- HUD banner by MonsterGameClient.
RelayCallClient.holdChanged = Signal.new() :: Signal.ClassType

RelayCallClient._connections = Connections.new()
RelayCallClient._folder = nil :: Folder?
RelayCallClient._visuals = {} :: { [Part]: CallVisual }
RelayCallClient._watched = {} :: { [Part]: RBXScriptConnection }
RelayCallClient._holdStartClock = nil :: number?

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function getFolder(): Folder
	local folder = RelayCallClient._folder
	if folder and folder.Parent then
		return folder
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = FOLDER_NAME
	newFolder.Parent = Workspace
	RelayCallClient._folder = newFolder
	return newFolder
end

local function createVisualPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Material = Enum.Material.Neon
	part.Color = toColor3(GameConfig.Relay.CallLightRGB)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

--- Builds the column and the ring segments for one live call. Nothing is
--- positioned here — the render step owns every frame of it.
local function buildVisual(button: Part): CallVisual
	local config = GameConfig.Relay
	local model = Instance.new("Model")
	model.Name = "RelayCall"
	model.Parent = getFolder()

	local beacon = createVisualPart("Beacon", model)
	beacon.Shape = Enum.PartType.Cylinder
	beacon.Size = Vector3.new(
		config.CallBeaconHeightStuds,
		config.CallBeaconRadiusStuds * 2,
		config.CallBeaconRadiusStuds * 2
	)
	-- A cylinder's axis runs along X, so stand it up before placing it.
	beacon.CFrame = CFrame.new(
		button.Position.X,
		FLOOR_Y + config.CallBeaconHeightStuds / 2,
		button.Position.Z
	) * CFrame.Angles(0, 0, math.rad(90))

	local light = Instance.new("PointLight")
	light.Color = toColor3(config.CallLightRGB)
	light.Range = config.CallRingMaxRadiusStuds
	light.Shadows = false
	light.Parent = beacon

	local rings: { { Part } } = {}
	for ringIndex = 1, config.CallRingCount do
		local segments: { Part } = {}
		for segmentIndex = 1, config.CallRingSegments do
			segments[segmentIndex] = createVisualPart(`Ring{ringIndex}Segment{segmentIndex}`, model)
		end
		rings[ringIndex] = segments
	end

	return {
		model = model,
		beacon = beacon,
		light = light,
		rings = rings,
		startClock = os.clock(),
	}
end

--- One frame of one call: the beacon breathes on the alarm beat and each ring
--- walks outward from the relay, thinning and fading as it goes.
local function updateVisual(button: Part, visual: CallVisual)
	local config = GameConfig.Relay
	local elapsed = os.clock() - visual.startClock
	local center = Vector3.new(button.Position.X, FLOOR_Y, button.Position.Z)

	local pulse = (math.sin(elapsed * config.CallPulseHz * math.pi * 2) + 1) / 2
	visual.beacon.Transparency = BEACON_BASE_TRANSPARENCY + BEACON_PULSE_DEPTH * pulse
	visual.light.Brightness = 2 + 2 * pulse

	local segmentCount = config.CallRingSegments
	local ringCount = #visual.rings
	for ringIndex, segments in visual.rings do
		-- Rings are evenly spaced around the cycle, so one leaves on every beat
		-- instead of all of them pulsing together.
		local progress = (elapsed / config.CallRingPeriodSeconds + (ringIndex - 1) / ringCount) % 1
		local radius = progress * config.CallRingMaxRadiusStuds
		local transparency = RING_MIN_TRANSPARENCY + (1 - RING_MIN_TRANSPARENCY) * progress
		-- Arc length of one segment, with a small gap so the ring reads as a
		-- ring rather than a solid disc.
		local arcLength = math.max(0.1, 2 * math.pi * radius / segmentCount * 0.72)

		for segmentIndex, segment in segments do
			local angle = (segmentIndex - 1) / segmentCount * math.pi * 2
			segment.Size = Vector3.new(arcLength, config.CallRingThicknessStuds, config.CallRingThicknessStuds)
			segment.CFrame = CFrame.new(
				center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			) * CFrame.Angles(0, -angle, 0)
			segment.Transparency = transparency
		end
	end
end

local function destroyVisual(button: Part)
	local visual = RelayCallClient._visuals[button]
	if not visual then
		return
	end
	RelayCallClient._visuals[button] = nil
	visual.model:Destroy()
end

local function refreshVisual(button: Part)
	local isCalling = button:GetAttribute(Attribute.RelayCalling) == true
	if not isCalling or not button.Parent then
		destroyVisual(button)
		return
	end
	if RelayCallClient._visuals[button] then
		return
	end
	RelayCallClient._visuals[button] = buildVisual(button)
end

--- Starts watching one relay button. Chambers are rebuilt every round, so
--- buttons arrive and vanish constantly; each one cleans itself up.
local function watchButton(button: Part)
	if RelayCallClient._watched[button] then
		return
	end
	RelayCallClient._watched[button] = button
		:GetAttributeChangedSignal(Attribute.RelayCalling)
		:Connect(function()
			refreshVisual(button)
		end)
	refreshVisual(button)
end

local function forgetButton(button: Part)
	local connection = RelayCallClient._watched[button]
	if connection then
		connection:Disconnect()
		RelayCallClient._watched[button] = nil
	end
	destroyVisual(button)
end

local function isRelayButton(instance: Instance): boolean
	return instance:IsA("Part") and instance.Name == ArenaObjectName.ChamberRelayButton
end

--- True while the local player is holding a relay, with how far through the
--- hold they are. Nil when they are not holding one.
function RelayCallClient.getHoldProgress(): number?
	local startClock = RelayCallClient._holdStartClock
	if not startClock then
		return nil
	end
	return math.clamp((os.clock() - startClock) / GameConfig.Relay.HoldSeconds, 0, 1)
end

function RelayCallClient.start()
	for _, descendant in Workspace:GetDescendants() do
		if isRelayButton(descendant) then
			watchButton(descendant :: Part)
		end
	end

	RelayCallClient._connections:add(Workspace.DescendantAdded:Connect(function(descendant: Instance)
		if isRelayButton(descendant) then
			watchButton(descendant :: Part)
		end
	end))
	RelayCallClient._connections:add(Workspace.DescendantRemoving:Connect(function(descendant: Instance)
		if isRelayButton(descendant) then
			forgetButton(descendant :: Part)
		end
	end))

	-- The local player's own hold, for the HUD banner. On the client these
	-- events only fire for prompts this player is holding, so no filtering by
	-- player is needed — only by "is this a relay".
	RelayCallClient._connections:add(
		ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt, player: Player)
			if player ~= localPlayer or not isRelayButton(prompt.Parent :: Instance) then
				return
			end
			RelayCallClient._holdStartClock = os.clock()
			RelayCallClient.holdChanged:Fire(0)
		end)
	)
	RelayCallClient._connections:add(
		ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt: ProximityPrompt, player: Player)
			if player ~= localPlayer or not isRelayButton(prompt.Parent :: Instance) then
				return
			end
			-- Roblox fires this on release AND after a completed hold, so the
			-- elapsed time is what separates "powered it" from "rang it for
			-- nothing".
			local progress = RelayCallClient.getHoldProgress()
			RelayCallClient._holdStartClock = nil
			RelayCallClient.holdChanged:Fire(nil, progress ~= nil and progress >= 1)
		end)
	)

	RelayCallClient._connections:add(RunService.RenderStepped:Connect(function()
		for button, visual in RelayCallClient._visuals do
			if button.Parent then
				updateVisual(button, visual)
			else
				destroyVisual(button)
			end
		end
		if RelayCallClient._holdStartClock then
			RelayCallClient.holdChanged:Fire(RelayCallClient.getHoldProgress())
		end
	end))
end

function RelayCallClient.stop()
	RelayCallClient._connections:disconnect()
	for button in RelayCallClient._watched do
		forgetButton(button)
	end
	RelayCallClient._holdStartClock = nil
	local folder = RelayCallClient._folder
	if folder then
		folder:Destroy()
		RelayCallClient._folder = nil
	end
end

return RelayCallClient
