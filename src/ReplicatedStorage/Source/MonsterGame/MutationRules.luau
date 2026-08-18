--!strict

--[[
	Kind queries over Mutation ids (design/gdd/monster-mutations.md).

	Once Passive mutations exist, "everything installed on the monster" and
	"everything the monster can attack with" are no longer the same list. Any
	code that schedules attacks must ask for the attack list explicitly:

	    local attackIds = MutationRules.getAttackIds(MonsterRig.getInstalledMutationIds())

	Reads its kinds from MutationInfo, so a new mutation only has to be
	described in one place. Free of Roblox instance dependencies so it is
	unit-testable.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local MutationKind = require(ReplicatedStorage.Source.MonsterGame.MutationKind)

local MutationRules = {}

--- The kind of one mutation.
function MutationRules.getKind(mutationId: MutationId.EnumType): MutationKind.EnumType
	return MutationInfo[mutationId].kind
end

--- True when this mutation installs a telegraphed attack.
function MutationRules.isAttack(mutationId: MutationId.EnumType): boolean
	return MutationRules.getKind(mutationId) == MutationKind.Attack
end

--[[
	The attack-kind subset of `mutationIds`, in the same order.
	Callers that schedule attacks pass this, never the raw installed list.
]]
function MutationRules.getAttackIds(mutationIds: { MutationId.EnumType }): { MutationId.EnumType }
	local attackIds: { MutationId.EnumType } = {}
	for _, mutationId in mutationIds do
		if MutationRules.isAttack(mutationId) then
			table.insert(attackIds, mutationId)
		end
	end
	return attackIds
end

--- The passive-kind subset of `mutationIds`, in the same order.
function MutationRules.getPassiveIds(mutationIds: { MutationId.EnumType }): { MutationId.EnumType }
	local passiveIds: { MutationId.EnumType } = {}
	for _, mutationId in mutationIds do
		if not MutationRules.isAttack(mutationId) then
			table.insert(passiveIds, mutationId)
		end
	end
	return passiveIds
end

return MutationRules
