--!strict

--[[
	The monster's chamber brain (design/gdd/monster-in-chamber.md, ADR-004).

	Dormant until release(): then a single ~10 Hz think loop runs the alert
	state machine in MonsterSenses over ChamberNav BFS paths across the
	chamber plan's walkable grid, gliding the anchored MonsterRig root along
	waypoints.

	  - Patrol — nobody sensed: walks a circuit of the rooms whose relay is
	    still unpressed (all relay rooms plus the exit once they are all
	    pressed), pausing to scan at each arrival. Its territory shrinks onto
	    whatever the players still need.
	  - Chase — a player is sensed (grid line of sight, inside the forward
	    vision cone or close enough to be felt): paths straight at the
	    nearest one and fires mutation attacks.
	  - Investigate — sight lost: keeps walking to the last known position
	    for LoseSightGraceSeconds, then falls back to Patrol from there.

	In every mode it slides closed doors open as it reaches them (the lab
	obeys it) and applies contact hits through PlayerStateServer (protection
	window bounds damage; captured players are never targeted or hit).

	Perception is published per character as Attribute.MonsterAlert (a
	MonsterAlertMode value, absent when unaware) so every client can draw the
	eye tell over the players it can see — attributes replicate on change, so
	the whole tell costs no remotes.
	Mutation attacks fire only while chasing — the laser wedge sweep, rocket
	dash lane, and bomb marker all ride the existing MutationTelegraph
	payloads so AttackVisualsClient renders them unchanged; an attack lock
	keeps one telegraph active at a time.

	GameLoopServer drives the lifecycle: placeDormant -> release -> stop.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ChamberNav = require(ReplicatedStorage.Source.MonsterGame.ChamberNav)
local ChamberPlanner = require(ReplicatedStorage.Source.MonsterGame.ChamberPlanner)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local MonsterAlertMode = require(ReplicatedStorage.Source.MonsterGame.MonsterAlertMode)
local MonsterSenses = require(ReplicatedStorage.Source.MonsterGame.MonsterSenses)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local Network = require(ReplicatedStorage.Source.Network)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)

local TICK_SECONDS = 0.1 -- think loop: perception, repath, attacks, doors, contact
local WAYPOINT_REACHED_STUDS = 1
local LASER_HALF_WIDTH_DEGREES = 14
local LASER_SAMPLE_SECONDS = 0.05
local DASH_SAMPLE_SECONDS = 0.03
local BOMB_HATCH_SHOW_SECONDS = 0.5

local ChamberMonsterServer = {}
ChamberMonsterServer._plan = nil :: ChamberPlanner.ChamberPlan?
ChamberMonsterServer._handles = nil :: ChamberBuilder.ChamberHandles?
ChamberMonsterServer._hunting = false
ChamberMonsterServer._movementLocked = false
ChamberMonsterServer._attackBusy = false
ChamberMonsterServer._forceRepath = false
ChamberMonsterServer._cooldownUntil = {} :: { [string]: number }
ChamberMonsterServer._path = {} :: { ChamberNav.Cell }
ChamberMonsterServer._pathIndex = 1
ChamberMonsterServer._yaw = 0
ChamberMonsterServer._heartbeat = nil :: RBXScriptConnection?

-- Alert state (MonsterSenses) and the goal that follows from it.
ChamberMonsterServer._alert = MonsterSenses.newState()
ChamberMonsterServer._goalPosition = nil :: Vector3?
ChamberMonsterServer._lastKnownPosition = nil :: Vector3?
ChamberMonsterServer._patrolRoomId = nil :: number?
ChamberMonsterServer._patrolVisitedRoomIds = {} :: { [number]: boolean }
ChamberMonsterServer._scanUntilClock = 0
-- Attribute.MonsterAlert currently published per player, and the character it
-- was written to (a respawn needs a rewrite).
ChamberMonsterServer._publishedAlert = {} :: { [Player]: { character: Model, mode: MonsterAlertMode.EnumType } }
-- Players it could see at the moment it lost sight: they stay marked while it
-- searches, so the tell says "it is looking for YOU".
ChamberMonsterServer._searchedPlayers = {} :: { [Player]: boolean }

local function flatDistance(a: Vector3, b: Vector3): number
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

local function getCharacterRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function hasMutation(mutationId: MutationId.EnumType): boolean
	for _, installed in MonsterRig.getInstalledMutationIds() do
		if installed == mutationId then
			return true
		end
	end
	return false
end

local function isChasing(): boolean
	return ChamberMonsterServer._alert.mode == MonsterAlertMode.Chase
end

local function currentWalkSpeed(): number
	local speed = GameConfig.Monster.WalkSpeedStuds
	if hasMutation(MutationId.RocketLegs) then
		speed *= GameConfig.Monster.RocketSpeedMultiplier
	end
	if not isChasing() then
		-- Searching, not hunting: it prowls instead of charging.
		speed *= GameConfig.Monster.PatrolSpeedMultiplier
	end
	return speed
end

local function hasGridLineOfSight(plan: ChamberPlanner.ChamberPlan, fromPosition: Vector3, toPosition: Vector3): boolean
	return ChamberNav.hasLineOfSight(
		plan.walkable,
		plan.gridCells,
		ChamberBuilder.worldToCell(plan, fromPosition),
		ChamberBuilder.worldToCell(plan, toPosition)
	)
end

--- Every active player the monster can perceive right now
--- (MonsterSenses.canSense), plus the nearest of them — the one it chases.
--- The full list drives the per-character alert attribute: anyone it can see
--- is told so, not just its current target.
local function collectSensedPlayers(
	plan: ChamberPlanner.ChamberPlan,
	fromPosition: Vector3,
	lookDirection: Vector3
): ({ Player }, Player?, BasePart?)
	local sensed: { Player } = {}
	local bestPlayer: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	for _, player in PlayerStateServer.getActivePlayers() do
		local root = getCharacterRoot(player)
		if
			root
			and MonsterSenses.canSense(
				fromPosition,
				lookDirection,
				root.Position,
				hasGridLineOfSight(plan, fromPosition, root.Position)
			)
		then
			table.insert(sensed, player)
			local distance = flatDistance(fromPosition, root.Position)
			if distance < bestDistance then
				bestDistance = distance
				bestPlayer = player
				bestRoot = root
			end
		end
	end
	return sensed, bestPlayer, bestRoot
end

-- Writes Attribute.MonsterAlert on a player's character, or clears it with
-- `mode = nil`. Only touches the instance on an actual change (a respawned
-- character counts as one), so a steady chase costs no replication.
local function publishAlert(player: Player, mode: MonsterAlertMode.EnumType?)
	local published = ChamberMonsterServer._publishedAlert[player]
	local character = player.Character

	if not mode or not character then
		if published then
			ChamberMonsterServer._publishedAlert[player] = nil
			if published.character.Parent then
				published.character:SetAttribute(Attribute.MonsterAlert, nil)
			end
		end
		return
	end

	if published then
		if published.character == character and published.mode == mode then
			return
		end
		if published.character ~= character and published.character.Parent then
			published.character:SetAttribute(Attribute.MonsterAlert, nil)
		end
	end
	character:SetAttribute(Attribute.MonsterAlert, mode)
	ChamberMonsterServer._publishedAlert[player] = { character = character, mode = mode }
end

--- Tells every client what the monster knows: an alert mode on each player it
--- can see (or is searching for), and nothing on everyone else.
local function publishAlerts(mode: MonsterAlertMode.EnumType, sensed: { Player })
	local marked: { [Player]: MonsterAlertMode.EnumType } = {}
	if mode == MonsterAlertMode.Chase then
		for _, player in sensed do
			marked[player] = MonsterAlertMode.Chase
		end
	elseif mode == MonsterAlertMode.Investigate then
		for player in ChamberMonsterServer._searchedPlayers do
			marked[player] = MonsterAlertMode.Investigate
		end
	end

	for _, player in Players:GetPlayers() do
		publishAlert(player, marked[player])
	end
end

local function clearAlerts()
	for _, player in Players:GetPlayers() do
		publishAlert(player, nil)
	end
	table.clear(ChamberMonsterServer._publishedAlert)
	table.clear(ChamberMonsterServer._searchedPlayers)
end

local function normalizeAngle(angle: number): number
	return math.atan2(math.sin(angle), math.cos(angle))
end

local function roomCenterPosition(plan: ChamberPlanner.ChamberPlan, roomId: number): Vector3
	local room = plan.rooms[roomId]
	return ChamberBuilder.cellToWorld(plan, {
		x = room.rect.x + math.floor(room.rect.w / 2),
		y = room.rect.y + math.floor(room.rect.h / 2),
	})
end

--- Rooms worth guarding: the ones whose relay is still unpressed. Once every
--- relay is down there is nothing left to guard, so it walks all the relay
--- rooms plus the exit room instead of standing still.
local function patrolRoomIds(): { number }
	local plan = ChamberMonsterServer._plan
	local handles = ChamberMonsterServer._handles
	if not plan or not handles then
		return {}
	end

	local roomIds: { number } = {}
	local seen: { [number]: boolean } = {}
	for index, relay in plan.relays do
		local handle = handles.relays[index]
		if handle and not handle.isPressed and not seen[relay.roomId] then
			seen[relay.roomId] = true
			table.insert(roomIds, relay.roomId)
		end
	end
	if #roomIds > 0 then
		return roomIds
	end

	for _, relay in plan.relays do
		if not seen[relay.roomId] then
			seen[relay.roomId] = true
			table.insert(roomIds, relay.roomId)
		end
	end
	if not seen[plan.exitRoomId] then
		table.insert(roomIds, plan.exitRoomId)
	end
	return roomIds
end

--- Picks the next patrol room: nearest one not yet visited this circuit, so
--- the walk between relays is short and the circuit still covers every room.
--- Restarts the circuit once every candidate has been visited.
local function chooseNextPatrolRoom(fromPosition: Vector3): number?
	local plan = ChamberMonsterServer._plan
	if not plan then
		return nil
	end
	local candidates = patrolRoomIds()
	if #candidates == 0 then
		return nil
	end

	local visited = ChamberMonsterServer._patrolVisitedRoomIds
	local bestRoomId: number? = nil
	local bestDistance = math.huge
	for _, roomId in candidates do
		if not visited[roomId] then
			local distance = flatDistance(fromPosition, roomCenterPosition(plan, roomId))
			if distance < bestDistance then
				bestDistance = distance
				bestRoomId = roomId
			end
		end
	end

	if not bestRoomId then
		table.clear(visited)
		bestRoomId = candidates[1]
		for _, roomId in candidates do
			local distance = flatDistance(fromPosition, roomCenterPosition(plan, roomId))
			if distance < bestDistance then
				bestDistance = distance
				bestRoomId = roomId
			end
		end
	end
	return bestRoomId
end

-- Opens every closed door the monster has reached; nowhere is safe from it.
local function openNearbyDoors(position: Vector3)
	local handles = ChamberMonsterServer._handles
	if not handles then
		return
	end
	for _, door in handles.doors do
		if not door.isOpen and flatDistance(door.part.Position, position) <= GameConfig.Monster.DoorOpenRadiusStuds then
			-- Forced: doors never jam on the monster.
			ChamberBuilder.openDoor(door, true)
		end
	end
end

local function applyContactHits(position: Vector3)
	for _, player in PlayerStateServer.getActivePlayers() do
		local root = getCharacterRoot(player)
		if root and flatDistance(position, root.Position) <= GameConfig.Monster.ContactRadiusStuds then
			PlayerStateServer.applyHit(player, HitCause.Monster, position)
		end
	end
end

-- Bomb Belly: hatch opens and a marked bomb drops at the monster's feet.
local function dropBombAsync()
	local root = MonsterRig.getRootPart()
	local markerPosition = Vector3.new(root.Position.X, 0, root.Position.Z)
	local fuseSeconds = GameConfig.BombBelly.FuseSeconds

	local payload: GameTypes.BombTelegraphType = {
		mutationId = MutationId.BombBelly,
		markerPositions = { markerPosition },
		markerRadiusStuds = GameConfig.BombBelly.MarkerRadiusStuds,
		fuseSeconds = fuseSeconds,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	}
	Network.fireAllClients(Network.RemoteEvents.MutationTelegraph, payload)

	MonsterRig.setHatchOpen(true)
	task.wait(BOMB_HATCH_SHOW_SECONDS)
	MonsterRig.setHatchOpen(false)
	task.wait(math.max(0, fuseSeconds - BOMB_HATCH_SHOW_SECONDS))

	if ChamberMonsterServer._hunting then
		for _, player in PlayerStateServer.getActivePlayers() do
			local playerRoot = getCharacterRoot(player)
			if playerRoot and flatDistance(playerRoot.Position, markerPosition) <= GameConfig.BombBelly.MarkerRadiusStuds then
				PlayerStateServer.applyHit(player, HitCause.BombBelly, markerPosition)
			end
		end
	end
end

-- Laser Eye: stop, charge, sweep a narrow telegraphed wedge across the
-- target's last position. Sampled beam angle vs player angle, arena-style.
local function fireLaserAsync(targetPosition: Vector3)
	ChamberMonsterServer._movementLocked = true
	local root = MonsterRig.getRootPart()

	MonsterRig.setEyeCharge(true)
	MonsterRig.faceAsync(targetPosition, 0.25)

	local origin = MonsterRig.getEyeOrigin()
	local direction = Vector3.new(targetPosition.X - origin.X, 0, targetPosition.Z - origin.Z)
	local centerAngle = math.atan2(direction.Z, direction.X)
	local halfWidth = math.rad(LASER_HALF_WIDTH_DEGREES)
	local startAngle = centerAngle - halfWidth
	local endAngle = centerAngle + halfWidth
	local telegraphSeconds = GameConfig.LaserEye.TelegraphSeconds
	local sweepSeconds = GameConfig.LaserEye.SweepSeconds
	local rangeStuds = GameConfig.Monster.LaserSightRangeStuds

	local payload: GameTypes.LaserTelegraphType = {
		mutationId = MutationId.LaserEye,
		origin = origin,
		startAngle = startAngle,
		endAngle = endAngle,
		telegraphSeconds = telegraphSeconds,
		sweepSeconds = sweepSeconds,
		rangeStuds = rangeStuds,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	}
	Network.fireAllClients(Network.RemoteEvents.MutationTelegraph, payload)
	task.wait(telegraphSeconds)

	local tolerance = math.rad(GameConfig.LaserEye.BeamHitToleranceDegrees)
	local sweepStart = os.clock()
	while ChamberMonsterServer._hunting do
		local elapsed = os.clock() - sweepStart
		if elapsed >= sweepSeconds then
			break
		end
		local beamAngle = startAngle + (endAngle - startAngle) * (elapsed / sweepSeconds)
		for _, player in PlayerStateServer.getActivePlayers() do
			local playerRoot = getCharacterRoot(player)
			if playerRoot then
				local offset = playerRoot.Position - origin
				local flat = Vector3.new(offset.X, 0, offset.Z)
				if flat.Magnitude <= rangeStuds then
					local playerAngle = math.atan2(flat.Z, flat.X)
					if math.abs(normalizeAngle(playerAngle - beamAngle)) <= tolerance then
						PlayerStateServer.applyHit(player, HitCause.LaserEye, origin)
					end
				end
			end
		end
		task.wait(LASER_SAMPLE_SECONDS)
	end

	MonsterRig.setEyeCharge(false)
	root.CFrame = root.CFrame -- keep facing; movement resumes from here
	ChamberMonsterServer._movementLocked = false
	ChamberMonsterServer._forceRepath = true
end

-- Rocket Legs: telegraphed straight dash down a clear lane to the target's
-- last position, wall-stun wobble afterwards.
local function dashAsync(targetPosition: Vector3)
	ChamberMonsterServer._movementLocked = true
	local root = MonsterRig.getRootPart()
	local startPosition = root.Position
	local endPosition = Vector3.new(targetPosition.X, startPosition.Y, targetPosition.Z)

	MonsterRig.setRocketFlames(true)
	MonsterRig.setCrouch(true)
	MonsterRig.faceAsync(endPosition, 0.2)

	local payload: GameTypes.DashTelegraphType = {
		mutationId = MutationId.RocketLegs,
		startPosition = startPosition,
		endPosition = endPosition,
		laneWidthStuds = GameConfig.RocketLegs.LaneWidthStuds,
		telegraphSeconds = GameConfig.RocketLegs.TelegraphSeconds,
		dashSeconds = GameConfig.RocketLegs.DashSeconds,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	}
	Network.fireAllClients(Network.RemoteEvents.MutationTelegraph, payload)
	task.wait(GameConfig.RocketLegs.TelegraphSeconds)
	MonsterRig.setCrouch(false)

	local dashSeconds = GameConfig.RocketLegs.DashSeconds
	local dashStart = os.clock()
	while ChamberMonsterServer._hunting do
		local alpha = math.min(1, (os.clock() - dashStart) / dashSeconds)
		local position = startPosition:Lerp(endPosition, alpha)
		if (endPosition - position).Magnitude > 0.05 then
			root.CFrame = CFrame.lookAt(position, endPosition)
		else
			root.CFrame = CFrame.new(position) * root.CFrame.Rotation
		end
		for _, player in PlayerStateServer.getActivePlayers() do
			local playerRoot = getCharacterRoot(player)
			if playerRoot and flatDistance(position, playerRoot.Position) <= GameConfig.RocketLegs.HitRadiusStuds then
				PlayerStateServer.applyHit(player, HitCause.RocketLegs, position)
			end
		end
		if alpha >= 1 then
			break
		end
		task.wait(DASH_SAMPLE_SECONDS)
	end

	MonsterRig.setRocketFlames(false)
	if ChamberMonsterServer._hunting then
		MonsterRig.wobbleAsync(GameConfig.RocketLegs.RecoverySeconds)
	end
	ChamberMonsterServer._movementLocked = false
	ChamberMonsterServer._forceRepath = true
end

-- Picks at most one attack per tick; the busy lock keeps a single telegraph
-- active at a time (contact damage stays live throughout). Only ever called
-- while chasing: a patrolling monster does not fire at what it cannot see.
local function tryAttacks(plan: ChamberPlanner.ChamberPlan, targetRoot: BasePart)
	if ChamberMonsterServer._attackBusy then
		return
	end
	local now = os.clock()
	local cooldowns = ChamberMonsterServer._cooldownUntil
	local root = MonsterRig.getRootPart()
	local distance = flatDistance(root.Position, targetRoot.Position)
	local sighted = hasGridLineOfSight(plan, root.Position, targetRoot.Position)

	local function runLocked(attackAsync: (Vector3) -> (), targetPosition: Vector3)
		ChamberMonsterServer._attackBusy = true
		task.spawn(function()
			local ok, err = pcall(attackAsync, targetPosition)
			if not ok then
				warn("ChamberMonsterServer attack failed:", err)
				ChamberMonsterServer._movementLocked = false
			end
			ChamberMonsterServer._attackBusy = false
		end)
	end

	if
		hasMutation(MutationId.RocketLegs)
		and now >= (cooldowns.Dash or 0)
		and sighted
		and distance >= GameConfig.Monster.DashMinRangeStuds
	then
		cooldowns.Dash = now + GameConfig.Monster.DashCooldownSeconds
		runLocked(dashAsync, targetRoot.Position)
	elseif
		hasMutation(MutationId.LaserEye)
		and now >= (cooldowns.Laser or 0)
		and sighted
		and distance <= GameConfig.Monster.LaserSightRangeStuds
	then
		cooldowns.Laser = now + GameConfig.Monster.LaserCooldownSeconds
		runLocked(fireLaserAsync, targetRoot.Position)
	elseif hasMutation(MutationId.BombBelly) and now >= (cooldowns.Bomb or 0) then
		cooldowns.Bomb = now + GameConfig.Monster.BombIntervalSeconds
		runLocked(dropBombAsync, targetRoot.Position)
	end
end

--- Place the dormant monster in the chamber's farthest (exit) room, facing
--- the entrance. Inert until release().
function ChamberMonsterServer.placeDormant(plan: ChamberPlanner.ChamberPlan, handles: ChamberBuilder.ChamberHandles)
	ChamberMonsterServer._plan = plan
	ChamberMonsterServer._handles = handles
	ChamberMonsterServer._hunting = false
	ChamberMonsterServer._movementLocked = false
	ChamberMonsterServer._attackBusy = false
	ChamberMonsterServer._forceRepath = false
	ChamberMonsterServer._cooldownUntil = {}
	ChamberMonsterServer._alert = MonsterSenses.newState()
	ChamberMonsterServer._goalPosition = nil
	ChamberMonsterServer._lastKnownPosition = nil
	ChamberMonsterServer._patrolRoomId = nil
	ChamberMonsterServer._patrolVisitedRoomIds = {}
	ChamberMonsterServer._scanUntilClock = 0
	clearAlerts()

	local exitRoom = plan.rooms[plan.exitRoomId]
	local centerCell = {
		x = exitRoom.rect.x + math.floor(exitRoom.rect.w / 2),
		y = exitRoom.rect.y + math.floor(exitRoom.rect.h / 2),
	}
	local standPosition = ChamberBuilder.cellToWorld(plan, centerCell)
	local entranceRoom = plan.rooms[plan.entranceRoomId]
	local entranceCell = {
		x = entranceRoom.rect.x + math.floor(entranceRoom.rect.w / 2),
		y = entranceRoom.rect.y + math.floor(entranceRoom.rect.h / 2),
	}
	local facePosition = ChamberBuilder.cellToWorld(plan, entranceCell)

	MonsterRig.getRootPart().CFrame = CFrame.lookAt(standPosition, Vector3.new(facePosition.X, 0, facePosition.Z))
end

-- Turns in place at a patrol stop. Facing gates sight, so the scan beat is
-- what lets it catch someone crossing behind it.
local function stepScan(deltaSeconds: number)
	ChamberMonsterServer._yaw = normalizeAngle(
		ChamberMonsterServer._yaw + math.rad(GameConfig.Monster.PatrolScanDegreesPerSecond) * deltaSeconds
	)
	local root = MonsterRig.getRootPart()
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, ChamberMonsterServer._yaw, 0)
end

