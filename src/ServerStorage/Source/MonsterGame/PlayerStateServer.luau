--!strict

--[[
	Owns each player's survival state: Integrity, hit protection, the Captured
	state (Lab Jars), fall handling, and player-vs-player collision rules.

	Hit rules enforced here (from the design brief):
	  - Every valid major hit removes exactly 1 Integrity
	  - ~1.25s of protection after any hit (no double-dips from one attack)
	  - At 0 Integrity the player is Captured: moved into a Lab Jar, anchored,
	    and excluded from all further attack targeting
	  - Falling out of the arena costs 1 Integrity and returns the player
	  - Any landed hit with a known source point flings the player away from it
	    (see computeFlingVelocity); falling has no source point and never flings
	  - Players can never push or body-block each other (collision group)
--]]

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Network = require(ReplicatedStorage.Source.Network)
local Signal = require(ReplicatedStorage.Source.Signal)
local SoundManager = require(ReplicatedStorage.Source.SoundManager)
local SoundName = require(ReplicatedStorage.Source.SharedConstants.SoundName)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local computeFlingVelocity = require(ReplicatedStorage.Source.MonsterGame.computeFlingVelocity)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local ArenaBuilder = require(ServerStorage.Source.MonsterGame.ArenaBuilder)

local CHARACTER_COLLISION_GROUP = "MonsterGameCharacters"

type PlayerRecord = {
	integrity: number,
	capturedByCause: HitCause.EnumType?,
	protectionEndsAt: number,
	jarIndex: number?,
}

local PlayerStateServer = {}
PlayerStateServer.stateChanged = Signal.new() :: Signal.ClassType -- fired whenever any integrity/capture state changes
PlayerStateServer.allPlayersCaptured = Signal.new() :: Signal.ClassType -- fired the moment the last active player is captured
PlayerStateServer._records = {} :: { [Player]: PlayerRecord }
PlayerStateServer._fallWatcherConnection = nil :: RBXScriptConnection?

local function getOrCreateRecord(player: Player): PlayerRecord
	local record = PlayerStateServer._records[player]
	if not record then
		record = {
			integrity = GameConfig.Player.MaxIntegrity,
			capturedByCause = nil,
			protectionEndsAt = 0,
			jarIndex = nil,
		}
		PlayerStateServer._records[player] = record
	end
	return record
end

local function getHumanoidRootPart(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if rootPart and rootPart:IsA("BasePart") then
		return rootPart
	end
	return nil
end

local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function setCharacterCollisionGroup(character: Model)
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = CHARACTER_COLLISION_GROUP
		end
	end
	character.DescendantAdded:Connect(function(descendant: Instance)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = CHARACTER_COLLISION_GROUP
		end
	end)
end

function PlayerStateServer.start()
	-- Players never collide with each other (no pushing, trapping, or body-blocking)
	PhysicsService:RegisterCollisionGroup(CHARACTER_COLLISION_GROUP)
	PhysicsService:CollisionGroupSetCollidable(CHARACTER_COLLISION_GROUP, CHARACTER_COLLISION_GROUP, false)

	Players.PlayerAdded:Connect(function(player: Player)
		player.CharacterAdded:Connect(setCharacterCollisionGroup)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(setCharacterCollisionGroup)
		if player.Character then
			setCharacterCollisionGroup(player.Character)
		end
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		PlayerStateServer._records[player] = nil
		PlayerStateServer.stateChanged:Fire()
		PlayerStateServer._checkAllCaptured()
	end)

	-- Fall watcher: below the arena -> lose 1 Integrity and return to a spawn pad
	PlayerStateServer._fallWatcherConnection = RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local rootPart = getHumanoidRootPart(player)
			if rootPart and rootPart.Position.Y < GameConfig.Player.FallYThreshold then
				local record = getOrCreateRecord(player)
				if record.capturedByCause == nil then
					rootPart.AssemblyLinearVelocity = Vector3.zero
					rootPart.CFrame = ArenaBuilder.getNextSpawnCFrame()
					PlayerStateServer.applyHit(player, HitCause.Fall)
				end
			end
		end
	end)
end

--[[
	Applies one Integrity of damage. Returns true if the hit landed (i.e. the
	player was active and unprotected). Captures the player at 0 Integrity.

	@param sourcePosition -- world point the hit came from (monster body, bomb
		marker, laser eye, dash lane). When given, a surviving player is flung
		away from it. Omit for sourceless hits such as falling out of the lab.
--]]
function PlayerStateServer.applyHit(
	player: Player,
	cause: HitCause.EnumType,
	sourcePosition: Vector3?
): boolean
	local record = getOrCreateRecord(player)

	if record.capturedByCause ~= nil then
		return false
	end
	if os.clock() < record.protectionEndsAt then
		return false
	end

	record.integrity = math.max(0, record.integrity - 1)
	record.protectionEndsAt = os.clock() + GameConfig.Player.HitProtectionSeconds

	-- Below the two early-outs above, so hits absorbed by protection (or landed
	-- on an already-captured player) stay silent — the sound means Integrity
	-- actually moved.
	local hitRootPart = getHumanoidRootPart(player)
	if hitRootPart then
		SoundManager:PlayLocalSound(SoundName.MonsterHit, hitRootPart)
	end

	Network.fireAllClients(Network.RemoteEvents.MutationHit, {
		userId = player.UserId,
		cause = cause,
		remainingIntegrity = record.integrity,
	})

	if record.integrity <= 0 then
		-- Captured players are teleported into a jar and anchored, so no fling
		PlayerStateServer._capture(player, cause)
	elseif sourcePosition then
		PlayerStateServer._fling(player, cause, sourcePosition)
	end

	PlayerStateServer.stateChanged:Fire()
	return true
