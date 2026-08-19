--!strict

--[[
	Turns a ChamberPlan into anchored greybox parts (ADR-003):
	  - one floor slab, greedy-merged wall boxes over every solid cell
	  - per-room ceilings (halls taller, with clerestory bands), merged
	    corridor ceilings, a lamp per room/corridor slab
	  - a sliding door with a ProximityPrompt on every doorway (slow slide,
	    with a chance to jam partway on the first open)
	  - wall-mounted relay buttons (red -> green), each grabbed with a short
	    prompt hold and then powered by the stabilise minigame, broadcasting a
	    "calling it here" tell for the whole session
	  - one oversized exit door with a status light, its alcove carved into
	    the wall, and a touch trigger just past it
	  - spawn pads in the entrance room

	Pure construction + open/unlock tweens. All game rules (who may press
	what, when the exit unlocks) live in ChamberServer.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local ChamberPlanner = require(ReplicatedStorage.Source.MonsterGame.ChamberPlanner)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local SoundManager = require(ReplicatedStorage.Source.SoundManager)
local SoundName = require(ReplicatedStorage.Source.SharedConstants.SoundName)

-- Lobby-matched horror palette (see LobbyBuilder): near-black albedo so the
-- tonemapper cannot wash rooms back to gray; lamps and neon carry the scene.
local FLOOR_COLOR = Color3.fromRGB(44, 47, 52)
local WALL_COLOR = Color3.fromRGB(38, 40, 45)
local CEILING_COLOR = Color3.fromRGB(30, 32, 36)
local HALL_CEILING_COLOR = Color3.fromRGB(34, 38, 46)
local DOOR_COLOR = Color3.fromRGB(140, 118, 76)
local DOOR_FRAME_COLOR = Color3.fromRGB(38, 42, 52)
local RELAY_BASE_COLOR = Color3.fromRGB(34, 38, 46)
local RELAY_OFF_COLOR = Color3.fromRGB(214, 64, 64)
local RELAY_ON_COLOR = Color3.fromRGB(84, 224, 128)
local RELAY_OFF_BRIGHTNESS = 1.2
local RELAY_ON_BRIGHTNESS = 2
local RELAY_CALL_BRIGHTNESS = 4.5 -- the relay lights up hot while it is calling
local EXIT_DOOR_COLOR = Color3.fromRGB(120, 36, 36)
local EXIT_LOCKED_LIGHT_COLOR = Color3.fromRGB(255, 70, 70)
local EXIT_UNLOCKED_LIGHT_COLOR = Color3.fromRGB(90, 255, 140)
local SPAWN_PAD_COLOR = Color3.fromRGB(110, 200, 130)
local LAMP_COLOR = Color3.fromRGB(235, 170, 105) -- lobby-warm amber, dimmed
local LAMP_HOOD_COLOR = Color3.fromRGB(26, 27, 31) -- shade that keeps light off the ceiling

local DOOR_THICKNESS = 1
local DOOR_SLIDE_INSET = 0.6 -- studs of door left showing at the top when open
local DOOR_RANDOM = Random.new() -- jam rolls; unseeded so runs never repeat
local DOOR_PROMPT_DISTANCE = 10
local RELAY_CALL_DRONE_FADE_SECONDS = 0.35 -- downward slide when a hold is abandoned
local RELAY_PROMPT_DISTANCE = 8
local LOCKER_BODY_COLOR = Color3.fromRGB(58, 66, 62)
local LOCKER_DOOR_COLOR = Color3.fromRGB(72, 82, 77)
local LOCKER_SLIT_COLOR = Color3.fromRGB(12, 14, 14)

export type DoorHandle = {
	part: Part,
	prompt: ProximityPrompt,
	closedCFrame: CFrame,
	--- Fraction of the upward slide already travelled (0 closed, 1 fully open).
	openProgress: number,
	isOpen: boolean,
	isSliding: boolean,
	hasJammed: boolean,
}

export type RelayHandle = {
	index: number,
	button: Part,
	prompt: ProximityPrompt,
	light: PointLight,
	highlight: Highlight,
	isPressed: boolean,
	--- True once a hold on this relay has actually called the monster. A hold
	--- that was let go early still burns it, so the same bell cannot be rung
	--- twice (GameConfig.Relay.SummonOncePerRelay). ChamberServer sets it.
	hasSummoned: boolean,
	--- Everybody currently holding the prompt. The call tell runs while this is
	--- non-empty, so two players on one relay do not stack two of everything.
	holdingPlayers: { [Player]: true },
	--- The drone under the live call, nil when nobody is holding.
	callDrone: Sound?,
}

export type LockerHandle = {
	index: number,
	model: Model,
	door: Part,
	prompt: ProximityPrompt,
	--- World position of the locker itself (what the monster walks to).
	position: Vector3,
	--- Where an occupant's camera sits, looking out through the slit.
	cameraCFrame: CFrame,
	--- Where an occupant's character is anchored, facing the door.
	insideCFrame: CFrame,
	--- Where an occupant is put down when they leave or are ripped out: the
	--- walkable cell in front of the door, facing away from the wall.
	exitCFrame: CFrame,
	--- The door's shut pose, so the rattle can shake around it and settle back.
	closedCFrame: CFrame,
}

export type ChamberHandles = {
	folder: Folder,
	doors: { DoorHandle },
	relays: { RelayHandle },
	lockers: { LockerHandle },
	exitDoor: Part,
	exitFrame: Part,
	exitModel: Model,
	exitLightPart: Part,
	exitLight: PointLight,
	exitTrigger: Part,
	spawnCFrames: { CFrame },
}

local ChamberBuilder = {}
ChamberBuilder._handles = nil :: ChamberHandles?
ChamberBuilder._nextSpawnIndex = 1

type PartProps = {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
}

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function createPart(props: PartProps, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color or WALL_COLOR
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Transparency = props.transparency or 0
	part.CanCollide = if props.canCollide == nil then true else props.canCollide
	part.CanTouch = false
	part.Anchored = true
	part.Parent = parent
	return part
end

-- World-space center of a grid cell (cell rows grow toward +Z / south).
local function cellCenter(plan: ChamberPlanner.ChamberPlan, x: number, y: number): Vector3
	local half = plan.gridCells * plan.cellStuds / 2
	return Vector3.new(
		(x - 0.5) * plan.cellStuds - half,
		0,
		GameConfig.Chamber.CenterZOffsetStuds + (y - 0.5) * plan.cellStuds - half
	)
end

local function rectCenterAndSize(plan: ChamberPlanner.ChamberPlan, rect: ChamberPlanner.CellRect): (Vector3, Vector3)
	local minCorner = cellCenter(plan, rect.x, rect.y) - Vector3.new(plan.cellStuds / 2, 0, plan.cellStuds / 2)
	local size = Vector3.new(rect.w * plan.cellStuds, 0, rect.h * plan.cellStuds)
	return minCorner + size / 2, size
end

-- Lamp positions for one ceiling slab: fixtures evenly spread along the slab's
-- long axis, one per LampSpacingStuds, so long corridors read as a chain of
-- pools instead of a single lit patch. A short slab yields its center.
local function lampPointsForRect(plan: ChamberPlanner.ChamberPlan, rect: ChamberPlanner.CellRect): { Vector3 }
	local center, size = rectCenterAndSize(plan, rect)
	local alongX = size.X >= size.Z
	local length = if alongX then size.X else size.Z
	local count = math.max(1, math.floor(length / GameConfig.Lighting.LampSpacingStuds + 0.5))
	local points: { Vector3 } = {}
	for index = 1, count do
		-- Spread the fixtures over the slab's inner span so none sits on a wall.
		local offset = length * ((index - 0.5) / count - 0.5)
		table.insert(points, center + (if alongX then Vector3.new(offset, 0, 0) else Vector3.new(0, 0, offset)))
	end
	return points
end

-- Greedy rectangle merge over a boolean cell mask, emitting one rect per box.
local function mergeRects(mask: { { boolean } }, gridCells: number): { ChamberPlanner.CellRect }
	local visited: { { boolean } } = {}
	for y = 1, gridCells do
		visited[y] = table.create(gridCells, false)
	end
	local rects: { ChamberPlanner.CellRect } = {}
	for y = 1, gridCells do
		for x = 1, gridCells do
			if mask[y][x] and not visited[y][x] then
				local w = 0
				while x + w <= gridCells and mask[y][x + w] and not visited[y][x + w] do
					w += 1
				end
				local h = 1
				while y + h <= gridCells do
					local rowClear = true
					for dx = 0, w - 1 do
						if not mask[y + h][x + dx] or visited[y + h][x + dx] then
							rowClear = false
							break
						end
					end
					if not rowClear then
						break
					end
					h += 1
				end
				for dy = 0, h - 1 do
					for dx = 0, w - 1 do
						visited[y + dy][x + dx] = true
					end
				end
				table.insert(rects, { x = x, y = y, w = w, h = h })
			end
		end
	end
	return rects
end

-- A shaded ceiling fixture: a dark metal hood over a small warm bulb, lighting
-- a focused cone straight down like a street light. Deliberately does NOT fill
-- the room — the space between lamps stays dark (GameConfig.Lighting).
local function addLamp(parent: Instance, position: Vector3, heightAboveFloorStuds: number): SpotLight
	local config = GameConfig.Lighting
	createPart({
		name = "ChamberLampHood",
		size = Vector3.new(3, 0.5, 3),
		cframe = CFrame.new(position + Vector3.new(0, 0.45, 0)),
		color = LAMP_HOOD_COLOR,
		material = Enum.Material.CorrodedMetal,
		canCollide = false,
	}, parent)
	local bulb = createPart({
		name = "ChamberLamp",
		size = Vector3.new(1.4, 0.3, 1.4),
		cframe = CFrame.new(position),
		color = LAMP_COLOR,
		material = Enum.Material.Neon,
		canCollide = false,
	}, parent)
	local light = Instance.new("SpotLight")
	light.Color = LAMP_COLOR
	light.Brightness = config.LampBrightness
	-- Range is measured from the fixture, so tall halls need a longer cone to
	-- put the same pool of light on their floor.
	light.Range = heightAboveFloorStuds + config.LampFloorReachStuds
	light.Angle = config.LampAngleDegrees
	light.Face = Enum.NormalId.Bottom
	light.Shadows = false
	light.Parent = bulb
	return light
end

-- Unsteady industrial light: every beat a few lamps drift or gutter, so the
-- chamber never feels statically lit. Ends itself when the folder is gone.
local function startLampFlicker(folder: Folder, lampLights: { SpotLight })
	task.spawn(function()
		local flickerRng = Random.new()
		while folder.Parent do
			for _, light in lampLights do
				if flickerRng:NextNumber() < 0.2 then
					light.Brightness = GameConfig.Lighting.LampBrightness * flickerRng:NextNumber(0.35, 1)
				end
			end
			task.wait(0.18)
		end
	end)
end

-- The alcove carved behind the exit door: the two cells past the exit cell,
-- clamped to the grid (a relaxed exit spot may have fewer usable cells).
local function getAlcoveCells(plan: ChamberPlanner.ChamberPlan): { ChamberPlanner.Cell }
	local cells: { ChamberPlanner.Cell } = {}
	for step = 1, 2 do
		local x = plan.exit.cell.x + plan.exit.dir.x * step
		local y = plan.exit.cell.y + plan.exit.dir.y * step
		if x >= 1 and x <= plan.gridCells and y >= 1 and y <= plan.gridCells and not plan.walkable[y][x] then
			table.insert(cells, { x = x, y = y })
		end
	end
	return cells
end

local function buildDoor(
	plan: ChamberPlanner.ChamberPlan,
	doorway: ChamberPlanner.Doorway,
	parent: Instance
): DoorHandle
	local wallHeight = GameConfig.Chamber.WallHeightStuds
	local first = doorway.crossings[1]
	local last = doorway.crossings[#doorway.crossings]

	-- The door plane sits on the boundary between inside and outside cells.
	local firstMid = (cellCenter(plan, first.inside.x, first.inside.y)
		+ cellCenter(plan, first.outside.x, first.outside.y)) / 2
	local lastMid = (cellCenter(plan, last.inside.x, last.inside.y)
		+ cellCenter(plan, last.outside.x, last.outside.y)) / 2
	local center = (firstMid + lastMid) / 2 + Vector3.new(0, wallHeight / 2, 0)

	local spanStuds = #doorway.crossings * plan.cellStuds
	local size: Vector3
	if doorway.dir.x ~= 0 then
		size = Vector3.new(DOOR_THICKNESS, wallHeight - 0.1, spanStuds)
	else
		size = Vector3.new(spanStuds, wallHeight - 0.1, DOOR_THICKNESS)
	end

	local door = createPart({
		name = "ChamberDoor",
		size = size,
		cframe = CFrame.new(center),
		color = DOOR_COLOR,
		material = Enum.Material.Metal,
	}, parent)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = GameString.ChamberDoorPromptAction
	prompt.ObjectText = GameString.ChamberDoorPromptObject
	prompt.MaxActivationDistance = DOOR_PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt.Parent = door

	return {
		part = door,
		prompt = prompt,
		closedCFrame = door.CFrame,
		openProgress = 0,
		isOpen = false,
		isSliding = false,
		hasJammed = false,
	}
end

local function buildRelay(
	plan: ChamberPlanner.ChamberPlan,
	relay: ChamberPlanner.Relay,
	index: number,
	parent: Instance
): RelayHandle
	local wallDir = Vector3.new(relay.dir.x, 0, relay.dir.y)
	local cellPosition = cellCenter(plan, relay.cell.x, relay.cell.y)
	-- Mount flush against the wall face of the relay's cell.
	local mountCenter = cellPosition + wallDir * (plan.cellStuds / 2 - 0.6) + Vector3.new(0, 4.5, 0)

	-- Base + button live in one Model so a single Highlight glows the whole unit.
	local relayModel = Instance.new("Model")
	relayModel.Name = "ChamberRelay"
	relayModel.Parent = parent

	createPart({
		name = "ChamberRelayBase",
		size = Vector3.new(3, 5, 3) - wallDir:Abs() * Vector3.new(2, 0, 2) * 0.5,
		cframe = CFrame.new(mountCenter),
		color = RELAY_BASE_COLOR,
		material = Enum.Material.DiamondPlate,
	}, relayModel)

	local button = createPart({
		name = ArenaObjectName.ChamberRelayButton,
		size = Vector3.new(1.6, 1.6, 1.6),
		cframe = CFrame.new(mountCenter - wallDir * 1.2),
		color = RELAY_OFF_COLOR,
		material = Enum.Material.Neon,
	}, relayModel)

	local light = Instance.new("PointLight")
	light.Color = RELAY_OFF_COLOR
	light.Brightness = 1.2
	light.Range = 14
	light.Shadows = false
	light.Parent = button

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = GameString.ChamberRelayPromptAction
	prompt.ObjectText = GameString.ChamberRelayPromptObject
	prompt.MaxActivationDistance = RELAY_PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	-- Short on purpose: the prompt only GRABS the relay. What follows is the
	-- stabilise minigame (RelayStabiliseClient), and that is where the time and
	-- the broadcast live — the hold here is just long enough that you cannot
	-- grab a relay by brushing past it.
	prompt.HoldDuration = GameConfig.Relay.Stabilise.GrabSeconds
	prompt.Parent = button

	-- Way-finding marker: unpressed relays glow through walls; removed on press.
	local highlight = Instance.new("Highlight")
	highlight.FillColor = RELAY_OFF_COLOR
	highlight.OutlineColor = RELAY_OFF_COLOR
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = relayModel
	highlight.Parent = relayModel

	return {
		index = index,
		button = button,
		prompt = prompt,
		light = light,
		highlight = highlight,
		isPressed = false,
		hasSummoned = false,
		holdingPlayers = {},
		callDrone = nil,
	}
end

-- A hiding locker, recessed into the wall cell the planner carved for it
-- (design/gdd/chamber-lockers.md, ADR-006). The cell is already non-walkable
-- and excluded from the wall pass, so this fills a real alcove rather than
-- sitting proud of a flat wall.
local function buildLocker(
	plan: ChamberPlanner.ChamberPlan,
	locker: ChamberPlanner.Locker,
	index: number,
	parent: Instance
): LockerHandle
	local config = GameConfig.Locker
	-- dir points INTO the wall, so -dir is the way the door faces.
	local wallDir = Vector3.new(locker.dir.x, 0, locker.dir.y)
	local faceDir = -wallDir
	local cellPosition = cellCenter(plan, locker.cell.x, locker.cell.y)
	local floorY = cellPosition.Y

	local model = Instance.new("Model")
	model.Name = ArenaObjectName.ChamberLockerModel
	model.Parent = parent

	-- Sits back in the alcove so the door is roughly flush with the wall line.
	local bodyCenter = Vector3.new(cellPosition.X, floorY + config.HeightStuds / 2, cellPosition.Z)
		+ wallDir * (plan.cellStuds - config.DepthStuds) / 2
	local bodyFrame = CFrame.lookAt(bodyCenter, bodyCenter + faceDir)
	local bodySize = Vector3.new(config.WidthStuds, config.HeightStuds, config.DepthStuds)

	local shell = createPart({
		name = "ChamberLockerShell",
		size = bodySize,
		cframe = bodyFrame,
		color = LOCKER_BODY_COLOR,
		material = Enum.Material.DiamondPlate,
	}, model)
	model.PrimaryPart = shell

	-- The door is a thin plate on the front face. It is the part the rattle
	-- shakes, so it gets its own closed pose to settle back to.
	local doorThickness = 0.3
	local closedCFrame = bodyFrame * CFrame.new(0, 0, (config.DepthStuds - doorThickness) / 2)
	local door = createPart({
		name = ArenaObjectName.ChamberLockerDoor,
		size = Vector3.new(config.WidthStuds - 0.15, config.HeightStuds - 0.2, doorThickness),
		cframe = closedCFrame,
		color = LOCKER_DOOR_COLOR,
		material = Enum.Material.Metal,
	}, model)

	-- The vent slit: what an occupant watches the room through, and the only
	-- part of a locker that reads as occupiable from across a room.
	createPart({
		name = "ChamberLockerSlit",
		size = Vector3.new(config.WidthStuds * 0.6, config.SlitHeightStuds, doorThickness + 0.12),
		cframe = closedCFrame * CFrame.new(0, config.CameraHeightStuds - config.HeightStuds / 2, 0),
		color = LOCKER_SLIT_COLOR,
		material = Enum.Material.Slate,
	}, model)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = GameString.ChamberLockerPromptAction
	prompt.ObjectText = GameString.ChamberLockerPromptObject
	prompt.MaxActivationDistance = config.PromptDistance
	prompt.RequiresLineOfSight = false
	-- A commitment, not a tap: long enough that you cannot fall into a locker
	-- by brushing past one while running for your life.
	prompt.HoldDuration = config.EnterSeconds
	prompt.Parent = door

	-- Eyes at the slit, looking out of the alcove.
	local cameraPosition = Vector3.new(bodyCenter.X, floorY + config.CameraHeightStuds, bodyCenter.Z)
	local cameraCFrame = CFrame.lookAt(cameraPosition, cameraPosition + faceDir)

	-- Standing inside, facing the door. The occupant's own client makes their
	-- character invisible to themselves, so this only has to be somewhere the
	-- body is fully enclosed.
	local insidePosition = Vector3.new(bodyCenter.X, floorY + 3, bodyCenter.Z)
	local insideCFrame = CFrame.lookAt(insidePosition, insidePosition + faceDir)

	-- Put down in the walkable cell in front of the door, facing out. That cell
	-- is guaranteed floor: the planner only carves a wall cell whose inward
	-- neighbour is the room it belongs to.
	local exitPosition = cellPosition + faceDir * plan.cellStuds + Vector3.new(0, 3, 0)
	local exitCFrame = CFrame.lookAt(exitPosition, exitPosition + faceDir)

	return {
		index = index,
		model = model,
		door = door,
		prompt = prompt,
		position = Vector3.new(cellPosition.X, floorY, cellPosition.Z),
		cameraCFrame = cameraCFrame,
		insideCFrame = insideCFrame,
		exitCFrame = exitCFrame,
		closedCFrame = closedCFrame,
	}
end

--- Build the chamber world from a plan. Returns handles for ChamberServer.
function ChamberBuilder.build(plan: ChamberPlanner.ChamberPlan): ChamberHandles
	assert(not ChamberBuilder._handles, "ChamberBuilder.build() called while a chamber exists")

	local config = GameConfig.Chamber
	local wallHeight = config.WallHeightStuds
	local footprint = plan.gridCells * plan.cellStuds

	local folder = Instance.new("Folder")
	folder.Name = "Chamber"

	-- Floor: one slab under the whole footprint.
	createPart({
		name = "ChamberFloor",
		size = Vector3.new(footprint, 2, footprint),
		cframe = CFrame.new(0, -1, config.CenterZOffsetStuds),
		color = FLOOR_COLOR,
		material = Enum.Material.Concrete,
	}, folder)

	-- Walls: every solid cell except the exit alcove, greedy-merged into boxes.
	local alcoveCells = getAlcoveCells(plan)
	local solid: { { boolean } } = {}
	for y = 1, plan.gridCells do
		solid[y] = {}
		for x = 1, plan.gridCells do
			solid[y][x] = not plan.walkable[y][x]
		end
	end
	for _, cell in alcoveCells do
		solid[cell.y][cell.x] = false
	end
	-- Locker cells are carved wall (ADR-006). Excluding them here is what turns
	-- the carve into an alcove instead of burying each locker inside a solid
	-- block of merged wall.
	for _, locker in plan.lockers do
		solid[locker.cell.y][locker.cell.x] = false
	end
	for _, rect in mergeRects(solid, plan.gridCells) do
		local center, size = rectCenterAndSize(plan, rect)
		createPart({
			name = "ChamberWall",
			size = Vector3.new(size.X, wallHeight, size.Z),
			cframe = CFrame.new(center + Vector3.new(0, wallHeight / 2, 0)),
			color = WALL_COLOR,
			material = Enum.Material.CorrodedMetal,
		}, folder)
	end

	local lampLights: { SpotLight } = {}

	-- Room ceilings + lamps; halls get a raised ceiling with clerestory bands.
	local inRoom: { { boolean } } = {}
	for y = 1, plan.gridCells do
		inRoom[y] = table.create(plan.gridCells, false)
	end
	for _, room in plan.rooms do
		local ceilingHeight = if room.kind == "hall" then config.HallHeightStuds else wallHeight
		local center, size = rectCenterAndSize(plan, room.rect)
		createPart({
			name = "ChamberCeiling",
			size = Vector3.new(size.X, 1, size.Z),
			cframe = CFrame.new(center + Vector3.new(0, ceilingHeight + 0.5, 0)),
			color = if room.kind == "hall" then HALL_CEILING_COLOR else CEILING_COLOR,
			material = Enum.Material.Concrete,
		}, folder)
		if room.kind == "hall" then
			-- Clerestory bands close the gap between wall top and hall ceiling.
			local bandHeight = config.HallHeightStuds - wallHeight
			local bandY = wallHeight + bandHeight / 2
			for _, band in {
				{ offset = Vector3.new(0, 0, -size.Z / 2), size = Vector3.new(size.X + 2, bandHeight, 1) },
				{ offset = Vector3.new(0, 0, size.Z / 2), size = Vector3.new(size.X + 2, bandHeight, 1) },
				{ offset = Vector3.new(-size.X / 2, 0, 0), size = Vector3.new(1, bandHeight, size.Z + 2) },
				{ offset = Vector3.new(size.X / 2, 0, 0), size = Vector3.new(1, bandHeight, size.Z + 2) },
			} do
				createPart({
					name = "ChamberHallBand",
					size = band.size,
					cframe = CFrame.new(center + band.offset + Vector3.new(0, bandY, 0)),
					color = WALL_COLOR,
					material = Enum.Material.Concrete,
				}, folder)
			end
		end
		for _, point in lampPointsForRect(plan, room.rect) do
			table.insert(
				lampLights,
				addLamp(folder, point + Vector3.new(0, ceilingHeight - 0.7, 0), ceilingHeight - 0.7)
			)
		end
		for y = room.rect.y, room.rect.y + room.rect.h - 1 do
			for x = room.rect.x, room.rect.x + room.rect.w - 1 do
				inRoom[y][x] = true
			end
		end
	end

	-- Corridor ceilings (walkable cells outside every room) + a lamp per slab.
	local corridorMask: { { boolean } } = {}
	for y = 1, plan.gridCells do
		corridorMask[y] = {}
		for x = 1, plan.gridCells do
			corridorMask[y][x] = plan.walkable[y][x] and not inRoom[y][x]
		end
	end
	for _, rect in mergeRects(corridorMask, plan.gridCells) do
		local center, size = rectCenterAndSize(plan, rect)
		createPart({
			name = "ChamberCorridorCeiling",
			size = Vector3.new(size.X, 1, size.Z),
			cframe = CFrame.new(center + Vector3.new(0, wallHeight + 0.5, 0)),
			color = CEILING_COLOR,
			material = Enum.Material.Concrete,
		}, folder)
		for _, point in lampPointsForRect(plan, rect) do
			table.insert(
				lampLights,
				addLamp(folder, point + Vector3.new(0, wallHeight - 0.7, 0), wallHeight - 0.7)
			)
		end
	end
	startLampFlicker(folder, lampLights)

	-- Interior doors.
	local doors: { DoorHandle } = {}
	for _, doorway in plan.doorways do
		table.insert(doors, buildDoor(plan, doorway, folder))
	end

	-- Relays.
	local relays: { RelayHandle } = {}
	for index, relay in plan.relays do
		table.insert(relays, buildRelay(plan, relay, index, folder))
	end

	-- Hiding lockers.
	local lockers: { LockerHandle } = {}
	for index, locker in plan.lockers do
		table.insert(lockers, buildLocker(plan, locker, index, folder))
	end

	-- Exit door + alcove + status light + trigger. Door, frame, and light live
	-- in one Model so the unlock Highlight glows the whole assembly (a
	-- Highlight never renders on fully transparent parts, so it must adorn
	-- real geometry; frame + light stay put after the door slides away).
	local exitModel = Instance.new("Model")
	exitModel.Name = "ChamberExit"
	exitModel.Parent = folder
	local exitDirWorld = Vector3.new(plan.exit.dir.x, 0, plan.exit.dir.y)
	local exitCellPosition = cellCenter(plan, plan.exit.cell.x, plan.exit.cell.y)
	local exitPlane = exitCellPosition + exitDirWorld * (plan.cellStuds / 2)
	local exitDoorSize = if plan.exit.dir.x ~= 0
		then Vector3.new(1.5, wallHeight - 0.1, plan.cellStuds)
		else Vector3.new(plan.cellStuds, wallHeight - 0.1, 1.5)
	local exitDoor = createPart({
		name = "ChamberExitDoor",
		size = exitDoorSize,
		cframe = CFrame.new(exitPlane + Vector3.new(0, wallHeight / 2, 0)),
		color = EXIT_DOOR_COLOR,
		material = Enum.Material.CorrodedMetal,
	}, exitModel)
	local exitFrameSize = if plan.exit.dir.x ~= 0
		then Vector3.new(2, 1.2, plan.cellStuds + 2)
		else Vector3.new(plan.cellStuds + 2, 1.2, 2)
	local exitFrame = createPart({
		name = "ChamberExitFrame",
		size = exitFrameSize,
		cframe = CFrame.new(exitPlane + Vector3.new(0, wallHeight - 0.5, 0)),
		color = DOOR_FRAME_COLOR,
		material = Enum.Material.DiamondPlate,
	}, exitModel)

	local exitLightPart = createPart({
		name = "ChamberExitLight",
		size = Vector3.new(1.2, 1.2, 1.2),
		cframe = CFrame.new(exitPlane - exitDirWorld * 1.6 + Vector3.new(0, wallHeight - 2, 0)),
		color = EXIT_LOCKED_LIGHT_COLOR,
		material = Enum.Material.Neon,
		canCollide = false,
	}, exitModel)
	local exitLight = Instance.new("PointLight")
	exitLight.Color = EXIT_LOCKED_LIGHT_COLOR
	exitLight.Brightness = 1.6
	exitLight.Range = 18
	exitLight.Shadows = false
	exitLight.Parent = exitLightPart

	local exitTrigger: Part
	if #alcoveCells > 0 then
		local first = cellCenter(plan, alcoveCells[1].x, alcoveCells[1].y)
		local last = cellCenter(plan, alcoveCells[#alcoveCells].x, alcoveCells[#alcoveCells].y)
		local center = (first + last) / 2
		local span = (last - first):Abs() + Vector3.new(plan.cellStuds, 0, plan.cellStuds)
		-- Ceiling over the carved alcove.
		createPart({
			name = "ChamberAlcoveCeiling",
			size = Vector3.new(span.X, 1, span.Z),
			cframe = CFrame.new(center + Vector3.new(0, wallHeight + 0.5, 0)),
			color = CEILING_COLOR,
			material = Enum.Material.Concrete,
		}, folder)
		exitTrigger = createPart({
			name = "ChamberExitTrigger",
			size = Vector3.new(span.X, wallHeight - 1, span.Z),
			cframe = CFrame.new(center + Vector3.new(0, wallHeight / 2, 0)),
			transparency = 1,
			canCollide = false,
		}, folder)
	else
		-- Relaxed exit spot with no carvable alcove: trigger sits on the
		-- doorline itself (still gated by the unlock in ChamberServer).
		exitTrigger = createPart({
			name = "ChamberExitTrigger",
			size = exitDoorSize + Vector3.new(2, 0, 2),
			cframe = CFrame.new(exitPlane + Vector3.new(0, wallHeight / 2, 0)),
			transparency = 1,
			canCollide = false,
		}, folder)
	end
	exitTrigger.CanTouch = true

	-- Spawn pads.
	local spawnCFrames: { CFrame } = {}
	for _, cell in plan.spawnCells do
		local position = cellCenter(plan, cell.x, cell.y)
		createPart({
			name = "ChamberSpawnPad",
			size = Vector3.new(plan.cellStuds - 0.5, 0.4, plan.cellStuds - 0.5),
			cframe = CFrame.new(position + Vector3.new(0, 0.2, 0)),
			color = SPAWN_PAD_COLOR,
			material = Enum.Material.Neon,
		}, folder)
		table.insert(spawnCFrames, CFrame.new(position + Vector3.new(0, 4, 0)))
	end

	folder.Parent = Workspace

	local handles: ChamberHandles = {
		folder = folder,
		doors = doors,
		relays = relays,
		lockers = lockers,
		exitDoor = exitDoor,
		exitFrame = exitFrame,
		exitModel = exitModel,
		exitLightPart = exitLightPart,
		exitLight = exitLight,
		exitTrigger = exitTrigger,
		spawnCFrames = spawnCFrames,
	}
	ChamberBuilder._handles = handles
	ChamberBuilder._nextSpawnIndex = 1
	return handles
end

function ChamberBuilder.isBuilt(): boolean
	return ChamberBuilder._handles ~= nil
end

--- Floor-level world position of a grid cell's center.
function ChamberBuilder.cellToWorld(plan: ChamberPlanner.ChamberPlan, cell: ChamberPlanner.Cell): Vector3
	return cellCenter(plan, cell.x, cell.y)
end

--- Grid cell containing a world position (clamped to the grid).
function ChamberBuilder.worldToCell(plan: ChamberPlanner.ChamberPlan, position: Vector3): ChamberPlanner.Cell
	local half = plan.gridCells * plan.cellStuds / 2
	local x = math.floor((position.X + half) / plan.cellStuds) + 1
	local y = math.floor((position.Z - GameConfig.Chamber.CenterZOffsetStuds + half) / plan.cellStuds) + 1
	return {
		x = math.clamp(x, 1, plan.gridCells),
		y = math.clamp(y, 1, plan.gridCells),
	}
end

--- Round-robin spawn pad in the entrance room (used by CharacterSpawner).
function ChamberBuilder.getNextSpawnCFrame(): CFrame
	local handles = assert(ChamberBuilder._handles, "Chamber is not built")
	local spawnCFrame = handles.spawnCFrames[ChamberBuilder._nextSpawnIndex]
	ChamberBuilder._nextSpawnIndex = (ChamberBuilder._nextSpawnIndex % #handles.spawnCFrames) + 1
	return spawnCFrame
end

--- Slide a door from its current height to `targetProgress` of the full
--- travel. Duration is proportional to the distance left, so a jammed door
--- resumed later still costs `DoorOpenSeconds` of total travel time.
local function slideDoorTo(
	door: DoorHandle,
	targetProgress: number,
	onArrived: () -> (),
	secondsOverride: number?
)
	local travelStuds = door.part.Size.Y - DOOR_SLIDE_INSET
	local remaining = math.abs(targetProgress - door.openProgress)
	local tween = TweenService:Create(
		door.part,
		TweenInfo.new(secondsOverride or GameConfig.Chamber.DoorOpenSeconds * remaining, Enum.EasingStyle.Linear),
		{ CFrame = door.closedCFrame + Vector3.new(0, travelStuds * targetProgress, 0) }
	)
	tween.Completed:Once(function(playbackState: Enum.PlaybackState)
		if playbackState ~= Enum.PlaybackState.Completed or door.part.Parent == nil then
			return
		end
		door.openProgress = targetProgress
		door.isSliding = false
		onArrived()
	end)
	tween:Play()
end

--- Slide an interior door up into its frame over `DoorOpenSeconds`; it stays
--- open. A door has a `DoorJamChance` of seizing partway on its first open —
--- it stops, the prompt comes back, and the player has to trigger it again to
--- force the rest of the way. `force` skips the jam roll: the monster shoulders
--- doors aside, and it also frees a door a player left jammed.
function ChamberBuilder.openDoor(door: DoorHandle, force: boolean?)
	if door.isOpen or door.isSliding then
		return
	end
	door.isSliding = true
	door.prompt.Enabled = false
	-- Sits after the early-out above, so a jammed door re-opened later sounds
	-- once per actual slide rather than once per prompt press.
	SoundManager:PlayLocalSound(SoundName.DoorOpen, door.part)

	local chamber = GameConfig.Chamber
	local targetProgress = 1
	if not force and not door.hasJammed and DOOR_RANDOM:NextNumber() < chamber.DoorJamChance then
		door.hasJammed = true
		targetProgress = DOOR_RANDOM:NextNumber(chamber.DoorJamProgressMin, chamber.DoorJamProgressMax)
	end

	slideDoorTo(door, targetProgress, function()
		if door.openProgress >= 1 then
			door.isOpen = true
			door.part.CanCollide = false
			-- Disabled rather than destroyed: Iron Lung can slam this door shut
			-- again later, and the prompt (and ChamberServer's connection to it)
			-- has to survive for the door to be re-openable.
			door.prompt.Enabled = false
			return
		end
		-- Jammed: the doorway is still blocked, so hand the prompt back.
		door.prompt.ActionText = GameString.ChamberDoorJammedPromptAction
		door.prompt.ObjectText = GameString.ChamberDoorJammedPromptObject
		door.prompt.Enabled = true
	end)
end

--[[
	Slam a door shut in DoorSlamSeconds (Iron Lung's scream). The reverse of
	openDoor: the door drops back to its closed CFrame, becomes solid again on
	arrival — never while it is travelling, so it cannot shove a player who
	steps under it — and hands its prompt back so it can be opened again.

	Returns true when a slam actually started (an already-closed or currently
	sliding door is left alone).
]]
function ChamberBuilder.slamDoor(door: DoorHandle): boolean
	if door.isSliding or door.openProgress <= 0 then
		return false
	end

	door.isSliding = true
	door.isOpen = false
	door.prompt.Enabled = false
	SoundManager:PlayLocalSound(SoundName.DoorOpen, door.part)

	slideDoorTo(door, 0, function()
		door.part.CanCollide = true
		door.prompt.ActionText = GameString.ChamberDoorPromptAction
		door.prompt.ObjectText = GameString.ChamberDoorPromptObject
		door.prompt.Enabled = true
	end, GameConfig.IronLung.DoorSlamSeconds)

	return true
end

-- Tears down the live call tell: the attribute the clients draw from, the
-- relay's hot colour, and the drone. Idempotent, so every path that can end a
-- hold (release, completion, Relay Hunger, chamber teardown) may call it.
local function clearRelayCall(relay: RelayHandle)
	table.clear(relay.holdingPlayers)
	relay.button:SetAttribute(Attribute.RelayCalling, nil)

	local drone = relay.callDrone
	relay.callDrone = nil
	if drone then
		-- Slide the drone down as it dies rather than cutting it: a call that
		-- was let go should sound like it failed, not like it was muted.
		TweenService:Create(drone, TweenInfo.new(RELAY_CALL_DRONE_FADE_SECONDS), {
			PlaybackSpeed = GameConfig.Relay.CallDroneStartSpeed / 2,
			Volume = 0,
		}):Play()
		task.delay(RELAY_CALL_DRONE_FADE_SECONDS, function()
			SoundManager:StopLoop(drone)
		end)
	end

	if not relay.isPressed then
		relay.button.Color = RELAY_OFF_COLOR
		relay.light.Color = RELAY_OFF_COLOR
		relay.light.Brightness = RELAY_OFF_BRIGHTNESS
		relay.highlight.FillColor = RELAY_OFF_COLOR
		relay.highlight.OutlineColor = RELAY_OFF_COLOR
	end
end

--[[
	Somebody grabbed this relay and is now stabilising it. The session IS the
	broadcast: the relay goes hot, an attribute the clients watch flips on
	(RelayCallClient draws the beacon and the floor rings from it), and a drone
	starts climbing in pitch.

	The drone climbs over HoldSeconds — the best-case stabilise — and then sits
	at the top. It is a measure of how long you have been shouting, not of how
	close you are to done: the server never sees the needle, and a struggling
	player should sound worse off, not better.

	Ref-counted by player, so two people on one relay share one tell. Whether
	the monster is actually called — and whether this relay has any call left in
	it — is ChamberServer's decision, not this function's.
]]
function ChamberBuilder.beginRelayCall(relay: RelayHandle, player: Player)
	if relay.isPressed then
		return
	end

	local wasQuiet = next(relay.holdingPlayers) == nil
	relay.holdingPlayers[player] = true
	if not wasQuiet then
		return -- somebody else already has it lit
	end

	local call = toColor3(GameConfig.Relay.CallLightRGB)
	relay.button.Color = call
	relay.light.Color = call
	relay.light.Brightness = RELAY_CALL_BRIGHTNESS
	relay.highlight.FillColor = call
	relay.highlight.OutlineColor = call
	relay.button:SetAttribute(Attribute.RelayCalling, true)

	local drone = SoundManager:PlayLocalLoop(SoundName.RelayCall, relay.button)
	drone.PlaybackSpeed = GameConfig.Relay.CallDroneStartSpeed
	relay.callDrone = drone
	-- Climbs across a best-case stabilise, so the pitch tells the room how long
	-- this relay has been shouting.
	TweenService:Create(drone, TweenInfo.new(GameConfig.Relay.HoldSeconds, Enum.EasingStyle.Linear), {
		PlaybackSpeed = GameConfig.Relay.CallDroneEndSpeed,
	}):Play()
end

--- One player let go of (or finished) the hold. The tell only stops once
--- nobody is holding any more.
function ChamberBuilder.endRelayCall(relay: RelayHandle, player: Player)
	if relay.holdingPlayers[player] == nil then
		return
	end
	relay.holdingPlayers[player] = nil
	if next(relay.holdingPlayers) == nil then
		clearRelayCall(relay)
	end
end

--- Force the tell off regardless of who is holding: the relay was pressed,
--- drained, or the chamber is going away.
function ChamberBuilder.stopRelayCall(relay: RelayHandle)
	clearRelayCall(relay)
end

--- Turn a relay green. Rules (counting) live in ChamberServer.
function ChamberBuilder.markRelayPressed(relay: RelayHandle)
	if relay.isPressed then
		return
	end
	relay.isPressed = true
	-- The hold that got here is over; kill the broadcast before the green.
	clearRelayCall(relay)
	SoundManager:PlayLocalSound(SoundName.RelayPress, relay.button)
	-- Disabled rather than destroyed: Relay Hunger can drain this relay back to
	-- red, and both the prompt and ChamberServer's connection to it have to
	-- survive for the group to be able to press it a second time.
	relay.prompt.Enabled = false
	relay.highlight.Enabled = false -- only unpressed relays keep the way-finding glow
	relay.button.Color = RELAY_ON_COLOR
	relay.light.Color = RELAY_ON_COLOR
	relay.light.Brightness = RELAY_ON_BRIGHTNESS
end

--[[
	Turn a relay back to red (Relay Hunger). The exact reverse of
	markRelayPressed: the prompt and way-finding glow come back, so the relay is
	pressable again. Counting lives in ChamberServer.

	Returns true when a relay actually flipped.
]]
function ChamberBuilder.unpressRelay(relay: RelayHandle): boolean
	if not relay.isPressed then
		return false
	end
	relay.isPressed = false
	SoundManager:PlayLocalSound(SoundName.RelayPress, relay.button)
	relay.prompt.Enabled = true
	relay.highlight.Enabled = true
	relay.highlight.FillColor = RELAY_OFF_COLOR
	relay.highlight.OutlineColor = RELAY_OFF_COLOR
	relay.button.Color = RELAY_OFF_COLOR
	relay.light.Color = RELAY_OFF_COLOR
	relay.light.Brightness = RELAY_OFF_BRIGHTNESS
	return true
end

--[[
	Relay Hunger's warning tell: while the monster is working on a pressed relay
	its light goes amber. Amber means still savable — get line of sight on the
	monster and the drain resets. Restores the green press state when it stops.
]]
function ChamberBuilder.setRelayDraining(relay: RelayHandle, isDraining: boolean)
	if not relay.isPressed then
		return
	end
	local warning = GameConfig.RelayHunger.WarningLightRGB
	local color = if isDraining
		then Color3.fromRGB(warning[1], warning[2], warning[3])
		else RELAY_ON_COLOR
	relay.button.Color = color
	relay.light.Color = color
	relay.light.Brightness = if isDraining then 3 else RELAY_ON_BRIGHTNESS
end

--- Flip the status light green, mark the exit through walls, and slide the
--- exit door open.
function ChamberBuilder.openExitDoor()
	local handles = assert(ChamberBuilder._handles, "Chamber is not built")
	SoundManager:PlayLocalSound(SoundName.DoorOpen, handles.exitDoor)
	handles.exitLightPart.Color = EXIT_UNLOCKED_LIGHT_COLOR
	handles.exitLight.Color = EXIT_UNLOCKED_LIGHT_COLOR
	handles.exitLight.Brightness = 2.4

	-- Way-finding marker on the whole exit assembly; the frame and light stay
	-- put after the door slides away, keeping the doorway marked.
	local highlight = Instance.new("Highlight")
	highlight.FillColor = EXIT_UNLOCKED_LIGHT_COLOR
	highlight.OutlineColor = EXIT_UNLOCKED_LIGHT_COLOR
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = handles.exitModel
	highlight.Parent = handles.exitModel
	local tween = TweenService:Create(
		handles.exitDoor,
		TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = handles.exitDoor.CFrame + Vector3.new(0, handles.exitDoor.Size.Y - 0.6, 0) }
	)
	tween.Completed:Once(function()
		handles.exitDoor.CanCollide = false
	end)
	tween:Play()
end

--- Tear the chamber down completely (end of run).
function ChamberBuilder.destroy()
	local handles = ChamberBuilder._handles
	if handles then
		handles.folder:Destroy()
		ChamberBuilder._handles = nil
	end
end

return ChamberBuilder