-- Per-frame glide along the smoothed path: the position tracks the path
-- exactly (no wall clipping) while the heading lerps toward the walk
-- direction at TurnSpeed, so corners read as turns instead of snaps.
local function stepMovement(deltaSeconds: number)
	if ChamberMonsterServer._movementLocked then
		return
	end
	if os.clock() < ChamberMonsterServer._scanUntilClock then
		stepScan(deltaSeconds)
		return
	end
	local plan = ChamberMonsterServer._plan
	if not plan or ChamberMonsterServer._pathIndex > #ChamberMonsterServer._path then
		return
	end

	local root = MonsterRig.getRootPart()
	local position = root.Position
	local waypoint = ChamberBuilder.cellToWorld(plan, ChamberMonsterServer._path[ChamberMonsterServer._pathIndex])
	local toWaypoint = Vector3.new(waypoint.X - position.X, 0, waypoint.Z - position.Z)
	if toWaypoint.Magnitude <= WAYPOINT_REACHED_STUDS then
		ChamberMonsterServer._pathIndex += 1
		return
	end

	local direction = toWaypoint.Unit
	local step = math.min(toWaypoint.Magnitude, currentWalkSpeed() * deltaSeconds)
	local nextPosition = position + direction * step

	local desiredYaw = math.atan2(-direction.X, -direction.Z)
	local turnStep = math.rad(GameConfig.Monster.TurnSpeedDegreesPerSecond) * deltaSeconds
	local yawDelta = normalizeAngle(desiredYaw - ChamberMonsterServer._yaw)
	ChamberMonsterServer._yaw = normalizeAngle(
		ChamberMonsterServer._yaw + math.clamp(yawDelta, -turnStep, turnStep)
	)

	root.CFrame = CFrame.new(nextPosition) * CFrame.Angles(0, ChamberMonsterServer._yaw, 0)
