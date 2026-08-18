--!strict

--[[
	Server authority for flashlight on/off state.

	Lights themselves are built per-client (FlashlightClient); the only thing
	the server owns is the shared truth of whether a given character's beam is
	lit, published as Attribute.FlashlightOn on the character model. Attributes
	replicate to every client, so one boolean is all the traffic a visible
	teammate beam costs.

	A fresh character starts at GameConfig.Flashlight.StartsOn, so a player who
	switched their light off does not carry that off state into their next life.

	Started once from GameLoopServer.start().
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Source.Network)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local FlashlightServer = {}

local function onCharacterAdded(character: Model)
	character:SetAttribute(Attribute.FlashlightOn, GameConfig.Flashlight.StartsOn)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	local character = player.Character
	if character then
		onCharacterAdded(character)
	end
end

function FlashlightServer.start()
	Network.connectEvent(Network.RemoteEvents.SetFlashlightOn, function(player: Player, isOn: boolean)
		local character = player.Character
		if character then
			character:SetAttribute(Attribute.FlashlightOn, isOn)
		end
	end, Network.t.tuple(Network.t.instanceOf("Player"), Network.t.boolean))

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)
end

return FlashlightServer
