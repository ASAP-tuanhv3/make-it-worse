--!strict

--[[
	Manages character spawning and respawning.
	Players.CharacterAutoLoads is false, so all spawning is handled here.

	Customize spawnCharacterAsync() to place the character at your game's desired
	spawn point. For example, spawn at a per-player spawn location, a lobby, or
	inside a gameplay area.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GamePhase = require(ReplicatedStorage.Source.MonsterGame.GamePhase)
local ArenaBuilder = require(ServerStorage.Source.MonsterGame.ArenaBuilder)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local GameLoopServer = require(ServerStorage.Source.MonsterGame.GameLoopServer)
local LobbyBuilder = require(ServerStorage.Source.MonsterGame.LobbyBuilder)
local SpawnTeleport = require(ServerStorage.Source.MonsterGame.SpawnTeleport)

local CharacterSpawner = {}

type SpawnArea = "Lobby" | "Chamber" | "Arena"

local _respawnConnections: { [Player]: RBXScriptConnection } = {}

-- No run in progress -> the underground lobby; a built chamber (its Vote
-- and Assembly beats included) -> the chamber entrance; otherwise the
-- Test Lab so arena-mode respawns and late joiners land in the action.
local function resolveSpawnArea(): SpawnArea?
	local phase = GameLoopServer.getPhase()
	if phase == GamePhase.Waiting and LobbyBuilder.isBuilt() then
		return "Lobby"
	elseif ChamberBuilder.isBuilt() and phase ~= GamePhase.Result then
		return "Chamber"
	elseif ArenaBuilder.isBuilt() then
		return "Arena"
	end
	return nil
end

local function nextSpawnCFrame(area: SpawnArea): CFrame
	if area == "Lobby" then
		return LobbyBuilder.getNextSpawnCFrame()
	elseif area == "Chamber" then
		return ChamberBuilder.getNextSpawnCFrame()
	end
	return ArenaBuilder.getNextSpawnCFrame()
end

function CharacterSpawner.startRespawnLoopAsync(player: Player)
	CharacterSpawner.spawnCharacterAsync(player)

	_respawnConnections[player] = player.CharacterRemoving:Connect(function()
		task.wait(Players.RespawnTime)
		if player.Parent then -- Guard: player may have left during the wait
			CharacterSpawner.spawnCharacterAsync(player)
		end
	end)
end

function CharacterSpawner.stopRespawnLoop(player: Player)
	if _respawnConnections[player] then
		_respawnConnections[player]:Disconnect()
		_respawnConnections[player] = nil
	end
end

--- Loads the character and puts it down in whichever area the run is currently
--- in. Yields: the destination has to be streamed to the player before the
--- character is moved there, or it falls through a floor it has not received
--- yet (see SpawnTeleport).
function CharacterSpawner.spawnCharacterAsync(player: Player)
	-- The destination is picked and streamed BEFORE the character is loaded,
	-- so no character is left standing at the default spawn while the stream
	-- request is in flight.
	local area = resolveSpawnArea()
	local spawnCFrame = if area ~= nil then nextSpawnCFrame(area) else nil
	if spawnCFrame ~= nil then
		SpawnTeleport.requestStreamAsync(player, spawnCFrame.Position)
	end

	player:LoadCharacter()

	if player.Character == nil then
		return
	end

	-- The run can move on while the stream request is in flight, and a pad
	-- belonging to a chamber that has since been torn down would drop the
	-- player into nothing. Re-pick when that happens.
	local areaNow = resolveSpawnArea()
	if areaNow ~= area then
		spawnCFrame = if areaNow ~= nil then nextSpawnCFrame(areaNow) else nil
	end

	if spawnCFrame ~= nil then
		SpawnTeleport.place(player, spawnCFrame)
	end
end

return CharacterSpawner
