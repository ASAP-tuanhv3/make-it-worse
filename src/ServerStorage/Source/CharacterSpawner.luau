--!strict

--[[
	Manages character spawning and respawning.
	Players.CharacterAutoLoads is false, so all spawning is handled here.

	Customize spawnCharacter() to place the character at your game's desired spawn point.
	For example, spawn at a per-player spawn location, a lobby, or inside a gameplay area.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GamePhase = require(ReplicatedStorage.Source.MonsterGame.GamePhase)
local ArenaBuilder = require(ServerStorage.Source.MonsterGame.ArenaBuilder)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local GameLoopServer = require(ServerStorage.Source.MonsterGame.GameLoopServer)
local LobbyBuilder = require(ServerStorage.Source.MonsterGame.LobbyBuilder)

local CharacterSpawner = {}

local _respawnConnections: { [Player]: RBXScriptConnection } = {}

function CharacterSpawner.startRespawnLoop(player: Player)
	CharacterSpawner.spawnCharacter(player)

	_respawnConnections[player] = player.CharacterRemoving:Connect(function()
		task.wait(Players.RespawnTime)
		if player.Parent then -- Guard: player may have left during the wait
			CharacterSpawner.spawnCharacter(player)
		end
	end)
end

function CharacterSpawner.stopRespawnLoop(player: Player)
	if _respawnConnections[player] then
		_respawnConnections[player]:Disconnect()
		_respawnConnections[player] = nil
	end
end

function CharacterSpawner.spawnCharacter(player: Player)
	player:LoadCharacter()

	local character = player.Character
	if not character then
		return
	end

	-- No run in progress -> the underground lobby; chamber run -> the chamber
	-- entrance; otherwise straight into the Test Lab so mid-run respawns and
	-- late joiners land in the action.
	local phase = GameLoopServer.getPhase()
	if phase == GamePhase.Waiting and LobbyBuilder.isBuilt() then
		character:PivotTo(LobbyBuilder.getNextSpawnCFrame())
	elseif phase == GamePhase.Chamber and ChamberBuilder.isBuilt() then
		character:PivotTo(ChamberBuilder.getNextSpawnCFrame())
	elseif ArenaBuilder.isBuilt() then
		character:PivotTo(ArenaBuilder.getNextSpawnCFrame())
	end
end

return CharacterSpawner
