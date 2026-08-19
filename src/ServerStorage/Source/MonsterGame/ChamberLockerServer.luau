--!strict

--[[
	Hiding in chamber lockers (design/gdd/chamber-lockers.md, ADR-006).

	Owns three things: who is inside which locker, whether that hide is still
	concealed, and the rattle that ends a hide the monster worked out.

	The concealment rule itself is not here — it is pure and lives in
	LockerHideRules. This module only gathers the state that rule asks about
	and acts on the answer.

	Dependency direction is strictly one-way: ChamberMonsterServer drives this
	module (pushing in who it can sense, then calling stepHunt each think tick)
	and this module never calls back into it. That is what keeps the rip-out —
	which needs PlayerStateServer.applyHit — out of a require cycle. The hidden
	flag itself lives on the player record in PlayerStateServer for the same
	reason (ADR-006 §3).
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Network = require(ReplicatedStorage.Source.Network)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local SoundManager = require(ReplicatedStorage.Source.SoundManager)
local SoundName = require(ReplicatedStorage.Source.SharedConstants.SoundName)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local LockerHideRules = require(ReplicatedStorage.Source.MonsterGame.LockerHideRules)
local LockerState = require(ReplicatedStorage.Source.MonsterGame.LockerState)
local MonsterAlertMode = require(ReplicatedStorage.Source.MonsterGame.MonsterAlertMode)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)

type Occupancy = {
	player: Player,
	--- True once the monster has worked out this hide. Never goes back to
	--- false: once it knows, it knows.
	isCompromised: boolean,
	--- os.clock() deadline the occupant is ripped out at, nil until the
	--- monster actually reaches the door and starts working at it.
	rattleEndsAt: number?,
}

local ChamberLockerServer = {}
ChamberLockerServer._lockers = {} :: { ChamberBuilder.LockerHandle }
ChamberLockerServer._occupancy = {} :: { [number]: Occupancy } -- keyed by locker index
ChamberLockerServer._sensedPlayers = {} :: { [Player]: true }

local function flatDistance(a: Vector3, b: Vector3): number
	local offset = a - b
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

local function getCharacterRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setLockerState(locker: ChamberBuilder.LockerHandle, state: LockerState.EnumType?)
	locker.model:SetAttribute(Attribute.LockerState, state)
end

-- The same attribute on the occupant's character, which is how their own
-- client knows to drop into the locker camera (and, on Rattling, to shake it).
-- Published on the character rather than sent as a remote so it survives a
-- late-joining spectator and costs nothing per frame.
local function setOccupantState(player: Player, state: LockerState.EnumType?)
	local character = player.Character
	if character then
		character:SetAttribute(Attribute.LockerState, state)
	end
end

--- Which locker this player is hidden in, or nil.
local function findOccupiedIndex(player: Player): number?
	for index, occupancy in ChamberLockerServer._occupancy do
		if occupancy.player == player then
			return index
		end
	end
	return nil
end

--[[
	Take ownership of a freshly built chamber's lockers. Clears any state left
	over from the previous one.
]]
function ChamberLockerServer.bind(lockers: { ChamberBuilder.LockerHandle })
	ChamberLockerServer._lockers = lockers
	table.clear(ChamberLockerServer._occupancy)
	table.clear(ChamberLockerServer._sensedPlayers)
	for _, locker in lockers do
		setLockerState(locker, LockerState.Empty)
		locker.prompt.Enabled = true
	end
end

--[[
	Everyone the monster (or its Third Eye) can perceive this tick, pushed in by
	ChamberMonsterServer.

	Read at the instant a door closes, which is why it is pushed rather than
	pulled: asking the monster directly would make this module require it back.
]]
function ChamberLockerServer.setSensedPlayers(sensedPlayers: { Player })
	table.clear(ChamberLockerServer._sensedPlayers)
	for _, player in sensedPlayers do
		ChamberLockerServer._sensedPlayers[player] = true
	end
end

--[[
	Put a player inside a locker.

	Concealment is resolved here, once, against what the monster can see and
	where it is currently searching — so the hide is decided the moment the
	door shuts, and the player is never told which way it went.

	@return true when they actually got in
]]
function ChamberLockerServer.enter(
	lockerIndex: number,
	player: Player,
	alertMode: MonsterAlertMode.EnumType,
	huntedPosition: Vector3?,
	isHuntedPositionReached: boolean
): boolean
	local locker = ChamberLockerServer._lockers[lockerIndex]
	if not locker or ChamberLockerServer._occupancy[lockerIndex] then
		return false
	end
	if findOccupiedIndex(player) ~= nil then
		return false -- already hiding somewhere else
	end

	local root = getCharacterRoot(player)
	if not root then
		return false
	end
	-- Captured players are anchored in a jar on the far side of the map, so the
	-- prompt's own distance check normally covers this. Checked anyway: the
	-- hidden flag suppresses damage and perception, and handing that to
	-- somebody already out of the run is the worst kind of stuck state.
	if table.find(PlayerStateServer.getActivePlayers(), player) == nil then
		return false
	end

	local outcome = LockerHideRules.resolve(
		ChamberLockerServer._sensedPlayers[player] == true,
		alertMode,
		locker.position,
		huntedPosition,
		isHuntedPositionReached
	)

	ChamberLockerServer._occupancy[lockerIndex] = {
		player = player,
		isCompromised = outcome == LockerHideRules.Compromised,
		rattleEndsAt = nil,
	}
	PlayerStateServer.setHiddenLockerIndex(player, lockerIndex)

	root.CFrame = locker.insideCFrame
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true

	-- Nobody else climbs in on top of them.
	locker.prompt.Enabled = false
	locker.prompt.ObjectText = GameString.ChamberLockerOccupiedPromptObject
	setLockerState(locker, LockerState.Occupied)
	setOccupantState(player, LockerState.Occupied)
	SoundManager:PlayLocalSound(SoundName.DoorOpen, locker.door)
	return true
end

--[[
	Take a player out of whatever locker they are in.

	Every exit path lands here — walking out, bailing mid-rattle, being ripped
	out, and chamber teardown — so unhiding can never be half-done.

	@return the locker they left, if they were in one
]]
function ChamberLockerServer.leave(player: Player): ChamberBuilder.LockerHandle?
	local index = findOccupiedIndex(player)
	if not index then
		return nil
	end
	local locker = ChamberLockerServer._lockers[index]
	ChamberLockerServer._occupancy[index] = nil
	PlayerStateServer.setHiddenLockerIndex(player, nil)
	setOccupantState(player, nil)

	local root = getCharacterRoot(player)
	if root then
		root.Anchored = false
		if locker then
			root.CFrame = locker.exitCFrame
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end

	if locker then
		locker.door.CFrame = locker.closedCFrame
		locker.prompt.ObjectText = GameString.ChamberLockerPromptObject
		locker.prompt.Enabled = true
		setLockerState(locker, LockerState.Empty)
		SoundManager:PlayLocalSound(SoundName.DoorOpen, locker.door)
	end
	return locker
end

--- Turf everybody out. Called on chamber teardown, before the world is
--- destroyed, so no character is left anchored inside a deleted folder.
function ChamberLockerServer.evictAll()
	for _, occupancy in ChamberLockerServer._occupancy do
		ChamberLockerServer.leave(occupancy.player)
	end
	table.clear(ChamberLockerServer._occupancy)
	table.clear(ChamberLockerServer._sensedPlayers)
	ChamberLockerServer._lockers = {}
end

--[[
	One think tick of the hunt, from ChamberMonsterServer.

	Re-resolves every live hide, starts the rattle on any compromised locker the
	monster has reached, and rips out whoever waited it out.

	@return the position of a compromised locker worth walking to, so the
	        monster can keep coming for a hide it has already worked out
]]
function ChamberLockerServer.stepHunt(
	monsterPosition: Vector3,
	alertMode: MonsterAlertMode.EnumType,
	huntedPosition: Vector3?,
	isHuntedPositionReached: boolean
): Vector3?
	local config = GameConfig.Locker
	local now = os.clock()
	local targetPosition: Vector3? = nil
	local targetDistance = math.huge

	for index, occupancy in ChamberLockerServer._occupancy do
		local locker = ChamberLockerServer._lockers[index]
		if locker then
			if not occupancy.isCompromised then
				local outcome = LockerHideRules.resolve(
					ChamberLockerServer._sensedPlayers[occupancy.player] == true,
					alertMode,
					locker.position,
					huntedPosition,
					isHuntedPositionReached
				)
				occupancy.isCompromised = outcome == LockerHideRules.Compromised
			end

			if occupancy.isCompromised then
				local distance = flatDistance(monsterPosition, locker.position)
				if distance < targetDistance then
					targetDistance = distance
					targetPosition = locker.position
				end

				if occupancy.rattleEndsAt == nil and distance <= config.ArriveRadiusStuds then
					-- It is at the door. The shake is the whole tell, and the
					-- occupant's only warning.
					occupancy.rattleEndsAt = now + config.RattleSeconds
					setLockerState(locker, LockerState.Rattling)
					setOccupantState(occupancy.player, LockerState.Rattling)
					SoundManager:PlayLocalSound(SoundName.MonsterGrowl, locker.door)
				end

				local rattleEndsAt = occupancy.rattleEndsAt
				if rattleEndsAt and now >= rattleEndsAt then
					-- Ejected FIRST: a hidden player is immune to every hit,
					-- so the order here is what makes the rip-out land.
					local player = occupancy.player
					ChamberLockerServer.leave(player)
					PlayerStateServer.applyHit(player, HitCause.Monster, locker.position)
				end
			end
		end
	end

	return targetPosition
end

--- True while anybody is hidden anywhere (cheap guard for the think loop).
function ChamberLockerServer.hasOccupants(): boolean
	return next(ChamberLockerServer._occupancy) ~= nil
end

--- The locker index a prompt belongs to, for the ChamberServer wiring.
function ChamberLockerServer.getLockers(): { ChamberBuilder.LockerHandle }
	return ChamberLockerServer._lockers
end

--- A player who left mid-hide (disconnect, character removal) frees their
--- locker. Safe to call for anybody.
function ChamberLockerServer.releasePlayer(player: Player)
	local index = findOccupiedIndex(player)
	if not index then
		return
	end
	local locker = ChamberLockerServer._lockers[index]
	ChamberLockerServer._occupancy[index] = nil
	PlayerStateServer.setHiddenLockerIndex(player, nil)
	setOccupantState(player, nil)
	if locker then
		locker.door.CFrame = locker.closedCFrame
		locker.prompt.ObjectText = GameString.ChamberLockerPromptObject
		locker.prompt.Enabled = true
		setLockerState(locker, LockerState.Empty)
	end
end

--- Wire the one client -> server remote. Called once at server start.
function ChamberLockerServer.start()
	-- Getting out is the player's own call, in or out of a rattle. There is no
	-- validation to do beyond "are you actually in a locker", which leave()
	-- answers by returning nil.
	Network.connectEvent(Network.RemoteEvents.RequestLeaveLocker, function(player: Player)
		ChamberLockerServer.leave(player)
	end, Network.t.instanceOf("Player"))

	Players.PlayerRemoving:Connect(function(player: Player)
		ChamberLockerServer.releasePlayer(player)
	end)

	-- A character removed while its owner is inside (a respawn, a round
	-- transition) must drop the hide with it. Without this the hidden flag
	-- outlives the body that earned it, and the player walks into the NEXT
	-- chamber permanently unsensable and unhittable.
	local function watchCharacterRemoving(player: Player)
		player.CharacterRemoving:Connect(function()
			ChamberLockerServer.releasePlayer(player)
		end)
	end
	for _, player in Players:GetPlayers() do
		watchCharacterRemoving(player)
	end
	Players.PlayerAdded:Connect(watchCharacterRemoving)
end

return ChamberLockerServer