end

--[[
	Launches a surviving player away from a hit's source point.

	The server takes physics ownership of the character for a moment: without it
	the owning client keeps simulating from its own state and damps the launch
	away before it replicates. Ownership goes back to automatic once the fling
	has played out.
--]]
function PlayerStateServer._fling(player: Player, cause: HitCause.EnumType, sourcePosition: Vector3)
	local rootPart = getHumanoidRootPart(player)
	if not rootPart or rootPart.Anchored then
		return
	end

	local humanoid = getHumanoid(player)
	if humanoid then
		-- Unstick from the floor so the horizontal launch is not eaten by the
		-- humanoid's ground controller
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end

	local velocity = computeFlingVelocity(cause, sourcePosition, rootPart.Position, rootPart.CFrame.LookVector)

	if not rootPart:IsGrounded() then
		rootPart:SetNetworkOwner(nil)
	end
	rootPart.AssemblyLinearVelocity = velocity

	task.delay(GameConfig.Player.FlingServerOwnershipSeconds, function()
		if rootPart.Parent ~= nil and not rootPart.Anchored and not rootPart:IsGrounded() then
			rootPart:SetNetworkOwnershipAuto()
		end
	end)
end

function PlayerStateServer._capture(player: Player, cause: HitCause.EnumType)
	local record = getOrCreateRecord(player)
	record.capturedByCause = cause

	-- Find a free Lab Jar
	local jarCFrames = ArenaBuilder.getJarCFrames()
	local usedJarIndices: { [number]: boolean } = {}
	for _, otherRecord in PlayerStateServer._records do
		if otherRecord.jarIndex then
			usedJarIndices[otherRecord.jarIndex] = true
		end
	end
	local jarIndex = 1
	for index = 1, #jarCFrames do
		if not usedJarIndices[index] then
			jarIndex = index
			break
		end
	end
	record.jarIndex = jarIndex

	local rootPart = getHumanoidRootPart(player)
	if rootPart then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = jarCFrames[jarIndex]
		rootPart.Anchored = true
		-- After the teleport, so the thud reads as landing in the jar rather
		-- than leaving the chamber floor.
		SoundManager:PlayLocalSound(SoundName.PlayerCaptured, rootPart)
	end

	PlayerStateServer._checkAllCaptured()
end

function PlayerStateServer._checkAllCaptured()
	if #Players:GetPlayers() == 0 then
		return
	end
	if PlayerStateServer.getActiveCount() == 0 then
		PlayerStateServer.allPlayersCaptured:Fire()
	end
end

-- Returns every Captured player to a spawn pad with full Integrity
function PlayerStateServer.releaseAndRestoreAll()
	for player, record in PlayerStateServer._records do
		record.integrity = GameConfig.Player.MaxIntegrity
		record.capturedByCause = nil
		record.protectionEndsAt = 0
		record.jarIndex = nil

		local rootPart = getHumanoidRootPart(player)
		if rootPart then
			rootPart.Anchored = false
			rootPart.AssemblyLinearVelocity = Vector3.zero
			rootPart.CFrame = ArenaBuilder.getNextSpawnCFrame()
		end
	end
	PlayerStateServer.stateChanged:Fire()
end

-- Active = in the server, has a character, and is not Captured
function PlayerStateServer.getActivePlayers(): { Player }
	local activePlayers: { Player } = {}
	for _, player in Players:GetPlayers() do
		local record = getOrCreateRecord(player)
		if record.capturedByCause == nil and getHumanoidRootPart(player) ~= nil then
			table.insert(activePlayers, player)
		end
	end
	return activePlayers
end

function PlayerStateServer.getActiveCount(): number
	return #PlayerStateServer.getActivePlayers()
end

function PlayerStateServer.getCapturedCount(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		local record = getOrCreateRecord(player)
		if record.capturedByCause ~= nil then
			count += 1
		end
	end
	return count
end

function PlayerStateServer.buildPlayerStates(): { GameTypes.PlayerStateType }
	local playerStates: { GameTypes.PlayerStateType } = {}
	for _, player in Players:GetPlayers() do
		local record = getOrCreateRecord(player)
		table.insert(playerStates, {
			userId = player.UserId,
			displayName = player.DisplayName,
			integrity = record.integrity,
			isCaptured = record.capturedByCause ~= nil,
			capturedByCause = record.capturedByCause,
		})
	end
	return playerStates
end

return PlayerStateServer
