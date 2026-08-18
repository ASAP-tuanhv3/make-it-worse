--!strict
-- Unit tests for the pure grid navigation used by the chamber monster
-- (design/gdd/monster-in-chamber.md, ADR-004): BFS paths over a chamber
-- plan's walkable grid and Bresenham line of sight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChamberNav = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.ChamberNav)
local ChamberPlanner = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.ChamberPlanner)

local SEED_SWEEP = 20
local SWEEP_BASE_SEED = 3000

-- Small hand-built grid: two 1-cell-wide rooms joined by a corridor row,
-- with a solid wall column between them elsewhere.
--   row 1: W W W W W
--   row 2: W . W . W
--   row 3: W . . . W
--   row 4: W W W W W
local function buildTestGrid(): ({ { boolean } }, number)
	local gridCells = 5
	local walkable: { { boolean } } = {}
	for y = 1, gridCells do
		walkable[y] = table.create(gridCells, false)
	end
	walkable[2][2] = true
	walkable[2][4] = true
	walkable[3][2] = true
	walkable[3][3] = true
	walkable[3][4] = true
	return walkable, gridCells
end

local function roomCenter(room: ChamberPlanner.Room): (number, number)
	return room.rect.x + math.floor(room.rect.w / 2), room.rect.y + math.floor(room.rect.h / 2)
end

