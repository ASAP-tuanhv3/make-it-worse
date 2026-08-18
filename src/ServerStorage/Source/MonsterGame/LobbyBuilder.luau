--!strict

--[[
	Builds the underground chemical-factory lobby at runtime:
	  - Enclosed dark room (floor, walls, ceiling) south of the Test Lab
	  - Four player spawn pads with a faint toxic glow
	  - A control console with the big red START button (ProximityPrompt)
	  - A billboard above the console for the ready count / countdown
	  - Chemical vats with glowing liquid, overhead pipes, wall lamps,
	    and a hazard-striped blast door as the (visual) exit to the lab

	The ceiling blocks the sun so the room reads as underground; all light
	comes from local PointLights. Only geometry lives here — ready-up state
	and the start rule are owned by LobbyServer / LobbyRules.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)

local FLOOR_COLOR = Color3.fromRGB(44, 47, 52)
local WALL_COLOR = Color3.fromRGB(38, 40, 45)
local CEILING_COLOR = Color3.fromRGB(30, 32, 36)
local PIPE_COLOR = Color3.fromRGB(58, 62, 68)
local VAT_METAL_COLOR = Color3.fromRGB(70, 74, 80)
local TOXIC_GLOW_COLOR = Color3.fromRGB(120, 255, 60)
local HAZARD_YELLOW = Color3.fromRGB(245, 205, 60)
local HAZARD_BLACK = Color3.fromRGB(25, 25, 25)
local BUTTON_RED = Color3.fromRGB(255, 60, 50)
local CONSOLE_COLOR = Color3.fromRGB(52, 55, 62)
local LAMP_COLOR = Color3.fromRGB(255, 190, 120)
local BILLBOARD_TEXT_COLOR = Color3.fromRGB(150, 255, 90)

local LAMP_FLICKER_SECONDS = 0.12
local LAMP_FLICKER_CHANCE = 0.22

local rng = Random.new()

local LobbyBuilder = {}
LobbyBuilder._folder = nil :: Folder?
LobbyBuilder._spawnCFrames = {} :: { CFrame }
LobbyBuilder._nextSpawnIndex = 1
LobbyBuilder._startPrompt = nil :: ProximityPrompt?
LobbyBuilder._billboardLabel = nil :: TextLabel?

type PartProps = {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	shape: Enum.PartType?,
}

local function createPart(props: PartProps, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color or FLOOR_COLOR
	part.Material = props.material or Enum.Material.DiamondPlate
	part.Transparency = props.transparency or 0
	part.CanCollide = if props.canCollide == nil then true else props.canCollide
	part.CanTouch = false
	part.Anchored = true
	part.CastShadow = true
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = parent
	return part
end

local function addPointLight(parent: BasePart, color: Color3, brightness: number, rangeStuds: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = rangeStuds
	light.Shadows = true
	light.Parent = parent
	return light
end

-- A slow, uneasy flicker on the given lights — pure ambience, no game state
local function startLampFlicker(lights: { PointLight })
	task.spawn(function()
		while true do
			task.wait(LAMP_FLICKER_SECONDS)
			for _, light in lights do
				if rng:NextNumber() < LAMP_FLICKER_CHANCE then
					light.Brightness = rng:NextNumber(0.35, 1.1)
				end
			end
		end
	end)
end

local function buildVat(center: Vector3, index: number, folder: Folder)
	local vatRadius = 3.2
	local vatHeight = 7

	createPart({
		name = string.format("VatShell%d", index),
		size = Vector3.new(vatHeight, vatRadius * 2, vatRadius * 2),
		cframe = CFrame.new(center + Vector3.new(0, vatHeight / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = VAT_METAL_COLOR,
		material = Enum.Material.CorrodedMetal,
		shape = Enum.PartType.Cylinder,
	}, folder)

	local liquid = createPart({
		name = string.format("VatLiquid%d", index),
		size = Vector3.new(0.5, vatRadius * 1.7, vatRadius * 1.7),
		cframe = CFrame.new(center + Vector3.new(0, vatHeight + 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = TOXIC_GLOW_COLOR,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
	}, folder)
	addPointLight(liquid, TOXIC_GLOW_COLOR, 1.6, 14)
end

local function buildConsole(center: CFrame, folder: Folder): (ProximityPrompt, TextLabel)
	createPart({
		name = "ConsoleBody",
		size = Vector3.new(7, 3.6, 2.4),
		cframe = center * CFrame.new(0, 1.8, 0),
		color = CONSOLE_COLOR,
		material = Enum.Material.Metal,
	}, folder)

	local button = createPart({
		name = "StartButton",
		size = Vector3.new(1.2, 2.2, 2.2),
		cframe = center * CFrame.new(0, 3.8, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = BUTTON_RED,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
	}, folder)
	addPointLight(button, BUTTON_RED, 1.2, 8)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = GameString.LobbyPromptAction
	prompt.ObjectText = GameString.LobbyPromptObject
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = button

	local billboardAnchor = createPart({
		name = "BillboardAnchor",
		size = Vector3.new(1, 1, 1),
		cframe = center * CFrame.new(0, 8.5, 0),
		transparency = 1,
		canCollide = false,
	}, folder)

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ReadyBillboard"
	billboard.Size = UDim2.fromScale(16, 4)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 80
	billboard.Parent = billboardAnchor

	local label = Instance.new("TextLabel")
	label.Name = "ReadyLabel"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextScaled = true
	label.TextColor3 = BILLBOARD_TEXT_COLOR
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = billboard

	return prompt, label
end

function LobbyBuilder.build()
	assert(not LobbyBuilder._folder, "LobbyBuilder.build() has already been called")

	local size = GameConfig.Lobby.SizeStuds
	local half = size / 2
	local wallHeight = GameConfig.Lobby.WallHeightStuds
	local center = Vector3.new(0, 0, GameConfig.Lobby.CenterZOffsetStuds)

	local folder = Instance.new("Folder")
	folder.Name = "UndergroundLobby"
	LobbyBuilder._folder = folder

	-- Fully enclosed shell: the floor covers the whole footprint so nobody
	-- can fall past PlayerStateServer's fall threshold from inside the lobby,
	-- and the ceiling blocks the sun so the room reads as underground.
	createPart({
		name = "Floor",
		size = Vector3.new(size, 2, size),
		cframe = CFrame.new(center + Vector3.new(0, -1, 0)),
		color = FLOOR_COLOR,
		material = Enum.Material.DiamondPlate,
	}, folder)
	createPart({
		name = "Ceiling",
		size = Vector3.new(size + 4, 2, size + 4),
		cframe = CFrame.new(center + Vector3.new(0, wallHeight + 1, 0)),
		color = CEILING_COLOR,
		material = Enum.Material.Concrete,
	}, folder)

	local wallDefs: { { cframe: CFrame, size: Vector3 } } = {
		{ cframe = CFrame.new(center + Vector3.new(0, wallHeight / 2, -half - 1)), size = Vector3.new(size + 4, wallHeight, 2) },
		{ cframe = CFrame.new(center + Vector3.new(0, wallHeight / 2, half + 1)), size = Vector3.new(size + 4, wallHeight, 2) },
		{ cframe = CFrame.new(center + Vector3.new(-half - 1, wallHeight / 2, 0)), size = Vector3.new(2, wallHeight, size + 4) },
		{ cframe = CFrame.new(center + Vector3.new(half + 1, wallHeight / 2, 0)), size = Vector3.new(2, wallHeight, size + 4) },
	}
	for index, wallDef in wallDefs do
		createPart({
			name = string.format("Wall%d", index),
			size = wallDef.size,
			cframe = wallDef.cframe,
			color = WALL_COLOR,
			material = Enum.Material.CorrodedMetal,
		}, folder)
	end

	-- Blast door on the north wall (toward the lab) — visual exit only.
	-- Hazard stripes frame it so the "way in" to the experiment is unmissable.
	local doorCenter = center + Vector3.new(0, 0, -half - 0.9)
	createPart({
		name = "BlastDoor",
		size = Vector3.new(10, 11, 1),
		cframe = CFrame.new(doorCenter + Vector3.new(0, 5.5, 0)),
		color = HAZARD_BLACK,
		material = Enum.Material.Metal,
	}, folder)
	for stripeIndex, xOffset in { -6.5, 6.5 } do
		createPart({
			name = string.format("DoorHazardStripe%d", stripeIndex),
			size = Vector3.new(2.2, 11, 0.6),
			cframe = CFrame.new(doorCenter + Vector3.new(xOffset, 5.5, 0)),
			color = HAZARD_YELLOW,
			material = Enum.Material.Metal,
		}, folder)
	end

	-- Overhead pipes running the width of the room, under the ceiling
	for pipeIndex, zOffset in { -14, -2, 10 } do
		createPart({
			name = string.format("Pipe%d", pipeIndex),
			size = Vector3.new(size + 2, 1.6, 1.6),
			cframe = CFrame.new(center + Vector3.new(0, wallHeight - 1.5, zOffset)),
			color = PIPE_COLOR,
			material = Enum.Material.CorrodedMetal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
		}, folder)
	end

	-- Chemical vats along the east and west walls
	buildVat(center + Vector3.new(-half + 6, 0, -8), 1, folder)
	buildVat(center + Vector3.new(-half + 6, 0, 4), 2, folder)
	buildVat(center + Vector3.new(half - 6, 0, -2), 3, folder)

	-- Flickering industrial wall lamps — the room's main (uneasy) light source
	local lampLights: { PointLight } = {}
	local lampDefs = {
		center + Vector3.new(-half + 2.5, wallHeight - 4, half * 0.5),
		center + Vector3.new(half - 2.5, wallHeight - 4, half * 0.5),
		center + Vector3.new(0, wallHeight - 4, -half + 2.5),
	}
	for lampIndex, lampPosition in lampDefs do
		local lamp = createPart({
			name = string.format("WallLamp%d", lampIndex),
			size = Vector3.new(1.4, 1.4, 1.4),
			cframe = CFrame.new(lampPosition),
			color = LAMP_COLOR,
			material = Enum.Material.Neon,
			canCollide = false,
		}, folder)
		table.insert(lampLights, addPointLight(lamp, LAMP_COLOR, 0.9, 22))
	end
	startLampFlicker(lampLights)

	-- Player spawn pads: south half of the room, facing the console/door
	local spawnPositions = {
		center + Vector3.new(-12, 0, 14),
		center + Vector3.new(-4, 0, 17),
		center + Vector3.new(4, 0, 17),
		center + Vector3.new(12, 0, 14),
	}
	LobbyBuilder._spawnCFrames = {}
	for index, position in spawnPositions do
		createPart({
			name = string.format("SpawnPad%d", index),
			size = Vector3.new(4.5, 0.3, 4.5),
			cframe = CFrame.new(position + Vector3.new(0, 0.15, 0)),
			color = TOXIC_GLOW_COLOR,
			material = Enum.Material.Neon,
			transparency = 0.75,
			canCollide = false,
		}, folder)
		table.insert(LobbyBuilder._spawnCFrames, CFrame.lookAt(position + Vector3.new(0, 3.5, 0), doorCenter))
	end

	-- Control console with the START button, centered in front of the blast door
	local consoleCFrame = CFrame.lookAt(center + Vector3.new(0, 0, -half + 8), center + Vector3.new(0, 0, half))
	local prompt, label = buildConsole(consoleCFrame, folder)
	LobbyBuilder._startPrompt = prompt
	LobbyBuilder._billboardLabel = label

	folder.Parent = Workspace
end

function LobbyBuilder.isBuilt(): boolean
	return LobbyBuilder._folder ~= nil
end

function LobbyBuilder.getStartPrompt(): ProximityPrompt
	local prompt = LobbyBuilder._startPrompt
	assert(prompt, "LobbyBuilder.build() has not been called")
	return prompt
end

--- Sets the text shown on the billboard above the start console.
function LobbyBuilder.setBillboardText(text: string)
	local label = LobbyBuilder._billboardLabel
	assert(label, "LobbyBuilder.build() has not been called")
	label.Text = text
end

-- Round-robin spawn cframe so grouped players spread across the pads
function LobbyBuilder.getNextSpawnCFrame(): CFrame
	local spawnCFrames = LobbyBuilder._spawnCFrames
	assert(#spawnCFrames > 0, "LobbyBuilder.build() has not been called")

	local cframe = spawnCFrames[LobbyBuilder._nextSpawnIndex]
	LobbyBuilder._nextSpawnIndex = (LobbyBuilder._nextSpawnIndex % #spawnCFrames) + 1
	return cframe
end

return LobbyBuilder
