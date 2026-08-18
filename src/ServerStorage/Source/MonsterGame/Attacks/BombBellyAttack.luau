--!strict

--[[
	Bomb Belly attack (DROP, Danger 2):
	  Anticipation -> the belly hatch opens
	  Telegraph    -> clients render marked floor circles with a shrinking
	                  fuse ring (~1.6s). Markers are placed at player positions
	                  when cast and never follow players afterwards.
	  Execute      -> the marked areas explode at fuse end
	  Recovery     -> hatch closes; game loop provides the attack gap

	One marker in solo, up to two with multiple active players. Markers keep a
	minimum separation so escape routes stay readable. One attack can remove
	at most 1 Integrity per player even if they stand in two circles.
	Counterplay: leave the marked area before the fuse ends.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Network = require(ReplicatedStorage.Source.Network)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local ArenaBuilder = require(ServerStorage.Source.MonsterGame.ArenaBuilder)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)

local MARKER_WALL_MARGIN_STUDS = 5
local EXPLOSION_MAX_HEIGHT_STUDS = 12

local rng = Random.new()

local BombBellyAttack = {}

local function getFlatPosition(position: Vector3): Vector3
	return Vector3.new(position.X, 0, position.Z)
end

local function pickMarkerPositions(activePlayers: { Player }): { Vector3 }
	local config = GameConfig.BombBelly
	local markerCount = if #activePlayers <= 1 then config.SoloMarkerCount else config.GroupMarkerCount
	markerCount = math.min(markerCount, #activePlayers)

	-- Target distinct random active players' current positions
	local shuffled = table.clone(activePlayers)
	for index = #shuffled, 2, -1 do
		local swapIndex = rng:NextInteger(1, index)
		shuffled[index], shuffled[swapIndex] = shuffled[swapIndex], shuffled[index]
	end

	local markerPositions: { Vector3 } = {}
	for index = 1, markerCount do
		local character = shuffled[index].Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if rootPart and rootPart:IsA("BasePart") then
			local position = ArenaBuilder.clampToArena(getFlatPosition(rootPart.Position), MARKER_WALL_MARGIN_STUDS)

			-- Keep markers separated so overlapping circles never hide the escape route
			for _, existingPosition in markerPositions do
				local between = position - existingPosition
				if between.Magnitude < config.MarkerMinSeparationStuds then
					local pushDirection = if between.Magnitude > 0.01
						then between.Unit
						else Vector3.new(math.sin(rng:NextNumber(0, math.pi * 2)), 0, math.cos(rng:NextNumber(0, math.pi * 2)))
					position = ArenaBuilder.clampToArena(
						existingPosition + pushDirection * config.MarkerMinSeparationStuds,
						MARKER_WALL_MARGIN_STUDS
					)
				end
			end

			table.insert(markerPositions, position)
		end
	end

	return markerPositions
end

function BombBellyAttack.runAsync(_isFirstExposure: boolean)
	local config = GameConfig.BombBelly
	local activePlayers = PlayerStateServer.getActivePlayers()
	if #activePlayers == 0 then
		return
	end

	local markerPositions = pickMarkerPositions(activePlayers)
	if #markerPositions == 0 then
		return
	end

	-- Anticipation: face the arena and open the hatch
	MonsterRig.faceAsync(markerPositions[1], 0.3)
	MonsterRig.setHatchOpen(true)

	local telegraph: GameTypes.BombTelegraphType = {
		mutationId = MutationId.BombBelly,
		markerPositions = markerPositions,
		markerRadiusStuds = config.MarkerRadiusStuds,
		fuseSeconds = config.FuseSeconds,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	}
	Network.fireAllClients(Network.RemoteEvents.MutationTelegraph, telegraph)

	task.wait(config.FuseSeconds)

	-- Detonate: one Integrity max per player across all markers
	for _, player in PlayerStateServer.getActivePlayers() do
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not rootPart or not rootPart:IsA("BasePart") then
			continue
		end

		for _, markerPosition in markerPositions do
			local flatDistance = (getFlatPosition(rootPart.Position) - markerPosition).Magnitude
			local isNearGround = rootPart.Position.Y <= EXPLOSION_MAX_HEIGHT_STUDS
			if flatDistance <= config.MarkerRadiusStuds and isNearGround then
				PlayerStateServer.applyHit(player, HitCause.BombBelly, markerPosition)
				break
			end
		end
	end

	MonsterRig.setHatchOpen(false)
end

return BombBellyAttack
