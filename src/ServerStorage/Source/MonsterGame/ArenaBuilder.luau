--!strict

--[[
	Builds the compact greybox Test Lab arena at runtime:
	  - 64x64 walkable floor with enclosing walls
	  - Four player spawn pads (south side, outside attack lanes)
	  - Four monster perch positions at the inset midpoint of each wall
	  - A visible containment/assembly cage at the north perch
	  - Two small symmetric cover blocks
	  - Four Lab Jars along the west wall for Captured players
	  - An invisible Result camera position part

	The layout is intentionally flat and open so Laser, Rocket, and Bomb
	telegraphs stay readable from anywhere. Everything is anchored greybox.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)

local FLOOR_COLOR = Color3.fromRGB(222, 228, 238)
local FLOOR_ACCENT_COLOR = Color3.fromRGB(126, 214, 180)
local WALL_COLOR = Color3.fromRGB(64, 82, 110)
local TRIM_COLOR = Color3.fromRGB(126, 240, 180)
local COVER_COLOR = Color3.fromRGB(255, 205, 96)
local SPAWN_PAD_COLOR = Color3.fromRGB(110, 200, 130)
local JAR_GLASS_COLOR = Color3.fromRGB(150, 220, 235)
local JAR_BASE_COLOR = Color3.fromRGB(90, 100, 120)
local CAGE_COLOR = Color3.fromRGB(150, 130, 255)

local ArenaBuilder = {}
ArenaBuilder._folder = nil :: Folder?
ArenaBuilder._perchCFrames = {} :: { CFrame }
ArenaBuilder._jarCFrames = {} :: { CFrame }
ArenaBuilder._spawnCFrames = {} :: { CFrame }
ArenaBuilder._resultCameraCFrame = CFrame.new()
ArenaBuilder._nextSpawnIndex = 1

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
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Transparency = props.transparency or 0
	part.CanCollide = if props.canCollide == nil then true else props.canCollide
	part.CanTouch = false
	part.Anchored = true
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = parent
	return part
end

function ArenaBuilder.build()
	assert(not ArenaBuilder._folder, "ArenaBuilder.build() has already been called")

	local size = GameConfig.Arena.SizeStuds
	local half = size / 2
	local wallHeight = GameConfig.Arena.WallHeightStuds
	local floorThickness = GameConfig.Arena.FloorThicknessStuds
	local perchInset = GameConfig.Arena.PerchInsetStuds

	local folder = Instance.new("Folder")
	folder.Name = ArenaObjectName.LabFolder
	ArenaBuilder._folder = folder

	-- Floor with a subtle accent ring so distances read at a glance
	createPart({
		name = "Floor",
		size = Vector3.new(size, floorThickness, size),
		cframe = CFrame.new(0, -floorThickness / 2, 0),
		color = FLOOR_COLOR,
	}, folder)
	createPart({
		name = "FloorAccent",
		size = Vector3.new(size * 0.55, 0.05, size * 0.55),
		cframe = CFrame.new(0, 0.03, 0),
		color = FLOOR_ACCENT_COLOR,
		transparency = 0.7,
		canCollide = false,
	}, folder)

	-- Walls + neon trim strip so the boundary is unmissable
	local wallDefs: { { cframe: CFrame, size: Vector3 } } = {
		{ cframe = CFrame.new(0, wallHeight / 2, -half - 1), size = Vector3.new(size + 4, wallHeight, 2) },
		{ cframe = CFrame.new(0, wallHeight / 2, half + 1), size = Vector3.new(size + 4, wallHeight, 2) },
		{ cframe = CFrame.new(-half - 1, wallHeight / 2, 0), size = Vector3.new(2, wallHeight, size + 4) },
		{ cframe = CFrame.new(half + 1, wallHeight / 2, 0), size = Vector3.new(2, wallHeight, size + 4) },
	}
	for index, wallDef in wallDefs do
		createPart({
			name = string.format("Wall%d", index),
			size = wallDef.size,
			cframe = wallDef.cframe,
			color = WALL_COLOR,
			material = Enum.Material.Concrete,
		}, folder)
		createPart({
			name = string.format("WallTrim%d", index),
			size = Vector3.new(
				if wallDef.size.X > wallDef.size.Z then wallDef.size.X else 0.4,
				0.6,
				if wallDef.size.Z > wallDef.size.X then wallDef.size.Z else 0.4
			),
			cframe = wallDef.cframe * CFrame.new(0, -wallHeight / 2 + 1.6, 0),
			color = TRIM_COLOR,
			material = Enum.Material.Neon,
			canCollide = false,
		}, folder)
	end

	-- Monster perches: inset midpoint of each wall, all facing arena center.
	-- Order: North (containment), East, South, West.
	local perchDistance = half - perchInset
	local perchPositions = {
		Vector3.new(0, 0, -perchDistance),
		Vector3.new(perchDistance, 0, 0),
		Vector3.new(0, 0, perchDistance),
		Vector3.new(-perchDistance, 0, 0),
	}
	ArenaBuilder._perchCFrames = {}
	for _, position in perchPositions do
		table.insert(ArenaBuilder._perchCFrames, CFrame.lookAt(position, Vector3.new(0, 0, 0)))
	end

	-- Containment/assembly cage around the north perch (visual only)
	local containmentCenter = perchPositions[1]
	local cagePostCount = 6
	local cageRadius = 8.5
	for index = 1, cagePostCount do
		local angle = (index / cagePostCount) * math.pi * 2
		local postPosition = containmentCenter + Vector3.new(math.cos(angle) * cageRadius, 6, math.sin(angle) * cageRadius)
		createPart({
			name = string.format("CagePost%d", index),
			size = Vector3.new(0.8, 12, 0.8),
			cframe = CFrame.new(postPosition),
			color = CAGE_COLOR,
			material = Enum.Material.Neon,
			transparency = 0.25,
			canCollide = false,
		}, folder)
	end
	createPart({
		name = "CagePad",
		size = Vector3.new(cageRadius * 2 + 2, 0.4, cageRadius * 2 + 2),
		cframe = CFrame.new(containmentCenter + Vector3.new(0, 0.2, 0)),
		color = CAGE_COLOR,
		transparency = 0.5,
		canCollide = false,
	}, folder)

	-- Player spawn pads: south side, offset outside the north-south dash lane
	local spawnPositions = {
		Vector3.new(-14, 0, 18),
		Vector3.new(-8, 0, 22),
		Vector3.new(8, 0, 22),
		Vector3.new(14, 0, 18),
	}
	ArenaBuilder._spawnCFrames = {}
	for index, position in spawnPositions do
		createPart({
			name = string.format("SpawnPad%d", index),
			size = Vector3.new(4.5, 0.3, 4.5),
			cframe = CFrame.new(position + Vector3.new(0, 0.15, 0)),
			color = SPAWN_PAD_COLOR,
			material = Enum.Material.Neon,
			transparency = 0.4,
			canCollide = false,
		}, folder)
		table.insert(ArenaBuilder._spawnCFrames, CFrame.lookAt(position + Vector3.new(0, 3.5, 0), containmentCenter))
	end

	-- Two small symmetric cover blocks (positioning aid; low enough to see over)
	for index, xOffset in { -13, 13 } do
		createPart({
			name = string.format("Cover%d", index),
			size = Vector3.new(7, 4, 3),
			cframe = CFrame.new(xOffset, 2, 0),
			color = COVER_COLOR,
			material = Enum.Material.SmoothPlastic,
		}, folder)
	end

	-- Lab Jars for Captured players, along the west wall
	local jarXPosition = -half + 4
	local jarZPositions = { -13.5, -4.5, 4.5, 13.5 }
	ArenaBuilder._jarCFrames = {}
	for index, zPosition in jarZPositions do
		local basePosition = Vector3.new(jarXPosition, 0, zPosition)
		createPart({
			name = string.format("JarBase%d", index),
			size = Vector3.new(6, 1, 6),
			cframe = CFrame.new(basePosition + Vector3.new(0, 0.5, 0)),
			color = JAR_BASE_COLOR,
		}, folder)
		createPart({
			name = string.format("JarGlass%d", index),
			size = Vector3.new(9, 6, 6),
			cframe = CFrame.new(basePosition + Vector3.new(0, 5.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			color = JAR_GLASS_COLOR,
			material = Enum.Material.Glass,
			transparency = 0.55,
			canCollide = false,
			shape = Enum.PartType.Cylinder,
		}, folder)
		table.insert(ArenaBuilder._jarCFrames, CFrame.lookAt(basePosition + Vector3.new(0, 4.5, 0), Vector3.new(0, 4.5, zPosition)))
	end

	-- Result camera position: elevated south, framing the containment area
	local cameraPosition = Vector3.new(0, 13, 10)
	local cameraTarget = containmentCenter + Vector3.new(0, 6, 0)
	ArenaBuilder._resultCameraCFrame = CFrame.lookAt(cameraPosition, cameraTarget)
	createPart({
		name = ArenaObjectName.ResultCamera,
		size = Vector3.new(1, 1, 1),
		cframe = ArenaBuilder._resultCameraCFrame,
		transparency = 1,
		canCollide = false,
	}, folder)

	folder.Parent = Workspace
end

function ArenaBuilder.isBuilt(): boolean
	return ArenaBuilder._folder ~= nil
end

function ArenaBuilder.getFolder(): Folder
	local folder = ArenaBuilder._folder
	assert(folder, "ArenaBuilder.build() has not been called")
	return folder
end

function ArenaBuilder.getPerchCFrames(): { CFrame }
	return ArenaBuilder._perchCFrames
end

function ArenaBuilder.getContainmentCFrame(): CFrame
	return ArenaBuilder._perchCFrames[1]
end

function ArenaBuilder.getJarCFrames(): { CFrame }
	return ArenaBuilder._jarCFrames
end

function ArenaBuilder.getResultCameraCFrame(): CFrame
	return ArenaBuilder._resultCameraCFrame
end

-- Round-robin spawn cframe so grouped players spread across the pads
function ArenaBuilder.getNextSpawnCFrame(): CFrame
	local spawnCFrames = ArenaBuilder._spawnCFrames
	assert(#spawnCFrames > 0, "ArenaBuilder.build() has not been called")

	local cframe = spawnCFrames[ArenaBuilder._nextSpawnIndex]
	ArenaBuilder._nextSpawnIndex = (ArenaBuilder._nextSpawnIndex % #spawnCFrames) + 1
	return cframe
end

-- Clamps a world position onto the walkable floor, keeping a margin from walls
function ArenaBuilder.clampToArena(position: Vector3, marginStuds: number): Vector3
	local limit = GameConfig.Arena.SizeStuds / 2 - marginStuds
	return Vector3.new(math.clamp(position.X, -limit, limit), 0, math.clamp(position.Z, -limit, limit))
end

return ArenaBuilder
