--!strict
-- Unit tests for the pure procedural chamber planner (design/gdd/procedural-chamber.md,
-- ADR-003). The planner must be deterministic per seed, different across seeds,
-- fully connected, and must place relays/exit per the GDD's placement rules.
--
-- Lockers (design/gdd/chamber-lockers.md, ADR-006) are the one feature that
-- WRITES to the raster — each carves its cell to non-walkable — so they get the
-- heaviest invariants here: the carve must never seal off part of the chamber,
-- and must never eat a cell some other system already owns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChamberPlanner = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.ChamberPlanner)
local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)

local SEED_SWEEP = 20 -- how many consecutive seeds the structural invariants are checked over
local SWEEP_BASE_SEED = 1000

local function deepEqual(a: any, b: any): boolean
	if typeof(a) ~= typeof(b) then
		return false
	end
	if typeof(a) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not deepEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

-- Independent BFS over the plan's walkable grid (4-neighbor), returning the
-- distance grid seeded from the first spawn cell. -1 = unreachable.
local function bfsFromSpawn(plan: ChamberPlanner.ChamberPlan): { { number } }
	local distance: { { number } } = {}
	for y = 1, plan.gridCells do
		distance[y] = {}
		for x = 1, plan.gridCells do
			distance[y][x] = -1
		end
	end

	local start = plan.spawnCells[1]
	distance[start.y][start.x] = 0
	local queue = { start }
	local head = 1
	while head <= #queue do
		local cell = queue[head]
		head += 1
		local d = distance[cell.y][cell.x]
		for _, offset in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, ny = cell.x + offset[1], cell.y + offset[2]
			if nx >= 1 and nx <= plan.gridCells and ny >= 1 and ny <= plan.gridCells then
				if plan.walkable[ny][nx] and distance[ny][nx] == -1 then
					distance[ny][nx] = d + 1
					table.insert(queue, { x = nx, y = ny })
				end
			end
		end
	end

	return distance
end

local function roomCenter(room: ChamberPlanner.Room): (number, number)
	local cx = room.rect.x + math.floor(room.rect.w / 2)
	local cy = room.rect.y + math.floor(room.rect.h / 2)
	return cx, cy
end

