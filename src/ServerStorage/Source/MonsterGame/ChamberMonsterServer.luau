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
	Tar Glands spits sprint-locking floor patches (TarPatchServer) and Iron Lung
	screams the instant it acquires a target — draining breath and slamming the
	doors around it (IronLungRules) — instead of costing Integrity.

	Relay Hunger lets it undo the group's work: standing unwatched at a relay they
	already pressed, it drains the relay back to red (RelayHungerRules) and fires
	`relayDrained` for ChamberServer to do the bookkeeping. Third Eye adds a
	second, detached senser (ThirdEyeRig) patrolling a different room — whatever
	the eye perceives, this body chases.

	Passive mutations change the hunt itself rather than firing anything:
	Overclocked Legs makes the chase faster than a sprint but forces a
	standing vent when its heat budget runs out (OverclockRules); Static Hide
	is rendered entirely client-side and needs nothing here.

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
local MonsterSpeedRules = require(ReplicatedStorage.Source.MonsterGame.MonsterSpeedRules)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local IronLungRules = require(ReplicatedStorage.Source.MonsterGame.IronLungRules)
local OverclockRules = require(ReplicatedStorage.Source.MonsterGame.OverclockRules)
local RelayHungerRules = require(ReplicatedStorage.Source.MonsterGame.RelayHungerRules)
local Signal = require(ReplicatedStorage.Source.Signal)
local Network = require(ReplicatedStorage.Source.Network)
local SoundManager = require(ReplicatedStorage.Source.SoundManager)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local SoundName = require(ReplicatedStorage.Source.SharedConstants.SoundName)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local ChamberLockerServer = require(ServerStorage.Source.MonsterGame.ChamberLockerServer)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)
local TarPatchServer = require(ServerStorage.Source.MonsterGame.TarPatchServer)
local ThirdEyeRig = require(ServerStorage.Source.MonsterGame.ThirdEyeRig)

local TICK_SECONDS = 0.1 -- think loop: perception, repath, attacks, doors, contact
local WAYPOINT_REACHED_STUDS = 1
local LASER_HALF_WIDTH_DEGREES = 14
local LASER_SAMPLE_SECONDS = 0.05
local DASH_SAMPLE_SECONDS = 0.03
local BOMB_HATCH_SHOW_SECONDS = 0.5
local TAR_FLOOR_OFFSET_STUDS = 0.2 -- patches sit just above the floor plane
local IRON_LUNG_FLARE_SECONDS = 0.8 -- how long the throat sac stays lit after a scream
local EYE_WAYPOINT_REACHED_STUDS = 2 -- tighter than the eye's room arrival radius
local TAR_RANDOM = Random.new() -- which players get tarred; unseeded so runs never repeat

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
-- Looped breathing parented to the rig for the length of a hunt, so the
-- monster is audible through walls before it is visible. Owned here because
-- release()/stop() bracket the hunt exactly.
ChamberMonsterServer._breathSound = nil :: Sound?

-- Relay Hunger's drain (RelayHungerRules) fires this with the RelayHandle it
-- finished draining. ChamberServer owns the tally and the un-press, so the brain
-- never edits relay progress itself.
ChamberMonsterServer.relayDrained = Signal.new() :: Signal.ClassType
ChamberMonsterServer._relayHunger = RelayHungerRules.newState()
ChamberMonsterServer._drainingRelayIndex = nil :: number?

-- Third Eye's own patrol: its route is independent of the body's.
ChamberMonsterServer._eyePath = {} :: { ChamberNav.Cell }
ChamberMonsterServer._eyePathIndex = 1
ChamberMonsterServer._eyeRoomId = nil :: number?
ChamberMonsterServer._eyeRepathClock = 0

-- Overclocked Legs' chase-and-vent cycle (OverclockRules). Inert unless that
-- mutation is installed; while venting the monster neither moves nor attacks.
ChamberMonsterServer._overclock = OverclockRules.newState()

