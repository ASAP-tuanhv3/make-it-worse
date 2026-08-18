--!strict

--[[
	Collects public mutation votes during the Vote phase. Players may change
	their vote until the vote locks. Resolution (including the tie rule) is
	delegated to the pure resolveVote module.

	Contract with GameLoopServer:
	  beginVote(options)  -> opens voting for the given options
	  votesChanged        -> fires whenever any player's vote changes
	  buildVoteOptions()  -> current tally for the game snapshot
	  endVote()           -> closes voting and returns the resolution
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Source.Network)
local Signal = require(ReplicatedStorage.Source.Signal)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local resolveVote = require(ReplicatedStorage.Source.MonsterGame.resolveVote)

local VoteServer = {}
VoteServer.votesChanged = Signal.new() :: Signal.ClassType
VoteServer._isOpen = false
VoteServer._options = {} :: { MutationId.EnumType }
VoteServer._votesByUserId = {} :: { [number]: MutationId.EnumType }

function VoteServer.start()
	Network.connectEvent(Network.RemoteEvents.CastMutationVote, function(player: Player, mutationId: string)
		if not VoteServer._isOpen then
			return
		end
		if table.find(VoteServer._options, mutationId :: MutationId.EnumType) == nil then
			return
		end
		if VoteServer._votesByUserId[player.UserId] == mutationId then
			return
		end

		VoteServer._votesByUserId[player.UserId] = mutationId :: MutationId.EnumType
		VoteServer.votesChanged:Fire()
	end, Network.t.tuple(Network.t.instanceOf("Player"), Network.t.string))

	-- A leaver's vote must not decide the round
	Players.PlayerRemoving:Connect(function(player: Player)
		if VoteServer._votesByUserId[player.UserId] ~= nil then
			VoteServer._votesByUserId[player.UserId] = nil
			if VoteServer._isOpen then
				VoteServer.votesChanged:Fire()
			end
		end
	end)
end

function VoteServer.beginVote(options: { MutationId.EnumType })
	VoteServer._options = options
	VoteServer._votesByUserId = {}
	VoteServer._isOpen = true
end

function VoteServer.hasAnyVote(): boolean
	return next(VoteServer._votesByUserId) ~= nil
end

function VoteServer.buildVoteOptions(): { GameTypes.VoteOptionType }
	local voteOptions: { GameTypes.VoteOptionType } = {}
	for _, optionId in VoteServer._options do
		local voterUserIds: { number } = {}
		for userId, votedId in VoteServer._votesByUserId do
			if votedId == optionId then
				table.insert(voterUserIds, userId)
			end
		end
		table.sort(voterUserIds)
		table.insert(voteOptions, {
			mutationId = optionId,
			voterUserIds = voterUserIds,
		})
	end
	return voteOptions
end

function VoteServer.endVote(): resolveVote.ResultType
	VoteServer._isOpen = false

	local dangerByMutationId: { [MutationId.EnumType]: number } = {}
	for mutationId, info in MutationInfo do
		dangerByMutationId[mutationId] = info.dangerStars
	end

	return resolveVote(VoteServer._options, VoteServer._votesByUserId, dangerByMutationId)
end

return VoteServer