local function rectsOverlap(a: ChamberPlanner.CellRect, b: ChamberPlanner.CellRect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- Cells strictly between two rects along the axis they are separated on. Rects
-- that overlap on both axes return a negative gap.
local function rectGapCells(a: ChamberPlanner.CellRect, b: ChamberPlanner.CellRect): number
	local gapX = math.max(b.x - (a.x + a.w), a.x - (b.x + b.w))
	local gapY = math.max(b.y - (a.y + a.h), a.y - (b.y + b.h))
	return math.max(gapX, gapY)
end

-- Longest straight run of corridor cells (walkable but outside every room)
-- found along any row or column. This is the hallway-length measure: a run of
-- N means N * cellStuds of unbroken corridor between rooms.
local function longestCorridorRun(plan: ChamberPlanner.ChamberPlan): number
	local isRoomCell: { { boolean } } = {}
	for y = 1, plan.gridCells do
		isRoomCell[y] = table.create(plan.gridCells, false)
	end
	for _, room in plan.rooms do
		for y = room.rect.y, room.rect.y + room.rect.h - 1 do
			for x = room.rect.x, room.rect.x + room.rect.w - 1 do
				isRoomCell[y][x] = true
			end
		end
	end

	local function isCorridor(x: number, y: number): boolean
		return plan.walkable[y][x] and not isRoomCell[y][x]
	end

	local longest = 0
	for y = 1, plan.gridCells do
		local run = 0
		for x = 1, plan.gridCells do
			run = if isCorridor(x, y) then run + 1 else 0
			longest = math.max(longest, run)
		end
	end
	for x = 1, plan.gridCells do
		local run = 0
		for y = 1, plan.gridCells do
			run = if isCorridor(x, y) then run + 1 else 0
			longest = math.max(longest, run)
		end
	end
	return longest
end

return function()
	describe("ChamberPlanner.generate determinism", function()
		it("test_chamberplanner_same_seed_produces_identical_plan", function()
			-- Arrange / Act
			local first = ChamberPlanner.generate(42)
			local second = ChamberPlanner.generate(42)

			-- Assert
			expect(deepEqual(first, second)).to.equal(true)
		end)

		it("test_chamberplanner_different_seeds_produce_different_rooms", function()
			-- Arrange / Act
			local planA = ChamberPlanner.generate(1)
			local planB = ChamberPlanner.generate(2)

			-- Assert: the room layouts must differ (rects compared structurally)
			local roomRectsA = {}
			local roomRectsB = {}
			for index, room in planA.rooms do
				roomRectsA[index] = room.rect
			end
			for index, room in planB.rooms do
				roomRectsB[index] = room.rect
			end
			expect(deepEqual(roomRectsA, roomRectsB)).to.equal(false)
		end)
	end)

	describe("ChamberPlanner.generate connectivity", function()
		it("test_chamberplanner_all_walkable_cells_reachable_across_seeds", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange
				local plan = ChamberPlanner.generate(seed)

				-- Act
				local distance = bfsFromSpawn(plan)

				-- Assert: every walkable cell is reachable from the spawn
				for y = 1, plan.gridCells do
					for x = 1, plan.gridCells do
						if plan.walkable[y][x] then
							expect(distance[y][x] >= 0).to.equal(true)
						end
					end
				end
			end
		end)
	end)

	describe("ChamberPlanner.generate placement rules", function()
		it("test_chamberplanner_relays_in_distinct_non_entrance_rooms", function()
			-- Arrange / Act
			local plan = ChamberPlanner.generate(7)

			-- Assert
			expect(#plan.relays).to.equal(GameConfig.Chamber.RelayCount)
			local seenRooms: { [number]: boolean } = {}
			for _, relay in plan.relays do
				expect(relay.roomId == plan.entranceRoomId).to.equal(false)
				expect(seenRooms[relay.roomId]).never.to.be.ok()
				seenRooms[relay.roomId] = true
				-- relay cell must sit inside its room's rect
				local rect = plan.rooms[relay.roomId].rect
				expect(relay.cell.x >= rect.x and relay.cell.x < rect.x + rect.w).to.equal(true)
				expect(relay.cell.y >= rect.y and relay.cell.y < rect.y + rect.h).to.equal(true)
			end
		end)

		it("test_chamberplanner_exit_room_is_farthest_from_entrance", function()
			-- Arrange
			local plan = ChamberPlanner.generate(7)

			-- Act: recompute room walk distances independently over the raster
			local distance = bfsFromSpawn(plan)
			local maxDistance = -1
			local exitDistance = -1
			for _, room in plan.rooms do
				local cx, cy = roomCenter(room)
				local d = distance[cy][cx]
				if d > maxDistance then
					maxDistance = d
				end
				if room.id == plan.exitRoomId then
					exitDistance = d
				end
			end

			-- Assert: exit room ties the maximum walk distance and is not the entrance
			expect(plan.exitRoomId == plan.entranceRoomId).to.equal(false)
			expect(exitDistance).to.equal(maxDistance)
		end)

		it("test_chamberplanner_spawn_cells_inside_entrance_room", function()
			-- Arrange / Act
			local plan = ChamberPlanner.generate(7)

			-- Assert
			expect(#plan.spawnCells >= 4).to.equal(true)
			local rect = plan.rooms[plan.entranceRoomId].rect
			for _, cell in plan.spawnCells do
				expect(cell.x >= rect.x and cell.x < rect.x + rect.w).to.equal(true)
				expect(cell.y >= rect.y and cell.y < rect.y + rect.h).to.equal(true)
			end
		end)
	end)

	describe("ChamberPlanner.generate locker placement", function()
		it("test_chamberplanner_lockers_in_distinct_non_entrance_rooms", function()
			-- Arrange / Act
			local plan = ChamberPlanner.generate(7)

			-- Assert: at most the configured count (a room-poor layout may get
			-- fewer, which is allowed), one per room, never at the spawn.
			expect(#plan.lockers <= GameConfig.Chamber.LockerCount).to.equal(true)
			expect(#plan.lockers > 0).to.equal(true)
			local seenRooms: { [number]: boolean } = {}
			for _, locker in plan.lockers do
				expect(locker.roomId == plan.entranceRoomId).to.equal(false)
				expect(seenRooms[locker.roomId]).never.to.be.ok()
				seenRooms[locker.roomId] = true
				local rect = plan.rooms[locker.roomId].rect
				expect(locker.cell.x >= rect.x and locker.cell.x < rect.x + rect.w).to.equal(true)
				expect(locker.cell.y >= rect.y and locker.cell.y < rect.y + rect.h).to.equal(true)
			end
		end)

		it("test_chamberplanner_locker_cells_are_carved_out_of_walkable", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Assert: this is what makes the monster path around a locker
				-- and stops it seeing through one (ADR-006 §1).
				for _, locker in plan.lockers do
					expect(plan.walkable[locker.cell.y][locker.cell.x]).to.equal(false)
				end
			end
		end)

		it("test_chamberplanner_locker_carve_never_disconnects_the_chamber", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Act: independent BFS over the POST-carve raster
				local distance = bfsFromSpawn(plan)

				-- Assert: every remaining floor cell is still reachable. A carve
				-- that would wall off a wing is supposed to be reverted, so a
				-- failure here means a chamber shipped with an unreachable relay.
				for y = 1, plan.gridCells do
					for x = 1, plan.gridCells do
						if plan.walkable[y][x] then
							expect(distance[y][x] >= 0).to.equal(true)
						end
					end
				end
			end
		end)

		it("test_chamberplanner_lockers_back_onto_solid_wall", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Assert: dir points INTO the wall, so the cell behind a locker
				-- must be solid. A locker recessed into a doorway would seal the
				-- room it belongs to.
				for _, locker in plan.lockers do
					local bx = locker.cell.x + locker.dir.x
					local by = locker.cell.y + locker.dir.y
					local isOutsideGrid = bx < 1 or bx > plan.gridCells or by < 1 or by > plan.gridCells
					expect(isOutsideGrid or not plan.walkable[by][bx]).to.equal(true)
				end
			end
		end)

		it("test_chamberplanner_lockers_never_take_a_relay_exit_or_spawn_cell", function()
			-- REDUNDANCY CHECK, and knowingly so: mutation testing shows this
			-- cannot be made to fail by removing ChamberPlanner's cell
			-- reservation, because the collision is structurally impossible.
			-- Relays and lockers never share a room, spawn pads are in the
			-- excluded entrance room, and the exit room is ALWAYS a relay room
			-- (both pick argmax walk-distance from the entrance) so it is never
			-- locker-eligible. What this asserts is the output property that
			-- actually matters — a locker must never carve away the floor a
			-- relay, the exit, or a spawn pad stands on — independent of which
			-- of the two mechanisms is currently enforcing it.
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange
				local plan = ChamberPlanner.generate(seed)
				local taken: { [string]: boolean } = {}
				for _, relay in plan.relays do
					taken[`{relay.cell.x},{relay.cell.y}`] = true
				end
				for _, cell in plan.spawnCells do
					taken[`{cell.x},{cell.y}`] = true
				end
				taken[`{plan.exit.cell.x},{plan.exit.cell.y}`] = true

				-- Assert: carving a cell another system stands on would delete
				-- that relay's floor, or the exit, or a spawn pad.
				for _, locker in plan.lockers do
					expect(taken[`{locker.cell.x},{locker.cell.y}`]).never.to.be.ok()
				end
			end
		end)

		it("test_chamberplanner_lockers_never_share_a_room_with_a_relay", function()
			-- Arrange: ask for far more lockers than there are rooms, so the
			-- spread is forced to run out of free rooms. That exhaustion case
			-- is the ONLY one where "prefer rooms without a relay" and "never
			-- use a room with a relay" differ, so testing it at stock counts
			-- proves nothing (verified by mutation).
			local config = table.clone(GameConfig.Chamber)
			config.LockerCount = 30

			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Act
				local plan = ChamberPlanner.generate(seed, config)
				local relayRooms: { [number]: boolean } = {}
				for _, relay in plan.relays do
					relayRooms[relay.roomId] = true
				end

				-- Assert: it runs out of lockers rather than putting one in a
				-- relay room. A locker beside the objective would undo the
				-- whole point of the spread — hiding is refuge BETWEEN
				-- objectives, and holding a relay is supposed to be exposed.
				expect(#plan.lockers < 30).to.equal(true)
				for _, locker in plan.lockers do
					expect(relayRooms[locker.roomId]).never.to.be.ok()
					expect(locker.roomId == plan.entranceRoomId).to.equal(false)
				end
			end
		end)

		it("test_chamberplanner_lockers_are_deterministic_per_seed", function()
			-- Arrange / Act
			local first = ChamberPlanner.generate(4242)
			local second = ChamberPlanner.generate(4242)

			-- Assert: same seed, same hiding places — chamber knowledge has to
			-- mean something across a retry.
			expect(deepEqual(first.lockers, second.lockers)).to.equal(true)
		end)
	end)

	describe("ChamberPlanner.generate geometry invariants", function()
		it("test_chamberplanner_rooms_inside_footprint_without_overlap", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Assert
				for index, room in plan.rooms do
					expect(room.rect.x >= 1).to.equal(true)
					expect(room.rect.y >= 1).to.equal(true)
					expect(room.rect.x + room.rect.w - 1 <= plan.gridCells).to.equal(true)
					expect(room.rect.y + room.rect.h - 1 <= plan.gridCells).to.equal(true)
					for otherIndex, other in plan.rooms do
						if otherIndex > index then
							expect(rectsOverlap(room.rect, other.rect)).to.equal(false)
						end
					end
				end
			end
		end)

		it("test_chamberplanner_generates_at_least_ten_rooms_across_seeds", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Assert
				expect(#plan.rooms >= 10).to.equal(true)
			end
		end)

		it("test_chamberplanner_doorways_bridge_room_and_corridor_cells", function()
			-- Arrange / Act
			local plan = ChamberPlanner.generate(7)

			-- Assert: every doorway names a real room, its inside cell is in that
			-- room, and its outside cell is walkable corridor space
			expect(#plan.doorways > 0).to.equal(true)
			for _, doorway in plan.doorways do
				local room = plan.rooms[doorway.roomId]
				expect(room).to.be.ok()
				local rect = room.rect
				for _, crossing in doorway.crossings do
					local inside = crossing.inside
					local outside = crossing.outside
					expect(inside.x >= rect.x and inside.x < rect.x + rect.w).to.equal(true)
					expect(inside.y >= rect.y and inside.y < rect.y + rect.h).to.equal(true)
					expect(plan.walkable[outside.y][outside.x]).to.equal(true)
				end
			end
		end)
	end)

	describe("ChamberPlanner.generate corridor length", function()
		it("test_chamberplanner_rooms_separated_by_double_room_padding", function()
			-- Every room is inset RoomPaddingCells from its BSP leaf border, so any
			-- two rooms are separated by at least twice that -- the gutter every
			-- corridor runs through.
			local minimumGap = 2 * GameConfig.Chamber.RoomPaddingCells
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Assert
				for index, room in plan.rooms do
					for otherIndex, other in plan.rooms do
						if otherIndex > index then
							expect(rectGapCells(room.rect, other.rect) >= minimumGap).to.equal(true)
						end
					end
				end
			end
		end)

		it("test_chamberplanner_every_seed_has_a_long_straight_corridor", function()
			-- A corridor crossing one gutter perpendicular is 2 * RoomPaddingCells
			-- long; every layout must contain at least one such run, otherwise the
			-- chamber is just a series of abutting rooms.
			local minimumRun = 2 * GameConfig.Chamber.RoomPaddingCells
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange / Act
				local plan = ChamberPlanner.generate(seed)

				-- Assert
				expect(longestCorridorRun(plan) >= minimumRun).to.equal(true)
			end
		end)
	end)
end
