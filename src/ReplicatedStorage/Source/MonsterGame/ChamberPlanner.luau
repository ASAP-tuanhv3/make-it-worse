--!strict

--[[
	Pure procedural chamber planner (design/gdd/procedural-chamber.md, ADR-003).

	generate(seed) computes an RE2-style indoor layout as plain data — no
	Instances: BSP-split rooms (the largest become tall halls), L-shaped
	corridors carved along the partition tree plus extra loop connections,
	doorways wherever a corridor meets a room, spawn pads in the southmost
	room, the exit on the farthest room's dead wall, and relay buttons spread
	greedily across distinct rooms. Deterministic per seed; a failed roll
	(disconnected raster or too few rooms) retries with seed + 1.

	ChamberBuilder (ServerStorage) turns the plan into greybox parts.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

export type Cell = { x: number, y: number }
export type CellRect = { x: number, y: number, w: number, h: number }
export type RoomKind = "room" | "hall"
export type Room = { id: number, kind: RoomKind, rect: CellRect }
export type Crossing = { inside: Cell, outside: Cell }
export type Doorway = { roomId: number, dir: Cell, crossings: { Crossing } }
export type Relay = { roomId: number, cell: Cell, dir: Cell } -- dir points into the mounting wall
-- A hiding locker recessed into a room wall. `cell` is CARVED OUT of
-- `walkable` (ADR-006): the monster paths around a locker and cannot see
-- through one, exactly as if it were wall. `dir` points into the mounting
-- wall, so -dir is the direction the door faces.
export type Locker = { roomId: number, cell: Cell, dir: Cell }
export type ExitSpec = { roomId: number, cell: Cell, dir: Cell }
export type ChamberPlan = {
	seed: number, -- the seed that actually produced the plan (after retries)
	requestedSeed: number,
	gridCells: number,
	cellStuds: number,
	rooms: { Room },
	walkable: { { boolean } }, -- [y][x], true = floor (room or corridor)
	doorways: { Doorway },
	entranceRoomId: number,
	exitRoomId: number,
	exit: ExitSpec,
	relays: { Relay },
	lockers: { Locker },
	spawnCells: { Cell },
}

type ChamberConfig = typeof(GameConfig.Chamber)

local DIRECTIONS: { Cell } = {
	{ x = 1, y = 0 },
	{ x = -1, y = 0 },
	{ x = 0, y = 1 },
	{ x = 0, y = -1 },
}

local ChamberPlanner = {}

local function roomCenter(room: Room): (number, number)
	return room.rect.x + math.floor(room.rect.w / 2), room.rect.y + math.floor(room.rect.h / 2)
end

-- Recursively split a rect into BSP leaves. Splits the longer axis at a
-- random position that leaves both children >= LeafMinCells; stops once the
-- rect fits within LeafMaxCells (or no legal split exists).
local function splitIntoLeaves(rng: Random, rect: CellRect, config: ChamberConfig, leaves: { CellRect })
	local canSplitW = rect.w >= 2 * config.LeafMinCells
	local canSplitH = rect.h >= 2 * config.LeafMinCells
	local mustSplit = rect.w > config.LeafMaxCells or rect.h > config.LeafMaxCells

	if not mustSplit or (not canSplitW and not canSplitH) then
		table.insert(leaves, rect)
		return
	end

	local splitWide: boolean
	if canSplitW and canSplitH then
		if rect.w > rect.h then
			splitWide = true
		elseif rect.h > rect.w then
			splitWide = false
		else
			splitWide = rng:NextInteger(0, 1) == 0
		end
	else
		splitWide = canSplitW
	end

	if splitWide then
		local cut = rng:NextInteger(config.LeafMinCells, rect.w - config.LeafMinCells)
		splitIntoLeaves(rng, { x = rect.x, y = rect.y, w = cut, h = rect.h }, config, leaves)
		splitIntoLeaves(rng, { x = rect.x + cut, y = rect.y, w = rect.w - cut, h = rect.h }, config, leaves)
	else
		local cut = rng:NextInteger(config.LeafMinCells, rect.h - config.LeafMinCells)
		splitIntoLeaves(rng, { x = rect.x, y = rect.y, w = rect.w, h = cut }, config, leaves)
		splitIntoLeaves(rng, { x = rect.x, y = rect.y + cut, w = rect.w, h = rect.h - cut }, config, leaves)
	end
end

-- Inset a room into its leaf: a RoomPaddingCells wall margin on every side plus
-- a random shrink, clamped to MinRoomCells. Halls skip the shrink entirely.
-- The margin is what makes corridors corridors: two rooms across a leaf seam
-- end up 2 * RoomPaddingCells apart, and the link carved between them runs
-- through that whole gutter.
local function makeRoomRect(rng: Random, leaf: CellRect, isHall: boolean, config: ChamberConfig): CellRect
	local padding = config.RoomPaddingCells
	local availW = leaf.w - 2 * padding
	local availH = leaf.h - 2 * padding
	local w = availW
	local h = availH
	if not isHall then
		-- Shrink is gentle now that padding carries the corridor length; a big
		-- shrink here would only make rooms cramped without adding hallway.
		w = math.max(config.MinRoomCells, availW - rng:NextInteger(0, math.floor(leaf.w / 6)))
		h = math.max(config.MinRoomCells, availH - rng:NextInteger(0, math.floor(leaf.h / 6)))
		w = math.min(w, availW)
		h = math.min(h, availH)
	end
	local offsetX = if w < availW then rng:NextInteger(0, availW - w) else 0
	local offsetY = if h < availH then rng:NextInteger(0, availH - h) else 0
	return { x = leaf.x + padding + offsetX, y = leaf.y + padding + offsetY, w = w, h = h }
end

local function fillRect(walkable: { { boolean } }, rect: CellRect)
	for y = rect.y, rect.y + rect.h - 1 do
		for x = rect.x, rect.x + rect.w - 1 do
			walkable[y][x] = true
		end
	end
end

-- Carve one straight corridor run of CorridorCells width (inclusive cell span).
local function carveRun(walkable: { { boolean } }, x1: number, y1: number, x2: number, y2: number, width: number)
	for y = math.min(y1, y2), math.max(y1, y2) + (if y1 == y2 then width - 1 else 0) do
		for x = math.min(x1, x2), math.max(x1, x2) + (if x1 == x2 then width - 1 else 0) do
			walkable[y][x] = true
		end
	end
end

-- Carve an L-shaped corridor between two cells, elbow order chosen by rng.
local function carveL(rng: Random, walkable: { { boolean } }, from: Cell, to: Cell, width: number)
	if rng:NextInteger(0, 1) == 0 then
		carveRun(walkable, from.x, from.y, to.x, from.y, width)
		carveRun(walkable, to.x, from.y, to.x, to.y, width)
	else
		carveRun(walkable, from.x, from.y, from.x, to.y, width)
		carveRun(walkable, from.x, to.y, to.x, to.y, width)
	end
end

-- Connect the two halves of every BSP split: recursively connect each half,
-- then carve one corridor between the closest pair of rooms across the seam.
-- One connection per internal node spans the whole tree.
local function connectRange(
	rng: Random,
	walkable: { { boolean } },
	rooms: { Room },
	first: number,
	last: number,
	config: ChamberConfig
)
	if first >= last then
		return
	end
	local mid = math.floor((first + last) / 2)
	connectRange(rng, walkable, rooms, first, mid, config)
	connectRange(rng, walkable, rooms, mid + 1, last, config)

	local bestDistance = math.huge
	local bestA: Room? = nil
	local bestB: Room? = nil
	for a = first, mid do
		for b = mid + 1, last do
			local ax, ay = roomCenter(rooms[a])
			local bx, by = roomCenter(rooms[b])
			local distance = math.abs(ax - bx) + math.abs(ay - by)
			if distance < bestDistance then
				bestDistance = distance
				bestA = rooms[a]
				bestB = rooms[b]
			end
		end
	end
	assert(bestA and bestB, "connectRange: empty room range")
	local ax, ay = roomCenter(bestA)
	local bx, by = roomCenter(bestB)
	carveL(rng, walkable, { x = ax, y = ay }, { x = bx, y = by }, config.CorridorCells)
end

-- BFS over the walkable raster; returns the distance grid (-1 = unreachable).
local function bfs(walkable: { { boolean } }, gridCells: number, start: Cell): { { number } }
	local distance: { { number } } = {}
	for y = 1, gridCells do
		distance[y] = {}
		for x = 1, gridCells do
			distance[y][x] = -1
		end
	end
	distance[start.y][start.x] = 0
	local queue: { Cell } = { start }
	local head = 1
	while head <= #queue do
		local cell = queue[head]
		head += 1
		local d = distance[cell.y][cell.x]
		for _, dir in DIRECTIONS do
			local nx, ny = cell.x + dir.x, cell.y + dir.y
			if nx >= 1 and nx <= gridCells and ny >= 1 and ny <= gridCells then
				if walkable[ny][nx] and distance[ny][nx] == -1 then
					distance[ny][nx] = d + 1
					table.insert(queue, { x = nx, y = ny })
				end
			end
		end
	end
	return distance
end

-- Map every walkable cell to the room containing it (0 = corridor).
-- True when every walkable cell is reachable from `start`. Used to validate a
-- fresh raster, and again after each locker carve (ADR-006): a locker turns a
-- floor cell into wall, and a carve that would seal off part of the chamber is
-- reverted rather than shipped.
local function isRasterConnected(walkable: { { boolean } }, gridCells: number, start: Cell): boolean
	local distance = bfs(walkable, gridCells, start)
	for y = 1, gridCells do
		for x = 1, gridCells do
			if walkable[y][x] and distance[y][x] < 0 then
				return false
			end
		end
	end
	return true
end

local function buildRoomIdGrid(rooms: { Room }, gridCells: number): { { number } }
	local roomIdGrid: { { number } } = {}
	for y = 1, gridCells do
		roomIdGrid[y] = {}
		for x = 1, gridCells do
			roomIdGrid[y][x] = 0
		end
	end
	for _, room in rooms do
		for y = room.rect.y, room.rect.y + room.rect.h - 1 do
			for x = room.rect.x, room.rect.x + room.rect.w - 1 do
				roomIdGrid[y][x] = room.id
			end
		end
	end
	return roomIdGrid
end

-- Every room-edge cell whose walkable neighbor lies outside the room is a
-- crossing; contiguous crossings along one edge line group into one doorway.
local function findDoorways(
	rooms: { Room },
	walkable: { { boolean } },
	roomIdGrid: { { number } },
	gridCells: number
): { Doorway }
	local doorways: { Doorway } = {}
	for _, room in rooms do
		for _, dir in DIRECTIONS do
			-- Collect this room's crossings facing dir, in scan order (contiguous
			-- crossings end up adjacent in the list).
			local crossings: { Crossing } = {}
			for y = room.rect.y, room.rect.y + room.rect.h - 1 do
				for x = room.rect.x, room.rect.x + room.rect.w - 1 do
					local ox, oy = x + dir.x, y + dir.y
					if ox >= 1 and ox <= gridCells and oy >= 1 and oy <= gridCells then
						if walkable[oy][ox] and roomIdGrid[oy][ox] ~= room.id and roomIdGrid[y][x] == room.id then
							table.insert(crossings, { inside = { x = x, y = y }, outside = { x = ox, y = oy } })
						end
					end
				end
			end
			-- Group contiguous crossings into doorways.
			local run: { Crossing } = {}
			for index, crossing in crossings do
				if #run > 0 then
					local previous = run[#run].inside
					local contiguous = math.abs(crossing.inside.x - previous.x)
						+ math.abs(crossing.inside.y - previous.y) == 1
					if not contiguous then
						table.insert(doorways, { roomId = room.id, dir = dir, crossings = run })
						run = {}
					end
				end
				table.insert(run, crossing)
				if index == #crossings then
					table.insert(doorways, { roomId = room.id, dir = dir, crossings = run })
				end
			end
		end
	end
	return doorways
end

-- Stable single-number identity for a cell, for use as a set key.
local function cellKey(x: number, y: number, gridCells: number): number
	return (y - 1) * gridCells + x
end

-- Out-of-grid cells count as solid enclosure.
local function isSolid(walkable: { { boolean } }, gridCells: number, x: number, y: number): boolean
	if x < 1 or x > gridCells or y < 1 or y > gridCells then
		return true
	end
	return not walkable[y][x]
end

-- A wall-mounted spot: a cell inside the room whose outward neighbors are
-- solid (never a doorway). With requirePocket, the two outward cells must lie
-- in-grid with solid flanks — a sealed pocket the exit alcove can be carved
-- into without breaking through a neighboring corridor. Falls back to the
-- room center if the whole perimeter is open.
local function pickWallCell(
	rng: Random,
	room: Room,
	walkable: { { boolean } },
	gridCells: number,
	requirePocket: boolean?,
	blocked: { [number]: boolean }?
): (Cell, Cell)
	local candidates: { { cell: Cell, dir: Cell } } = {}
	for _, dir in DIRECTIONS do
		local side: Cell = { x = dir.y, y = dir.x } -- perpendicular to dir
		for y = room.rect.y, room.rect.y + room.rect.h - 1 do
			for x = room.rect.x, room.rect.x + room.rect.w - 1 do
				local onEdge = (dir.x == 1 and x == room.rect.x + room.rect.w - 1)
					or (dir.x == -1 and x == room.rect.x)
					or (dir.y == 1 and y == room.rect.y + room.rect.h - 1)
					or (dir.y == -1 and y == room.rect.y)
				if onEdge then
					local ox, oy = x + dir.x, y + dir.y
					local ox2, oy2 = x + 2 * dir.x, y + 2 * dir.y
					local inGrid = ox >= 1 and ox <= gridCells and oy >= 1 and oy <= gridCells
					local accepted = false
					if inGrid and not walkable[oy][ox] then
						if not requirePocket then
							accepted = isSolid(walkable, gridCells, ox2, oy2)
						else
							accepted = ox2 >= 1
								and ox2 <= gridCells
								and oy2 >= 1
								and oy2 <= gridCells
								and not walkable[oy2][ox2]
								and isSolid(walkable, gridCells, ox + side.x, oy + side.y)
								and isSolid(walkable, gridCells, ox - side.x, oy - side.y)
								and isSolid(walkable, gridCells, ox2 + side.x, oy2 + side.y)
								and isSolid(walkable, gridCells, ox2 - side.x, oy2 - side.y)
						end
					end
					if accepted and blocked and blocked[cellKey(x, y, gridCells)] then
						accepted = false -- already spoken for by a relay, the exit, or a spawn pad
					end
					if accepted then
						table.insert(candidates, { cell = { x = x, y = y }, dir = dir })
					end
				end
			end
		end
	end
	if #candidates == 0 then
		if requirePocket then
			-- No sealed pocket on this room's perimeter: relax to a plain wall spot.
			return pickWallCell(rng, room, walkable, gridCells, false, blocked)
		end
		local cx, cy = roomCenter(room)
		return { x = cx, y = cy }, { x = 0, y = -1 }
	end
	local choice = candidates[rng:NextInteger(1, #candidates)]
	return choice.cell, choice.dir
end

local function tryGenerate(seed: number, config: ChamberConfig): ChamberPlan?
	local rng = Random.new(seed)
	local gridCells = math.floor(config.FootprintStuds / config.CellStuds)

	-- 1. BSP leaves.
	local leaves: { CellRect } = {}
	splitIntoLeaves(rng, { x = 1, y = 1, w = gridCells, h = gridCells }, config, leaves)
	if #leaves < config.RelayCount + 2 or #leaves < 10 then
		return nil
	end

	-- 2. The largest leaves become halls; every leaf gets one inset room.
	local leafOrder = table.create(#leaves, 0)
	for index in leaves do
		leafOrder[index] = index
	end
	table.sort(leafOrder, function(a, b)
		local areaA = leaves[a].w * leaves[a].h
		local areaB = leaves[b].w * leaves[b].h
		if areaA ~= areaB then
			return areaA > areaB
		end
		return a < b
	end)
	local isHallLeaf: { [number]: boolean } = {}
	for rank = 1, math.min(config.HallCount, #leaves) do
		isHallLeaf[leafOrder[rank]] = true
	end

	local rooms: { Room } = {}
	for index, leaf in leaves do
		local isHall = isHallLeaf[index] == true
		table.insert(rooms, {
			id = index,
			kind = (if isHall then "hall" else "room") :: RoomKind,
			rect = makeRoomRect(rng, leaf, isHall, config),
		})
	end

	-- 3. Rasterize rooms, carve the corridor spanning tree + extra loops.
	local walkable: { { boolean } } = {}
	for y = 1, gridCells do
		walkable[y] = table.create(gridCells, false)
	end
	for _, room in rooms do
		fillRect(walkable, room.rect)
	end
	connectRange(rng, walkable, rooms, 1, #rooms, config)
	for _ = 1, config.ExtraLoopConnections do
		local a = rng:NextInteger(1, #rooms)
		local b = rng:NextInteger(1, #rooms)
		if a ~= b then
			local ax, ay = roomCenter(rooms[a])
			local bx, by = roomCenter(rooms[b])
			carveL(rng, walkable, { x = ax, y = ay }, { x = bx, y = by }, config.CorridorCells)
		end
	end

	-- 4. Entrance = southmost room (greatest y edge); spawn pads at its center.
	local entranceRoomId = 1
	local southmostEdge = -1
	for _, room in rooms do
		local edge = room.rect.y + room.rect.h
		if edge > southmostEdge then
			southmostEdge = edge
			entranceRoomId = room.id
		end
	end
	local entranceX, entranceY = roomCenter(rooms[entranceRoomId])
	local spawnCells: { Cell } = {
		{ x = entranceX, y = entranceY },
		{ x = entranceX - 1, y = entranceY },
		{ x = entranceX, y = entranceY - 1 },
		{ x = entranceX - 1, y = entranceY - 1 },
	}

	-- 5. Validate connectivity: every walkable cell reachable from the spawn.
	local distance = bfs(walkable, gridCells, spawnCells[1])
	for y = 1, gridCells do
		for x = 1, gridCells do
			if walkable[y][x] and distance[y][x] < 0 then
				return nil
			end
		end
	end

	-- 6. Exit room = greatest walk distance from the entrance (ties -> first).
	local exitRoomId = 0
	local exitDistance = -1
	for _, room in rooms do
		if room.id ~= entranceRoomId then
			local cx, cy = roomCenter(room)
			if distance[cy][cx] > exitDistance then
				exitDistance = distance[cy][cx]
				exitRoomId = room.id
			end
		end
	end
	if exitRoomId == 0 then
		return nil
	end
	local exitCell, exitDir = pickWallCell(rng, rooms[exitRoomId], walkable, gridCells, true)

	-- 7. Relays: greedy max-min walk-distance spread over non-entrance rooms.
	local roomDistance: { [number]: { { number } } } = {}
	for _, room in rooms do
		local cx, cy = roomCenter(room)
		roomDistance[room.id] = bfs(walkable, gridCells, { x = cx, y = cy })
	end
	local function distanceBetween(fromRoomId: number, toRoomId: number): number
		local cx, cy = roomCenter(rooms[toRoomId])
		return roomDistance[fromRoomId][cy][cx]
	end

	local candidates: { number } = {}
	for _, room in rooms do
		if room.id ~= entranceRoomId then
			table.insert(candidates, room.id)
		end
	end
	local chosen: { number } = {}
	local chosenSet: { [number]: boolean } = {}
	while #chosen < config.RelayCount do
		local bestRoomId = 0
		local bestScore = -1
		for _, roomId in candidates do
			if not chosenSet[roomId] then
				local score
				if #chosen == 0 then
					score = distanceBetween(entranceRoomId, roomId)
				else
					score = math.huge
					for _, pickedId in chosen do
						score = math.min(score, distanceBetween(pickedId, roomId))
					end
				end
				if score > bestScore then
					bestScore = score
					bestRoomId = roomId
				end
			end
		end
		if bestRoomId == 0 then
			return nil
		end
		table.insert(chosen, bestRoomId)
		chosenSet[bestRoomId] = true
	end
	local relays: { Relay } = {}
	for _, roomId in chosen do
		local cell, dir = pickWallCell(rng, rooms[roomId], walkable, gridCells)
		table.insert(relays, { roomId = roomId, cell = cell, dir = dir })
	end

	-- 8. Lockers: hiding spots, one room at most, spread away from each other
	-- AND from the relays and the entrance — a locker is refuge between
	-- objectives, not cover sitting on top of one. Every locker CARVES its cell
	-- out of the walkable raster (ADR-006), so the monster paths around it and
	-- cannot see through it.
	local blockedCells: { [number]: boolean } = {}
	for _, relay in relays do
		blockedCells[cellKey(relay.cell.x, relay.cell.y, gridCells)] = true
	end
	for _, cell in spawnCells do
		blockedCells[cellKey(cell.x, cell.y, gridCells)] = true
	end
	blockedCells[cellKey(exitCell.x, exitCell.y, gridCells)] = true

	local lockerAnchors: { number } = { entranceRoomId }
	local lockerUsedRooms: { [number]: boolean } = { [entranceRoomId] = true }
	for _, roomId in chosen do
		table.insert(lockerAnchors, roomId)
		lockerUsedRooms[roomId] = true
	end

	local lockerRoomIds: { number } = {}
	while #lockerRoomIds < config.LockerCount do
		local bestRoomId = 0
		local bestScore = -1
		for _, room in rooms do
			if not lockerUsedRooms[room.id] then
				local score = math.huge
				for _, anchorId in lockerAnchors do
					score = math.min(score, distanceBetween(anchorId, room.id))
				end
				if score > bestScore then
					bestScore = score
					bestRoomId = room.id
				end
			end
		end
		-- Out of rooms: the chamber simply gets fewer lockers. Never a failed
		-- roll — a layout is not invalid for being short on hiding places.
		if bestRoomId == 0 then
			break
		end
		lockerUsedRooms[bestRoomId] = true
		table.insert(lockerAnchors, bestRoomId)
		table.insert(lockerRoomIds, bestRoomId)
	end

	local lockers: { Locker } = {}
	for _, roomId in lockerRoomIds do
		local cell, dir = pickWallCell(rng, rooms[roomId], walkable, gridCells, false, blockedCells)
		-- pickWallCell falls back to the room CENTER when nothing on the
		-- perimeter qualifies. A locker there would be a pillar in open floor,
		-- so take the miss and skip the room.
		if isSolid(walkable, gridCells, cell.x + dir.x, cell.y + dir.y) then
			walkable[cell.y][cell.x] = false
			if isRasterConnected(walkable, gridCells, spawnCells[1]) then
				blockedCells[cellKey(cell.x, cell.y, gridCells)] = true
				table.insert(lockers, { roomId = roomId, cell = cell, dir = dir })
			else
				-- This cell was load-bearing floor. Put it back.
				walkable[cell.y][cell.x] = true
			end
		end
	end

	local roomIdGrid = buildRoomIdGrid(rooms, gridCells)

	return {
		seed = seed,
		requestedSeed = seed,
		gridCells = gridCells,
		cellStuds = config.CellStuds,
		rooms = rooms,
		walkable = walkable,
		doorways = findDoorways(rooms, walkable, roomIdGrid, gridCells),
		entranceRoomId = entranceRoomId,
		exitRoomId = exitRoomId,
		exit = { roomId = exitRoomId, cell = exitCell, dir = exitDir },
		relays = relays,
		lockers = lockers,
		spawnCells = spawnCells,
	}
end

--- Generate a chamber plan for the seed. Deterministic: the same seed always
--- returns the same plan. Invalid rolls retry with seed + 1 up to
--- GameConfig.Chamber.MaxRetries times before asserting.
function ChamberPlanner.generate(seed: number, configOverride: ChamberConfig?): ChamberPlan
	local config = configOverride or GameConfig.Chamber
	for attempt = 0, config.MaxRetries do
		local plan = tryGenerate(seed + attempt, config)
		if plan then
			plan.requestedSeed = seed
			return plan
		end
	end
	error(`ChamberPlanner.generate: no valid chamber within {config.MaxRetries} retries of seed {seed}`)
end

return ChamberPlanner
