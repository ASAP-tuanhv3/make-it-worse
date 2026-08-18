--!strict

--[[
	Builds one ballot for the mutation vote (design/gdd/monster-mutations.md).

	The pool is larger than a run can install, so every run installs a
	different handful and no two runs are chased by the same monster. Rules:

	  - Never offer something already bolted onto the monster.
	  - When the ballot has room for two or more cards, guarantee at least one
	    Attack and at least one Passive, so a ballot is never three ways to
	    dodge a shape nor three things that never shoot at you.
	  - Fill any remaining slots at random from what is left.
	  - Shuffle the result, so a card's position says nothing about its kind.
	  - Fewer candidates left than slots: offer all of them (the caller
	    auto-attaches when only one remains).

	The Random is injected rather than created here, so a run's ballots follow
	the run's seed and tests are deterministic. Free of Roblox instance
	dependencies so it is unit-testable.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationRules = require(ReplicatedStorage.Source.MonsterGame.MutationRules)

-- In-place Fisher-Yates, so card order is unpredictable but seed-driven
local function shuffle(items: { MutationId.EnumType }, random: Random)
	for index = #items, 2, -1 do
		local swapIndex = random:NextInteger(1, index)
		items[index], items[swapIndex] = items[swapIndex], items[index]
	end
end

-- Removes and returns one random entry, or nil when there is nothing to take
local function takeRandom(items: { MutationId.EnumType }, random: Random): MutationId.EnumType?
	if #items == 0 then
		return nil
	end
	local index = random:NextInteger(1, #items)
	local taken = items[index]
	table.remove(items, index)
	return taken
end

local function pickVoteOptions(
	pool: { MutationId.EnumType },
	installedIds: { MutationId.EnumType },
	optionCount: number,
	random: Random
): { MutationId.EnumType }
	assert(optionCount >= 1, "pickVoteOptions requires optionCount >= 1")

	local isInstalled: { [MutationId.EnumType]: boolean } = {}
	for _, mutationId in installedIds do
		isInstalled[mutationId] = true
	end

	local candidates: { MutationId.EnumType } = {}
	for _, mutationId in pool do
		if not isInstalled[mutationId] then
			table.insert(candidates, mutationId)
		end
	end

	-- Not enough left to be choosy: offer everything that remains.
	if #candidates <= optionCount then
		shuffle(candidates, random)
		return candidates
	end

	local chosen: { MutationId.EnumType } = {}

	-- One of each kind first, so the ballot always contains a real trade-off.
	if optionCount >= 2 then
		local attacks = MutationRules.getAttackIds(candidates)
		local passives = MutationRules.getPassiveIds(candidates)
		local attack = takeRandom(attacks, random)
		local passive = takeRandom(passives, random)
		if attack then
			table.insert(chosen, attack)
		end
		if passive then
			table.insert(chosen, passive)
		end
	end

	-- Fill the rest from whatever was not already picked.
	local isChosen: { [MutationId.EnumType]: boolean } = {}
	for _, mutationId in chosen do
		isChosen[mutationId] = true
	end
	local remaining: { MutationId.EnumType } = {}
	for _, mutationId in candidates do
		if not isChosen[mutationId] then
			table.insert(remaining, mutationId)
		end
	end
	while #chosen < optionCount do
		local filler = takeRandom(remaining, random)
		if not filler then
			break
		end
		table.insert(chosen, filler)
	end

	shuffle(chosen, random)
	return chosen
end

return pickVoteOptions