-- Alert state (MonsterSenses) and the goal that follows from it.
ChamberMonsterServer._alert = MonsterSenses.newState()
ChamberMonsterServer._goalPosition = nil :: Vector3?
ChamberMonsterServer._lastKnownPosition = nil :: Vector3?
-- True while it is crossing the map to answer a relay hold. Cleared the
-- moment the call ends (arrival, window closing, or first sighting), which
-- the think loop does off the alert mode.
ChamberMonsterServer._isRushing = false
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

local function isVenting(): boolean
	return ChamberMonsterServer._overclock.isVenting
end

-- Precedence between vent / chase / rush / prowl lives in MonsterSpeedRules,
-- which is pure and unit-tested; this only gathers the state it asks about.
local function currentWalkSpeed(): number
	return MonsterSpeedRules.compute({
		isVenting = isVenting(),
		isChasing = isChasing(),
		isRushingCall = ChamberMonsterServer._isRushing,
		hasRocketLegs = hasMutation(MutationId.RocketLegs),
		hasOverclockedLegs = hasMutation(MutationId.OverclockedLegs),
	})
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
-- Everyone this senser perceives right now, plus the nearest of them.
-- `senseConfig` is whose eyes are asking: nil for the body (GameConfig.Monster),
-- GameConfig.ThirdEye for the detached eye.
local function collectSensedPlayers(
	plan: ChamberPlanner.ChamberPlan,
	fromPosition: Vector3,
	lookDirection: Vector3,
	senseConfig: MonsterSenses.SenseConfigType?
): ({ Player }, Player?, BasePart?)
	local sensed: { Player } = {}
	local bestPlayer: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	for _, player in PlayerStateServer.getActivePlayers() do
		local root = getCharacterRoot(player)
		-- Concealed in a locker: invisible to the body AND to the Third Eye,
		-- which reaches this same loop with its own senseConfig (ADR-006).
		if PlayerStateServer.isHidden(player) then
			root = nil
		end
		if
			root
			and MonsterSenses.canSense(
				fromPosition,
				lookDirection,
				root.Position,
				hasGridLineOfSight(plan, fromPosition, root.Position),
				senseConfig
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

--- How many relays are green, and how many the chamber has.
local function countPressedRelays(): (number, number)
	local handles = ChamberMonsterServer._handles
	if not handles then
		return 0, 0
	end
	local pressed = 0
	for _, relay in handles.relays do
		if relay.isPressed then
			pressed += 1
		end
	end
	return pressed, #handles.relays
end

--- Relay Hunger: may it undo anything at all right now?
local function canDrainRelays(): boolean
	if not hasMutation(MutationId.RelayHunger) then
		return false
	end
	local pressed, total = countPressedRelays()
	return RelayHungerRules.canDrain(ChamberMonsterServer._relayHunger, pressed, total)
end

--- The nearest pressed relay, and its index. Used both as a patrol goal and as
--- the "is it standing at one" test (with a radius).
local function findNearestPressedRelay(fromPosition: Vector3): (number?, Vector3?)
	local handles = ChamberMonsterServer._handles
	if not handles then
		return nil, nil
	end

	local bestIndex: number? = nil
	local bestPosition: Vector3? = nil
	local bestDistance = math.huge
	for index, relay in handles.relays do
		if relay.isPressed then
			local relayPosition = relay.button.Position
			local distance = flatDistance(fromPosition, relayPosition)
			if distance < bestDistance then
				bestDistance = distance
				bestIndex = index
				bestPosition = relayPosition
			end
		end
	end
	return bestIndex, bestPosition
end

--- Any player with grid line of sight to `position` is watching. Distance is
--- deliberately not part of this: if you can see it down a corridor, your work
--- is safe, which is what makes "keep an eye on it" a real counterplay.
local function isWatchedByAnyPlayer(plan: ChamberPlanner.ChamberPlan, position: Vector3): boolean
	for _, player in PlayerStateServer.getActivePlayers() do
		local root = getCharacterRoot(player)
		if root and hasGridLineOfSight(plan, position, root.Position) then
			return true
		end
	end
	return false
end

--- Moves the amber warning light to whichever relay is being drained (nil for
--- none), so the tell always matches the state exactly.
local function setDrainWarning(relayIndex: number?)
	if ChamberMonsterServer._drainingRelayIndex == relayIndex then
		return
	end

	local handles = ChamberMonsterServer._handles
	local previousIndex = ChamberMonsterServer._drainingRelayIndex
	ChamberMonsterServer._drainingRelayIndex = relayIndex
	if not handles then
		return
	end

	if previousIndex then
		local previous = handles.relays[previousIndex]
		if previous then
			ChamberBuilder.setRelayDraining(previous, false)
		end
	end
	if relayIndex then
		local relay = handles.relays[relayIndex]
		if relay then
			ChamberBuilder.setRelayDraining(relay, true)
		end
	end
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

--- Third Eye: a room for the eye to watch that the body is not already heading
--- for — the farthest such room, so the pair covers the chamber between them.
--- Falls back to sharing the body's room when that is all there is.
local function chooseEyeRoom(): number?
	local plan = ChamberMonsterServer._plan
	if not plan then
		return nil
	end
	local candidates = patrolRoomIds()
	if #candidates == 0 then
		return nil
	end

	local bodyPosition = MonsterRig.getPosition()
	local bodyRoomId = ChamberMonsterServer._patrolRoomId
	local bestRoomId: number? = nil
	local bestDistance = -1
	for _, roomId in candidates do
		if roomId ~= bodyRoomId then
			local distance = flatDistance(bodyPosition, roomCenterPosition(plan, roomId))
			if distance > bestDistance then
				bestDistance = distance
				bestRoomId = roomId
			end
		end
	end
	return bestRoomId or candidates[1]
end

-- Rebuilds the eye's own BFS path. Same grid as the body, so the eye can only
-- go where a walker could — its line of sight obeys the same walls.
local function repathEye(plan: ChamberPlanner.ChamberPlan, fromPosition: Vector3, goalPosition: Vector3): boolean
	local rawPath = ChamberNav.findPath(
		plan.walkable,
		plan.gridCells,
		ChamberBuilder.worldToCell(plan, fromPosition),
		ChamberBuilder.worldToCell(plan, goalPosition)
	)
	if not rawPath then
		return false
	end
	ChamberMonsterServer._eyePath = ChamberNav.smoothPath(plan.walkable, plan.gridCells, rawPath)
	ChamberMonsterServer._eyePathIndex = math.min(2, #ChamberMonsterServer._eyePath)
	return true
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

-- Tar Glands: the glands swell, then a patch lands on the floor each of up to
-- PatchCount players is standing on. Patches cost no Integrity; they take
-- sprint (TarRules, applied client-side). Placement never follows a player.
local function dropTarAsync()
	local config = GameConfig.TarGlands

	MonsterRig.setTarGlandsSwollen(true)
	task.wait(config.AnticipationSeconds)
	MonsterRig.setTarGlandsSwollen(false)

	if not ChamberMonsterServer._hunting then
		return
	end

	local floorY = MonsterRig.getRootPart().Position.Y + TAR_FLOOR_OFFSET_STUDS
	local activePlayers = PlayerStateServer.getActivePlayers()
	local patchCount = if #activePlayers <= 1 then config.SoloPatchCount else config.GroupPatchCount

	-- Shuffled so a two-patch drop does not always pick the same two players.
	local candidates = table.clone(activePlayers)
	for index = #candidates, 2, -1 do
		local swapIndex = TAR_RANDOM:NextInteger(1, index)
		candidates[index], candidates[swapIndex] = candidates[swapIndex], candidates[index]
	end

	local placed: { Vector3 } = {}
	for _, player in candidates do
		if #placed >= patchCount then
			break
		end
		local playerRoot = getCharacterRoot(player)
		if playerRoot then
			local position = Vector3.new(playerRoot.Position.X, floorY, playerRoot.Position.Z)
			-- Keep pools apart so the way out of one stays readable.
			local isTooClose = false
			for _, existing in placed do
				if flatDistance(existing, position) < config.PatchMinSeparationStuds then
					isTooClose = true
					break
				end
			end
			if not isTooClose then
				table.insert(placed, position)
				TarPatchServer.spawn(position)
			end
		end
	end
end

-- Iron Lung: acquiring a target IS the attack. Nothing to dodge — the group
-- loses breath (each client drains its own bar from the remote) and every open
-- door nearby slams, except any a player is standing in. Never yields, so it
-- can fire straight from the alert transition without holding the attack lock.
local function scream(position: Vector3)
	Network.fireAllClients(Network.RemoteEvents.MonsterScream, {
		mutationId = MutationId.IronLung,
		originPosition = position,
		radiusStuds = GameConfig.IronLung.ScreamRadiusStuds,
		drainFraction = GameConfig.IronLung.StaminaDrainFraction,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	} :: GameTypes.ScreamType)

	MonsterRig.setLungFlare(true)
	task.delay(IRON_LUNG_FLARE_SECONDS, function()
		MonsterRig.setLungFlare(false)
	end)

	local handles = ChamberMonsterServer._handles
	if not handles then
		return
	end

	local playerPositions: { Vector3 } = {}
	for _, player in PlayerStateServer.getActivePlayers() do
		local playerRoot = getCharacterRoot(player)
		if playerRoot then
			table.insert(playerPositions, playerRoot.Position)
		end
	end

	for _, door in handles.doors do
		local isClosed = door.openProgress <= 0
		if IronLungRules.shouldSlamDoor(door.part.Position, position, isClosed, playerPositions) then
			ChamberBuilder.slamDoor(door)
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
	if ChamberMonsterServer._attackBusy or isVenting() then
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
	elseif
		hasMutation(MutationId.TarGlands)
		and now >= (cooldowns.Tar or 0)
		and sighted
		and distance <= GameConfig.Monster.TarRangeStuds
	then
		cooldowns.Tar = now + GameConfig.Monster.TarIntervalSeconds
		runLocked(dropTarAsync, targetRoot.Position)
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
	ChamberMonsterServer._overclock = OverclockRules.newState()
	-- Relay Hunger's drain cap is per chamber; both entry points into a chamber
	-- (placeDormant, release) reset it.
	ChamberMonsterServer._relayHunger = RelayHungerRules.newState()
	ChamberMonsterServer._drainingRelayIndex = nil
	ChamberMonsterServer._eyeRoomId = nil
	ChamberMonsterServer._eyePath = {}
	ChamberMonsterServer._eyePathIndex = 1
	ThirdEyeRig.destroy()
	MonsterRig.setVenting(false)
	MonsterRig.setTarGlandsSwollen(false)
	MonsterRig.setLungFlare(false)
	TarPatchServer.clear()
	ChamberMonsterServer._alert = MonsterSenses.newState()
	ChamberMonsterServer._goalPosition = nil
	ChamberMonsterServer._lastKnownPosition = nil
	ChamberMonsterServer._isRushing = false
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

-- Third Eye: glide the detached eye along its own path. Deliberately outside the
-- body's movement lock — the eye keeps watching while the body is mid-attack or
-- venting, which is the whole point of having it.
local function stepEye(deltaSeconds: number)
	local plan = ChamberMonsterServer._plan
	if not plan or not ThirdEyeRig.isBuilt() then
		return
	end

	local path = ChamberMonsterServer._eyePath
	if ChamberMonsterServer._eyePathIndex > #path then
		return
	end

	local waypoint = ChamberBuilder.cellToWorld(plan, path[ChamberMonsterServer._eyePathIndex])
	if ThirdEyeRig.stepTowards(waypoint, deltaSeconds) <= EYE_WAYPOINT_REACHED_STUDS then
		ChamberMonsterServer._eyePathIndex += 1
	end
end

-- Per-frame glide along the smoothed path: the position tracks the path
-- exactly (no wall clipping) while the heading lerps toward the walk
-- direction at TurnSpeed, so corners read as turns instead of snaps.
local function stepMovement(deltaSeconds: number)
	if ChamberMonsterServer._movementLocked then
		return
	end
	if isVenting() then
		-- Venting is a full stop: it does not even turn while it cools, so the
		-- window is unmistakable from any angle.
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
	ChamberMonsterServer._breathSound = SoundManager:PlayLocalLoop(SoundName.MonsterBreathLoop, MonsterRig.getRootPart())
	ChamberMonsterServer._path = {}
	ChamberMonsterServer._pathIndex = 1
	ChamberMonsterServer._overclock = OverclockRules.newState()
	-- Relay Hunger's drain cap is per chamber; both entry points into a chamber
	-- (placeDormant, release) reset it.
	ChamberMonsterServer._relayHunger = RelayHungerRules.newState()
	ChamberMonsterServer._drainingRelayIndex = nil
	ChamberMonsterServer._eyeRoomId = nil
	ChamberMonsterServer._eyePath = {}
	ChamberMonsterServer._eyePathIndex = 1
	ThirdEyeRig.destroy()
	MonsterRig.setVenting(false)
	MonsterRig.setTarGlandsSwollen(false)
	MonsterRig.setLungFlare(false)
	TarPatchServer.clear()
	ChamberMonsterServer._alert = MonsterSenses.newState()
	ChamberMonsterServer._goalPosition = nil
	ChamberMonsterServer._lastKnownPosition = nil
	ChamberMonsterServer._isRushing = false
	ChamberMonsterServer._patrolRoomId = nil
	ChamberMonsterServer._patrolVisitedRoomIds = {}
	ChamberMonsterServer._scanUntilClock = 0
	clearAlerts()

	-- Start the heading from wherever the dormant pose was facing.
	local look = MonsterRig.getRootPart().CFrame.LookVector
	ChamberMonsterServer._yaw = math.atan2(-look.X, -look.Z)

	-- Third Eye: it detaches from the body at wake and flies off to whichever
	-- room the body is not covering, so players see where it came from.
	if hasMutation(MutationId.ThirdEye) then
		ThirdEyeRig.build(MonsterRig.getPosition(), look)
	end

	ChamberMonsterServer._heartbeat = RunService.Heartbeat:Connect(function(deltaSeconds: number)
		-- The eye first: it must keep moving even on the frames the body is
		-- locked (attacking) or frozen (venting).
		stepEye(deltaSeconds)
		stepMovement(deltaSeconds)
	end)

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

			-- 1b. Third Eye: whatever the detached eye perceives, this body
			-- chases. The eye never chases itself — it only reports.
			if ThirdEyeRig.isBuilt() then
				local eyePosition = ThirdEyeRig.getPosition()
				if eyePosition then
					local eyeSensed, eyePlayer, eyeRoot = collectSensedPlayers(
						plan,
						eyePosition,
						ThirdEyeRig.getLookDirection(),
						GameConfig.ThirdEye
					)
					ThirdEyeRig.setAlerted(#eyeSensed > 0)

					if eyeRoot then
						ChamberMonsterServer._lastKnownPosition = eyeRoot.Position
						-- The body's own eyes win when it has someone; otherwise
						-- it takes the eye's target and comes running blind.
						if not targetRoot then
							targetPlayer = eyePlayer
							targetRoot = eyeRoot
						end
						for _, player in eyeSensed do
							if table.find(sensedPlayers, player) == nil then
								table.insert(sensedPlayers, player)
							end
						end
					end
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
			-- The rush lasts exactly as long as the call does: it ends on
			-- arrival, on the window closing, and on it actually seeing
			-- somebody. The rush closes distance; the chase does the hunting.
			if mode ~= MonsterAlertMode.Investigate then
				ChamberMonsterServer._isRushing = false
			end
			if mode ~= previousMode then
				ChamberMonsterServer._forceRepath = true
				ChamberMonsterServer._scanUntilClock = 0
				-- One stinger per transition, positional so distance and walls
				-- tell you how much trouble you are in.
				if mode == MonsterAlertMode.Chase then
					SoundManager:PlayLocalSound(SoundName.MonsterChase, root)
					-- Iron Lung screams on acquiring a target, on its own
					-- cooldown so a monster losing and re-finding you across a
					-- doorway cannot scream every other second.
					if hasMutation(MutationId.IronLung) and now >= (ChamberMonsterServer._cooldownUntil.Scream or 0) then
						ChamberMonsterServer._cooldownUntil.Scream = now
							+ GameConfig.Monster.ScreamCooldownSeconds
						scream(position)
					end
				elseif mode == MonsterAlertMode.Investigate then
					SoundManager:PlayLocalSound(SoundName.MonsterGrowl, root)
				end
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

			-- 2b. Overclocked Legs: chasing burns its heat budget; running out
			-- forces a standing vent (no movement, no attacks) that players
			-- can hear and see from another room.
			if hasMutation(MutationId.OverclockedLegs) then
				local wasVenting = ChamberMonsterServer._overclock.isVenting
				ChamberMonsterServer._overclock = OverclockRules.step(
					ChamberMonsterServer._overclock,
					deltaSeconds,
					mode == MonsterAlertMode.Chase
				)
				if ChamberMonsterServer._overclock.isVenting ~= wasVenting then
					local venting = ChamberMonsterServer._overclock.isVenting
					MonsterRig.setVenting(venting)
					if venting then
						SoundManager:PlayLocalSound(SoundName.MonsterGrowl, root)
					else
						-- Whatever it was chasing has moved on by now.
						ChamberMonsterServer._forceRepath = true
					end
				end
			end

			-- 2c. Relay Hunger: while prowling, standing unwatched at a relay the
			-- group already pressed works it back to red. Chasing and
			-- investigating take priority — it only undoes work when it has
			-- nobody to hunt.
			if hasMutation(MutationId.RelayHunger) then
				local relayIndex: number? = nil
				if mode == MonsterAlertMode.Patrol and canDrainRelays() then
					local nearestIndex, nearestPosition = findNearestPressedRelay(position)
					if
						nearestIndex
						and nearestPosition
						and flatDistance(position, nearestPosition) <= GameConfig.RelayHunger.DrainRadiusStuds
					then
						relayIndex = nearestIndex
					end
				end

				local isWatched = relayIndex ~= nil and isWatchedByAnyPlayer(plan, position)
				local nextHunger, didDrain =
					RelayHungerRules.step(ChamberMonsterServer._relayHunger, deltaSeconds, relayIndex, isWatched)
				ChamberMonsterServer._relayHunger = nextHunger
				-- Amber only while it is actually making progress.
				setDrainWarning(if isWatched then nil else nextHunger.relayIndex)

				if didDrain and relayIndex then
					local handles = ChamberMonsterServer._handles
					local drainedRelay = handles and handles.relays[relayIndex]
					if drainedRelay then
						setDrainWarning(nil)
						-- ChamberServer owns the tally and the un-press.
						ChamberMonsterServer.relayDrained:Fire(drainedRelay)
					end
				end
			end

			-- 2d. Lockers. Tell the hiding rules what it can perceive, then let
			-- them re-resolve every live hide (design/gdd/chamber-lockers.md).
			-- A hide it has worked out comes back as a position, and it is
			-- re-lured to that position every tick — so a locker it watched
			-- somebody climb into is never forgotten halfway across the
			-- chamber, the way an ordinary search can be.
			ChamberLockerServer.setSensedPlayers(sensedPlayers)
			local huntedPosition = ChamberMonsterServer._lastKnownPosition
			local reachedHunted = huntedPosition ~= nil
				and flatDistance(position, huntedPosition) <= GameConfig.Monster.PatrolArriveRadiusStuds
			local compromisedLockerPosition =
				ChamberLockerServer.stepHunt(position, mode, huntedPosition, reachedHunted)
			-- A live chase outranks a locker: it already has somebody it can
			-- see, and lure() would refuse anyway.
			if compromisedLockerPosition and mode ~= MonsterAlertMode.Chase then
				ChamberMonsterServer._lastKnownPosition = compromisedLockerPosition
				ChamberMonsterServer._alert =
					MonsterSenses.lure(ChamberMonsterServer._alert, GameConfig.Locker.HuntGraceSeconds)
				mode = ChamberMonsterServer._alert.mode
			end

			-- 3. Decide where it is walking.
			local goalPosition: Vector3? = nil
			if mode == MonsterAlertMode.Chase and targetRoot then
				goalPosition = targetRoot.Position
			elseif mode == MonsterAlertMode.Investigate then
				goalPosition = ChamberMonsterServer._lastKnownPosition
			elseif mode == MonsterAlertMode.Patrol and now >= ChamberMonsterServer._scanUntilClock then
				-- Relay Hunger: guarding what the group already did beats
				-- guarding what they have not, so a drainable relay outranks the
				-- patrol circuit as a goal.
				-- Written as a statement, not an if-expression: an if-expression
				-- yields a single value and would silently drop the position.
				local drainPosition: Vector3? = nil
				if canDrainRelays() then
					local _, nearestPosition = findNearestPressedRelay(position)
					drainPosition = nearestPosition
				end
				if drainPosition then
					goalPosition = Vector3.new(drainPosition.X, position.Y, drainPosition.Z)
				end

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
				if patrolRoomId and not goalPosition then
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

			-- 4b. Third Eye: pick a room to watch and path to it on its own
			-- interval. It arrives, then moves on to the next room worth
			-- watching, forever.
			if ThirdEyeRig.isBuilt() then
				local eyePosition = ThirdEyeRig.getPosition()
				if eyePosition then
					local eyeRoomId = ChamberMonsterServer._eyeRoomId
					if
						eyeRoomId
						and flatDistance(eyePosition, roomCenterPosition(plan, eyeRoomId))
							<= GameConfig.ThirdEye.ArriveRadiusStuds
					then
						eyeRoomId = nil -- arrived: somewhere else needs watching
					end
					if not eyeRoomId then
						eyeRoomId = chooseEyeRoom()
						ChamberMonsterServer._eyeRoomId = eyeRoomId
						ChamberMonsterServer._eyeRepathClock = 0
					end
					if
						eyeRoomId
						and now - ChamberMonsterServer._eyeRepathClock >= GameConfig.ThirdEye.RepathSeconds
					then
						ChamberMonsterServer._eyeRepathClock = now
						if not repathEye(plan, eyePosition, roomCenterPosition(plan, eyeRoomId)) then
							ChamberMonsterServer._eyeRoomId = nil
						end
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

--[[
	A relay hold has broadcast a position: come here. The call becomes an
	Investigate pointed at the relay with a longer window than a lost-sight
	search (GameConfig.Relay.SummonGraceSeconds), so from the next think tick
	on it is handled by exactly the same code as any other search — it walks
	there, hunts the spot, and gives up on arrival or when the window closes.

	Ignored before the hunt starts, and ignored while chasing: it already has
	somebody and does not need the bell. Returns true only when the call landed,
	so ChamberServer knows whether the relay actually spent its one call.

	@param position -- the relay's world position
	@param caller -- who is holding it, marked so the amber search eye names them
]]
function ChamberMonsterServer.summonTo(position: Vector3, caller: Player?): boolean
	if not ChamberMonsterServer._hunting then
		return false
	end
	if ChamberMonsterServer._alert.mode == MonsterAlertMode.Chase then
		return false
	end

	ChamberMonsterServer._alert =
		MonsterSenses.lure(ChamberMonsterServer._alert, GameConfig.Relay.SummonGraceSeconds)
	ChamberMonsterServer._lastKnownPosition = position
	-- It does not prowl to a call, it runs at it: Relay.RushSpeedStuds until
	-- the call ends. Without this a called monster would inherit the patrol
	-- multiplier and arrive slower than a walking player.
	ChamberMonsterServer._isRushing = true
	-- Drop whatever it was doing: break off a patrol scan mid-turn and repath
	-- from here, so the answer to the call is immediate and visible.
	ChamberMonsterServer._forceRepath = true
	ChamberMonsterServer._scanUntilClock = 0
	ChamberMonsterServer._patrolRoomId = nil
	ChamberMonsterServer._path = {}
	ChamberMonsterServer._pathIndex = 1

	-- The caller wears the amber "it is searching for you" eye: the call is
	-- personal, and the rest of the team can see whose idea it was.
	if caller then
		ChamberMonsterServer._searchedPlayers[caller] = true
	end

	-- It answers out loud from wherever it is, so distance and walls tell the
	-- room how much time that hold just cost.
	SoundManager:PlayLocalSound(SoundName.MonsterGrowl, MonsterRig.getRootPart())
	return true
end

--- The monster's current alert mode (Patrol / Investigate / Chase).
--[[
	What the monster is doing and where it is searching, for callers that must
	resolve something against the hunt from outside the think loop — currently
	ChamberServer, deciding whether a locker somebody just climbed into is
	already compromised.

	@return alert mode, the position it is investigating (nil if none), and
	        whether it is standing at that position
]]
function ChamberMonsterServer.getHuntState(): (MonsterAlertMode.EnumType, Vector3?, boolean)
	local huntedPosition = ChamberMonsterServer._lastKnownPosition
	local isReached = false
	if huntedPosition and ChamberMonsterServer._hunting then
		isReached = flatDistance(MonsterRig.getPosition(), huntedPosition)
			<= GameConfig.Monster.PatrolArriveRadiusStuds
	end
	return ChamberMonsterServer._alert.mode, huntedPosition, isReached
end

function ChamberMonsterServer.getAlertMode(): MonsterAlertMode.EnumType
	return ChamberMonsterServer._alert.mode
end

--- End the hunt and restore rig visuals; the rig itself stays wherever the
--- run flow moves it next (next chamber or result containment).
function ChamberMonsterServer.stop()
	ChamberMonsterServer._hunting = false
	SoundManager:StopLoop(ChamberMonsterServer._breathSound)
	ChamberMonsterServer._breathSound = nil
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
	ChamberMonsterServer._isRushing = false
	ChamberMonsterServer._patrolRoomId = nil
	ChamberMonsterServer._patrolVisitedRoomIds = {}
	ChamberMonsterServer._scanUntilClock = 0
	clearAlerts()
	ChamberMonsterServer._overclock = OverclockRules.newState()
	setDrainWarning(nil)
	ChamberMonsterServer._relayHunger = RelayHungerRules.newState()
	ChamberMonsterServer._eyePath = {}
	ChamberMonsterServer._eyePathIndex = 1
	ChamberMonsterServer._eyeRoomId = nil
	ThirdEyeRig.destroy()
	MonsterRig.setEyeCharge(false)
	MonsterRig.setRocketFlames(false)
	MonsterRig.setHatchOpen(false)
	MonsterRig.setVenting(false)
	MonsterRig.setTarGlandsSwollen(false)
	MonsterRig.setLungFlare(false)
	TarPatchServer.clear()
end

return ChamberMonsterServer
