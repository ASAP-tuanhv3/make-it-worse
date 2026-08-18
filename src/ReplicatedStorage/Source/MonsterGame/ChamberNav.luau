--!strict

--[[
	Pure grid navigation over a chamber plan's walkable grid (ADR-004).
	The monster's brain uses this instead of Roblox PathfindingService:
	deterministic, headlessly unit-tested, and the plan's grid is already a
	perfect nav mesh.

	  - findPath: shortest 4-neighbor BFS path between two walkable cells
	  - hasLineOfSight: supercover Bresenham traversal; sight exists iff
	    every crossed cell is walkable, including BOTH cells at a diagonal
	    crossing (the monster is wider than a corner gap)
	  - smoothPath: string-pulls a BFS staircase into the fewest straight
	    segments whose pairs have line of sight
--]]

export type Cell = { x: number, y: number }

local DIRECTIONS: { Cell } = {
	{ x = 1, y = 0 },
	{ x = -1, y = 0 },
	{ x = 0, y = 1 },
	{ x = 0, y = -1 },
}

local ChamberNav = {}

local function isWalkable(walkable: { { boolean } }, gridCells: number, x: number, y: number): boolean
	if x < 1 or x > gridCells or y < 1 or y > gridCells then
		return false
	end
	return walkable[y][x]
end

--- Shortest path (inclusive of both endpoints) between two walkable cells,
--- or nil when no route exists. Deterministic: neighbors expand in a fixed
--- order, so equal-length routes always resolve identically.
function ChamberNav.findPath(
	walkable: { { boolean } },
	gridCells: number,
	from: Cell,
	to: Cell
): { Cell }?
	if not isWalkable(walkable, gridCells, from.x, from.y) or not isWalkable(walkable, gridCells, to.x, to.y) then
		return nil
	end
	if from.x == to.x and from.y == to.y then
		return { { x = from.x, y = from.y } }
	end

	-- BFS with a parent index per visited cell (flattened key = (y-1)*n + x).
	local function keyOf(x: number, y: number): number
		return (y - 1) * gridCells + x
	end

	local parent: { [number]: number } = {}
	local visited: { [number]: boolean } = { [keyOf(from.x, from.y)] = true }
	local queue: { Cell } = { { x = from.x, y = from.y } }
	local head = 1
	local found = false

	while head <= #queue and not found do
		local cell = queue[head]
		head += 1
		for _, dir in DIRECTIONS do
			local nx, ny = cell.x + dir.x, cell.y + dir.y
			local nkey = keyOf(nx, ny)
			if not visited[nkey] and isWalkable(walkable, gridCells, nx, ny) then
				visited[nkey] = true
				parent[nkey] = keyOf(cell.x, cell.y)
				if nx == to.x and ny == to.y then
					found = true
					break
				end
				table.insert(queue, { x = nx, y = ny })
			end
		end
	end

	if not found then
		return nil
	end

	-- Walk parents back from the target, then reverse.
	local reversed: { Cell } = {}
	local currentKey: number? = keyOf(to.x, to.y)
	while currentKey do
		local x = (currentKey - 1) % gridCells + 1
		local y = math.floor((currentKey - 1) / gridCells) + 1
		table.insert(reversed, { x = x, y = y })
		currentKey = parent[currentKey]
	end

	local path: { Cell } = {}
	for index = #reversed, 1, -1 do
		table.insert(path, reversed[index])
	end
	return path
end

--- True when every grid cell crossed by the straight segment between the two
--- cell centers is walkable (supercover Bresenham: a diagonal crossing also
--- requires both side cells, so corner gaps never count as visible).
--- Symmetric in its endpoints.
function ChamberNav.hasLineOfSight(
	walkable: { { boolean } },
	gridCells: number,
	from: Cell,
	to: Cell
): boolean
	-- Canonicalize direction so (a, b) and (b, a) trace identical cells.
	local a, b = from, to
	if b.x < a.x or (b.x == a.x and b.y < a.y) then
		a, b = b, a
	end

	local x, y = a.x, a.y
	local dx = math.abs(b.x - a.x)
	local dy = -math.abs(b.y - a.y)
	local stepX = if a.x < b.x then 1 else -1
	local stepY = if a.y < b.y then 1 else -1
	local err = dx + dy

	while true do
		if not isWalkable(walkable, gridCells, x, y) then
			return false
		end
		if x == b.x and y == b.y then
			return true
		end
		local doubled = 2 * err
		local movedX = doubled >= dy
		local movedY = doubled <= dx
		if movedX and movedY then
			-- Supercover: a diagonal step must clear both crossing cells.
			if not isWalkable(walkable, gridCells, x + stepX, y) then
				return false
			end
			if not isWalkable(walkable, gridCells, x, y + stepY) then
				return false
			end
		end
		if movedX then
			err += dy
			x += stepX
		end
		if movedY then
			err += dx
			y += stepY
		end
	end
end

--- String-pull a findPath result: greedily keep only the farthest cell still
--- in line of sight of the previous kept cell, so the walk becomes straight
--- segments instead of a grid staircase. Endpoints are preserved.
function ChamberNav.smoothPath(walkable: { { boolean } }, gridCells: number, path: { Cell }): { Cell }
	if #path <= 2 then
		return table.clone(path)
	end
	local smoothed: { Cell } = { path[1] }
	local anchor = 1
	while anchor < #path do
		local farthest = anchor + 1
		for candidate = #path, anchor + 1, -1 do
			if ChamberNav.hasLineOfSight(walkable, gridCells, path[anchor], path[candidate]) then
				farthest = candidate
				break
			end
		end
		table.insert(smoothed, path[farthest])
		anchor = farthest
	end
	return smoothed
end

return ChamberNav