return function()
	describe("ChamberNav.findPath on a hand-built grid", function()
		it("test_chambernav_path_endpoints_match_request", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()

			-- Act
			local path = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 2 }, { x = 4, y = 2 })

			-- Assert
			expect(path).to.be.ok()
			local resolved = path :: { ChamberNav.Cell }
			expect(resolved[1].x).to.equal(2)
			expect(resolved[1].y).to.equal(2)
			expect(resolved[#resolved].x).to.equal(4)
			expect(resolved[#resolved].y).to.equal(2)
		end)

		it("test_chambernav_path_cells_walkable_and_adjacent", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()

			-- Act
			local path = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 2 }, { x = 4, y = 2 })

			-- Assert
			local resolved = path :: { ChamberNav.Cell }
			for index, cell in resolved do
				expect(walkable[cell.y][cell.x]).to.equal(true)
				if index > 1 then
					local previous = resolved[index - 1]
					local step = math.abs(cell.x - previous.x) + math.abs(cell.y - previous.y)
					expect(step).to.equal(1)
				end
			end
			-- The only route detours through row 3: shortest path length is 5 cells
			expect(#resolved).to.equal(5)
		end)

		it("test_chambernav_unreachable_target_returns_nil", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()
			walkable[3][3] = false -- sever the corridor

			-- Act
			local path = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 2 }, { x = 4, y = 2 })

			-- Assert
			expect(path).never.to.be.ok()
		end)

		it("test_chambernav_same_cell_returns_single_cell_path", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()

			-- Act
			local path = ChamberNav.findPath(walkable, gridCells, { x = 3, y = 3 }, { x = 3, y = 3 })

			-- Assert
			local resolved = path :: { ChamberNav.Cell }
			expect(#resolved).to.equal(1)
			expect(resolved[1].x).to.equal(3)
			expect(resolved[1].y).to.equal(3)
		end)

		it("test_chambernav_findpath_is_deterministic", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()

			-- Act
			local first = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 3 }, { x = 4, y = 2 })
			local second = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 3 }, { x = 4, y = 2 })

			-- Assert: identical sequence both times
			local a = first :: { ChamberNav.Cell }
			local b = second :: { ChamberNav.Cell }
			expect(#a).to.equal(#b)
			for index, cell in a do
				expect(cell.x).to.equal(b[index].x)
				expect(cell.y).to.equal(b[index].y)
			end
		end)
	end)

	describe("ChamberNav.hasLineOfSight", function()
		it("test_chambernav_los_true_along_open_corridor", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()

			-- Act / Assert: row 3 is fully open between x=2 and x=4
			expect(ChamberNav.hasLineOfSight(walkable, gridCells, { x = 2, y = 3 }, { x = 4, y = 3 })).to.equal(true)
		end)

		it("test_chambernav_los_false_through_wall", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()

			-- Act / Assert: row 2 has a wall cell at x=3 between the two rooms
			expect(ChamberNav.hasLineOfSight(walkable, gridCells, { x = 2, y = 2 }, { x = 4, y = 2 })).to.equal(false)
		end)

		it("test_chambernav_los_is_symmetric", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()
			local pairs = {
				{ { x = 2, y = 3 }, { x = 4, y = 3 } },
				{ { x = 2, y = 2 }, { x = 4, y = 2 } },
				{ { x = 2, y = 2 }, { x = 4, y = 3 } },
			}

			-- Act / Assert
			for _, endpoints in pairs do
				local forward = ChamberNav.hasLineOfSight(walkable, gridCells, endpoints[1], endpoints[2])
				local backward = ChamberNav.hasLineOfSight(walkable, gridCells, endpoints[2], endpoints[1])
				expect(forward).to.equal(backward)
			end
		end)
	end)

	describe("ChamberNav.smoothPath", function()
		it("test_chambernav_smoothpath_keeps_endpoints_and_shortens", function()
			-- Arrange: staircase path along the open row/room cells
			local walkable, gridCells = buildTestGrid()
			local path = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 2 }, { x = 4, y = 2 }) :: { ChamberNav.Cell }

			-- Act
			local smoothed = ChamberNav.smoothPath(walkable, gridCells, path)

			-- Assert: same endpoints, never longer than the raw path
			expect(smoothed[1].x).to.equal(2)
			expect(smoothed[1].y).to.equal(2)
			expect(smoothed[#smoothed].x).to.equal(4)
			expect(smoothed[#smoothed].y).to.equal(2)
			expect(#smoothed <= #path).to.equal(true)
		end)

		it("test_chambernav_smoothpath_pairs_have_line_of_sight", function()
			-- Arrange
			local walkable, gridCells = buildTestGrid()
			local path = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 2 }, { x = 4, y = 2 }) :: { ChamberNav.Cell }

			-- Act
			local smoothed = ChamberNav.smoothPath(walkable, gridCells, path)

			-- Assert: every consecutive pair is directly visible (walkable line)
			for index = 2, #smoothed do
				expect(ChamberNav.hasLineOfSight(walkable, gridCells, smoothed[index - 1], smoothed[index])).to.equal(true)
			end
		end)

		it("test_chambernav_smoothpath_collapses_straight_corridor", function()
			-- Arrange: fully open straight row needs only its two endpoints
			local walkable, gridCells = buildTestGrid()
			local path = ChamberNav.findPath(walkable, gridCells, { x = 2, y = 3 }, { x = 4, y = 3 }) :: { ChamberNav.Cell }

			-- Act
			local smoothed = ChamberNav.smoothPath(walkable, gridCells, path)

			-- Assert
			expect(#smoothed).to.equal(2)
		end)
	end)

	describe("ChamberNav.hasLineOfSight supercover", function()
		it("test_chambernav_los_diagonal_blocked_by_corner_walls", function()
			-- Arrange: only the two diagonal cells are open; the crossing's two
			-- side cells are solid, so a 7-stud-wide monster cannot squeeze
			-- through the corner — supercover LOS must reject it.
			local gridCells = 4
			local walkable: { { boolean } } = {}
			for y = 1, gridCells do
				walkable[y] = table.create(gridCells, false)
			end
			walkable[2][2] = true
			walkable[3][3] = true

			-- Act / Assert
			expect(ChamberNav.hasLineOfSight(walkable, gridCells, { x = 2, y = 2 }, { x = 3, y = 3 })).to.equal(false)
		end)
	end)

	describe("ChamberNav on generated chamber plans", function()
		it("test_chambernav_paths_between_all_rooms_across_seeds", function()
			for seed = SWEEP_BASE_SEED, SWEEP_BASE_SEED + SEED_SWEEP - 1 do
				-- Arrange
				local plan = ChamberPlanner.generate(seed)
				local entrance = plan.rooms[plan.entranceRoomId]
				local fromX, fromY = roomCenter(entrance)

				-- Act / Assert: the entrance reaches every room center
				for _, room in plan.rooms do
					local toX, toY = roomCenter(room)
					local path = ChamberNav.findPath(
						plan.walkable,
						plan.gridCells,
						{ x = fromX, y = fromY },
						{ x = toX, y = toY }
					)
					expect(path).to.be.ok()
				end
			end
		end)
	end)
end
