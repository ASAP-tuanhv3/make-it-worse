--!strict

--[[
	Pure attack scheduling for the monster. Rules from the design brief:
	  - The newest installed Mutation attacks first after being attached.
	  - With two installed Mutations, never repeat the same attack twice in a row.
	  - With a single installed Mutation, it simply attacks again.

	`installedMutationIds` is ordered oldest-first (install order).
	Kept free of Roblox instance dependencies so it is unit-testable.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)

local function getNextAttackId(
	installedMutationIds: { MutationId.EnumType },
	lastAttackId: MutationId.EnumType?
): MutationId.EnumType
	assert(#installedMutationIds > 0, "getNextAttackId requires at least one installed mutation")

	if lastAttackId == nil then
		-- Newest mutation attacks first
		return installedMutationIds[#installedMutationIds]
	end

	for _, mutationId in installedMutationIds do
		if mutationId ~= lastAttackId then
			return mutationId
		end
	end

	-- Only one mutation installed: it attacks again
	return installedMutationIds[1]
end

return getNextAttackId