end

-- Rebuilds the BFS path toward `goalPosition` and string-pulls it.
local function repathTo(plan: ChamberPlanner.ChamberPlan, fromPosition: Vector3, goalPosition: Vector3): boolean
	local rawPath = ChamberNav.findPath(
		plan.walkable,
		plan.gridCells,
		ChamberBuilder.worldToCell(plan, fromPosition),
		ChamberBuilder.worldToCell(plan, goalPosition)
	)
	if not rawPath then
		return false
	end
	ChamberMonsterServer._path = ChamberNav.smoothPath(plan.walkable, plan.gridCells, rawPath)
	ChamberMonsterServer._pathIndex = math.min(2, #ChamberMonsterServer._path)
	return true
end

--- Begin the hunt: a think loop runs perception, the alert state machine,
--- goals, and attacks at TICK_SECONDS while a Heartbeat connection glides
--- the rig every frame. It starts on patrol — nobody has been seen yet.
function ChamberMonsterServer.release()
	local plan = assert(ChamberMonsterServer._plan, "ChamberMonsterServer.release() without placeDormant()")
	if ChamberMonsterServer._hunting then
		return
	end
	ChamberMonsterServer._hunting = true
	ChamberMonsterServer._path = {}
	ChamberMonsterServer._pathIndex = 1
	ChamberMonsterServer._alert = MonsterSenses.newState()
	ChamberMonsterServer._goalPosition = nil
	ChamberMonsterServer._lastKnownPosition = nil
	ChamberMonsterServer._patrolRoomId = nil
	ChamberMonsterServer._patrolVisitedRoomIds = {}
	ChamberMonsterServer._scanUntilClock = 0
	clearAlerts()

	-- Start the heading from wherever the dormant pose was facing.
	local look = MonsterRig.getRootPart().CFrame.LookVector
	ChamberMonsterServer._yaw = math.atan2(-look.X, -look.Z)

	ChamberMonsterServer._heartbeat = RunService.Heartbeat:Connect(stepMovement)

	task.spawn(function()
		local lastRepathClock = 0
		local lastTickClock = os.clock()

		while ChamberMonsterServer._hunting and #Players:GetPlayers() > 0 do
			local now = os.clock()
			local deltaSeconds = now - lastTickClock
			lastTickClock = now

			local root = MonsterRig.getRootPart()
			local position = root.Position
			local previousMode = ChamberMonsterServer._alert.mode

			-- 1. Perceive. Only what it can actually sense counts as a target.
			local sensedPlayers, targetPlayer, targetRoot =
				collectSensedPlayers(plan, position, root.CFrame.LookVector)
			if targetRoot then
				ChamberMonsterServer._lastKnownPosition = targetRoot.Position
			end
			if #sensedPlayers > 0 then
				-- Remember who it had eyes on, so the search tell can name them
				-- after sight is lost.
				table.clear(ChamberMonsterServer._searchedPlayers)
				for _, player in sensedPlayers do
					ChamberMonsterServer._searchedPlayers[player] = true
				end
			end

			-- 2. Advance the alert state machine.
			local lastKnown = ChamberMonsterServer._lastKnownPosition
			local reachedLastKnown = lastKnown ~= nil
				and flatDistance(position, lastKnown) <= GameConfig.Monster.PatrolArriveRadiusStuds
			ChamberMonsterServer._alert = MonsterSenses.step(
				ChamberMonsterServer._alert,
				deltaSeconds,
				targetRoot ~= nil,
				reachedLastKnown
			)
			local mode = ChamberMonsterServer._alert.mode
			if mode ~= previousMode then
				ChamberMonsterServer._forceRepath = true
				ChamberMonsterServer._scanUntilClock = 0
				if mode == MonsterAlertMode.Patrol then
					-- Give up here: one last sweep of the cone before walking
					-- off, so hugging a corner five studs away is not a free
					-- escape, then pick the nearest room worth guarding.
					ChamberMonsterServer._lastKnownPosition = nil
					ChamberMonsterServer._patrolRoomId = nil
					table.clear(ChamberMonsterServer._searchedPlayers)
					ChamberMonsterServer._path = {}
					ChamberMonsterServer._pathIndex = 1
					if previousMode == MonsterAlertMode.Investigate then
						ChamberMonsterServer._scanUntilClock = now + GameConfig.Monster.PatrolPauseSeconds
					end
				end
			end

			-- 3. Decide where it is walking.
			local goalPosition: Vector3? = nil
			if mode == MonsterAlertMode.Chase and targetRoot then
				goalPosition = targetRoot.Position
			elseif mode == MonsterAlertMode.Investigate then
				goalPosition = ChamberMonsterServer._lastKnownPosition
			elseif mode == MonsterAlertMode.Patrol and now >= ChamberMonsterServer._scanUntilClock then
				local patrolRoomId = ChamberMonsterServer._patrolRoomId
				if patrolRoomId and flatDistance(position, roomCenterPosition(plan, patrolRoomId))
					<= GameConfig.Monster.PatrolArriveRadiusStuds
				then
					-- Arrived: mark the room swept, stop and scan, then move on.
					ChamberMonsterServer._patrolVisitedRoomIds[patrolRoomId] = true
					ChamberMonsterServer._patrolRoomId = nil
					ChamberMonsterServer._path = {}
					ChamberMonsterServer._pathIndex = 1
					ChamberMonsterServer._scanUntilClock = now + GameConfig.Monster.PatrolPauseSeconds
					patrolRoomId = nil
				end
				if not patrolRoomId then
					patrolRoomId = chooseNextPatrolRoom(position)
					ChamberMonsterServer._patrolRoomId = patrolRoomId
					ChamberMonsterServer._forceRepath = true
				end
				if patrolRoomId then
					goalPosition = roomCenterPosition(plan, patrolRoomId)
				end
			end

			-- 4. Repath on the interval, on a forced repath, or on a new goal.
			if goalPosition then
				local previousGoal = ChamberMonsterServer._goalPosition
				local goalMoved = previousGoal == nil
					or flatDistance(previousGoal, goalPosition) > GameConfig.Monster.PatrolArriveRadiusStuds
				if
					ChamberMonsterServer._forceRepath
					or goalMoved
					or now - lastRepathClock >= GameConfig.Monster.RepathSeconds
				then
					lastRepathClock = now
					ChamberMonsterServer._forceRepath = false
					if repathTo(plan, position, goalPosition) then
						ChamberMonsterServer._goalPosition = goalPosition
					elseif mode == MonsterAlertMode.Patrol then
						-- Unreachable patrol room: mark it swept and try another.
						local patrolRoomId = ChamberMonsterServer._patrolRoomId
						if patrolRoomId then
							ChamberMonsterServer._patrolVisitedRoomIds[patrolRoomId] = true
						end
						ChamberMonsterServer._patrolRoomId = nil
					end
				end
			end

			-- 5. Tell the clients what it knows (AlertEyeClient draws the eye).
			publishAlerts(mode, sensedPlayers)

			-- 6. Act. Attacks are for the chase only; contact and doors are always live.
			if mode == MonsterAlertMode.Chase and targetPlayer and targetRoot then
				tryAttacks(plan, targetRoot)
			end
			if not ChamberMonsterServer._movementLocked then
				openNearbyDoors(position)
			end
			applyContactHits(position)

			task.wait(TICK_SECONDS)
		end
	end)
end

--- The monster's current alert mode (Patrol / Investigate / Chase).
function ChamberMonsterServer.getAlertMode(): MonsterAlertMode.EnumType
	return ChamberMonsterServer._alert.mode
end

--- End the hunt and restore rig visuals; the rig itself stays wherever the
--- run flow moves it next (next chamber or result containment).
function ChamberMonsterServer.stop()
	ChamberMonsterServer._hunting = false
	ChamberMonsterServer._movementLocked = false
	ChamberMonsterServer._attackBusy = false
	if ChamberMonsterServer._heartbeat then
		ChamberMonsterServer._heartbeat:Disconnect()
		ChamberMonsterServer._heartbeat = nil
	end
	ChamberMonsterServer._path = {}
	ChamberMonsterServer._pathIndex = 1
	ChamberMonsterServer._plan = nil
	ChamberMonsterServer._handles = nil
	ChamberMonsterServer._alert = MonsterSenses.newState()
	ChamberMonsterServer._goalPosition = nil
	ChamberMonsterServer._lastKnownPosition = nil
	ChamberMonsterServer._patrolRoomId = nil
	ChamberMonsterServer._patrolVisitedRoomIds = {}
	ChamberMonsterServer._scanUntilClock = 0
	clearAlerts()
	MonsterRig.setEyeCharge(false)
	MonsterRig.setRocketFlames(false)
	MonsterRig.setHatchOpen(false)
end

return ChamberMonsterServer
