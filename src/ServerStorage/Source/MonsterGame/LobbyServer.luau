--!strict

--[[
	Owns the lobby ready-up flow for BUILD A MONSTER... THEN RUN!

	Players press the console's START button (ProximityPrompt) to toggle
	ready. The billboard above the console shows READY n/required, where
	required = min(GameConfig.Lobby.MinPlayers, players in server) — see
	LobbyRules. Once the check passes, a short countdown runs (re-validated
	every second so a leaver can cancel it), then waitForStartAsync returns
	and GameLoopServer teleports everyone into the Test Lab.

	Geometry lives in LobbyBuilder; the start rule lives in LobbyRules.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local LobbyRules = require(ReplicatedStorage.Source.MonsterGame.LobbyRules)
local LobbyBuilder = require(ServerStorage.Source.MonsterGame.LobbyBuilder)

local READY_POLL_SECONDS = 0.1

local LobbyServer = {}
LobbyServer._readyPlayers = {} :: { [Player]: boolean }
LobbyServer._acceptingReadyToggles = false

local function getReadyCount(): number
	local count = 0
	for player in LobbyServer._readyPlayers do
		if player.Parent then
			count += 1
		end
	end
	return count
end

local function updateBillboard()
	local playerCount = #Players:GetPlayers()
	local required = LobbyRules.getRequiredReadyCount(GameConfig.Lobby.MinPlayers, playerCount)
	LobbyBuilder.setBillboardText(string.format(GameString.LobbyReadyFormat, getReadyCount(), required))
end

local function isStartAllowedNow(): boolean
	return LobbyRules.isStartAllowed(getReadyCount(), #Players:GetPlayers(), GameConfig.Lobby.MinPlayers)
end

--- Wires the start button and player cleanup. Call once after LobbyBuilder.build().
function LobbyServer.start()
	LobbyBuilder.getStartPrompt().Triggered:Connect(function(player: Player)
		if not LobbyServer._acceptingReadyToggles then
			return
		end
		LobbyServer._readyPlayers[player] = if LobbyServer._readyPlayers[player] then nil else true
		updateBillboard()
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		if LobbyServer._readyPlayers[player] then
			LobbyServer._readyPlayers[player] = nil
			if LobbyServer._acceptingReadyToggles then
				updateBillboard()
			end
		end
	end)
end

-- Counts down on the billboard, re-validating every second.
-- Returns false when the ready check stopped passing mid-countdown.
local function runCountdownAsync(): boolean
	for secondsLeft = GameConfig.Lobby.StartCountdownSeconds, 1, -1 do
		if not isStartAllowedNow() then
			return false
		end
		LobbyBuilder.setBillboardText(string.format(GameString.LobbyStartingFormat, secondsLeft))
		task.wait(1)
	end
	return isStartAllowedNow()
end

--- Yields until enough players are ready and the countdown completes.
--- On return the ready state is consumed and the prompt is disabled until
--- the next call.
function LobbyServer.waitForStartAsync()
	LobbyServer._readyPlayers = {}
	LobbyServer._acceptingReadyToggles = true
	LobbyBuilder.getStartPrompt().Enabled = true
	updateBillboard()

	while true do
		if isStartAllowedNow() and runCountdownAsync() then
			break
		end
		updateBillboard() -- covers a cancelled countdown and join/leave changes
		task.wait(READY_POLL_SECONDS)
	end

	LobbyServer._acceptingReadyToggles = false
	LobbyServer._readyPlayers = {}
	LobbyBuilder.getStartPrompt().Enabled = false
	LobbyBuilder.setBillboardText(GameString.LobbyRunInProgress)
end

return LobbyServer
