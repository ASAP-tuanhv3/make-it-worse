--!strict

--[[
	Pure vote resolution for a mutation vote. Given the offered options, every
	player's vote, and each option's danger rating, returns the winning
	mutation and the userIds who voted for it (for contributor attribution).

	Tie rule (clearly communicated on the vote screen):
	  - Most votes wins.
	  - Tie (including nobody voting): the lab picks the LOWER danger option.
	  - Danger also tied: the FIRST card wins.

	Kept free of Roblox instance dependencies so it is unit-testable.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)

export type ResultType = {
	winnerMutationId: MutationId.EnumType,
	winnerVoterUserIds: { number },
}

local function resolveVote(
	options: { MutationId.EnumType },
	votesByUserId: { [number]: MutationId.EnumType },
	dangerByMutationId: { [MutationId.EnumType]: number }
): ResultType
	assert(#options > 0, "resolveVote requires at least one option")

	local voteCounts: { [MutationId.EnumType]: number } = {}
	for _, optionId in options do
		voteCounts[optionId] = 0
	end

	for _, votedId in votesByUserId do
		if voteCounts[votedId] ~= nil then
			voteCounts[votedId] += 1
		end
	end

	local winnerId = options[1]
	for index = 2, #options do
		local optionId = options[index]
		local optionVotes = voteCounts[optionId]
		local winnerVotes = voteCounts[winnerId]

		if optionVotes > winnerVotes then
			winnerId = optionId
		elseif optionVotes == winnerVotes then
			-- Tie: lower danger wins. Equal danger keeps the earlier option.
			local optionDanger = dangerByMutationId[optionId] or 0
			local winnerDanger = dangerByMutationId[winnerId] or 0
			if optionDanger < winnerDanger then
				winnerId = optionId
			end
		end
	end

	local winnerVoterUserIds: { number } = {}
	for userId, votedId in votesByUserId do
		if votedId == winnerId then
			table.insert(winnerVoterUserIds, userId)
		end
	end
	table.sort(winnerVoterUserIds)

	return {
		winnerMutationId = winnerId,
		winnerVoterUserIds = winnerVoterUserIds,
	}
end

return resolveVote
