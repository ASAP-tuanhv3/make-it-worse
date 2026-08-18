--!strict

--[[
	The monster's chamber brain (design/gdd/monster-in-chamber.md, ADR-004).

	Dormant until release(): then a single ~10 Hz server loop hunts the
	nearest active player using ChamberNav BFS paths over the chamber plan's
	walkable grid, gliding the anchored MonsterRig root along waypoints.
	While hunting it:
	  - slides any closed door open as it approaches (the lab obeys it)
	  - applies contact hits through PlayerStateServer (protection window
	    bounds damage; captured players are never targeted or hit)
	  - fires simplified chamber-native mutation attacks (laser wedge sweep,
	    rocket dash lane, bomb marker) through the existing MutationTelegraph
	    payloads so AttackVisualsClient renders them unchanged; an attack
	    lock keeps one telegraph active at a time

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
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local Network = require(ReplicatedStorage.Source.Network)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)

local TICK_SECONDS = 0.1 -- think loop: targeting, repath, attacks, doors, contact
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

local function nearestActivePlayer(fromPosition: Vector3): (Player?, BasePart?)
	local bestPlayer: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	for _, player in PlayerStateServer.getActivePlayers() do
		local root = getCharacterRoot(player)
		if root then
			local distance = flatDistance(fromPosition, root.Position)
			if distance < bestDistance then
				bestDistance = distance
				bestPlayer = player
				bestRoot = root
			end
		end
	end
	return bestPlayer, bestRoot
end

local function hasMutation(mutationId: MutationId.EnumType): boolean
	for _, installed in MonsterRig.getInstalledMutationIds() do
		if installed == mutationId then
			return true
		end
	end
	return false
end

local function currentWalkSpeed(): number
	local speed = GameConfig.Monster.WalkSpeedStuds
	if hasMutation(MutationId.RocketLegs) then
		speed *= GameConfig.Monster.RocketSpeedMultiplier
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

local function normalizeAngle(angle: number): number
	return math.atan2(math.sin(angle), math.cos(angle))
end

-- Opens every closed door the monster has reached; nowhere is safe from it.
local function openNearbyDoors(position: Vector3)
	local handles = ChamberMonsterServer._handles
	if not handles then
		return
	end
	for _, door in handles.doors do
		if not door.isOpen and flatDistance(door.part.Position, position) <= GameConfig.Monster.DoorOpenRadiusStuds then
			ChamberBuilder.openDoor(door)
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
-- active at a time (contact damage stays live throughout).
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

-- Per-frame glide along the smoothed path: the position tracks the path
-- exactly (no wall clipping) while the heading lerps toward the walk
-- direction at TurnSpeed, so corners read as turns instead of snaps.
local function stepMovement(deltaSeconds: number)
	if ChamberMonsterServer._movementLocked then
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

--- Begin the hunt: a think loop targets/repaths/attacks at TICK_SECONDS and
--- a Heartbeat connection glides the rig every frame.
function ChamberMonsterServer.release()
	local plan = assert(ChamberMonsterServer._plan, "ChamberMonsterServer.release() without placeDormant()")
	if ChamberMonsterServer._hunting then
		return
	end
	ChamberMonsterServer._hunting = true
	ChamberMonsterServer._path = {}
	ChamberMonsterServer._pathIndex = 1

	-- Start the heading from wherever the dormant pose was facing.
	local look = MonsterRig.getRootPart().CFrame.LookVector
	ChamberMonsterServer._yaw = math.atan2(-look.X, -look.Z)

	ChamberMonsterServer._heartbeat = RunService.Heartbeat:Connect(stepMovement)

	task.spawn(function()
		local lastRepathClock = 0

		while ChamberMonsterServer._hunting and #Players:GetPlayers() > 0 do
			local root = MonsterRig.getRootPart()
			local targetPlayer, targetRoot = nearestActivePlayer(root.Position)

			if targetPlayer and targetRoot then
				if os.clock() - lastRepathClock >= GameConfig.Monster.RepathSeconds or ChamberMonsterServer._forceRepath then
					lastRepathClock = os.clock()
					ChamberMonsterServer._forceRepath = false
					local rawPath = ChamberNav.findPath(
						plan.walkable,
						plan.gridCells,
						ChamberBuilder.worldToCell(plan, root.Position),
						ChamberBuilder.worldToCell(plan, targetRoot.Position)
					)
					if rawPath then
						ChamberMonsterServer._path = ChamberNav.smoothPath(plan.walkable, plan.gridCells, rawPath)
						ChamberMonsterServer._pathIndex = math.min(2, #ChamberMonsterServer._path)
					end
				end

				tryAttacks(plan, targetRoot)
			end

			if not ChamberMonsterServer._movementLocked then
				openNearbyDoors(root.Position)
			end
			applyContactHits(root.Position)

			task.wait(TICK_SECONDS)
		end
	end)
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
	MonsterRig.setEyeCharge(false)
	MonsterRig.setRocketFlames(false)
	MonsterRig.setHatchOpen(false)
end

return ChamberMonsterServer
