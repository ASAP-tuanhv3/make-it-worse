--!strict

--[[
	What kind of thing a Mutation is (design/gdd/monster-mutations.md).

	Attack  — fires something at players while hunting: Laser Eye's sweep,
	          Rocket Legs' dash lane, Bomb Belly's markers, Tar Glands' floor
	          patches, Iron Lung's scream. The chamber hunt implements these in
	          ChamberMonsterServer; the (dormant) arena survival rotation
	          additionally needs a runner in ServerStorage Attacks/ and simply
	          skips any Attack mutation that has none.
	Passive — changes the monster or the chamber permanently instead of firing
	          anything: how fast it moves, what it can sense, what it can undo.
	          Passives are never scheduled as attacks, so anything that picks
	          "the next attack" must filter them out (MutationRules.getAttackIds).

	A ballot always offers at least one of each kind, so a vote is never a
	choice between three ways to be chased in a straight line (pickVoteOptions).
--]]

export type EnumType = "Attack" | "Passive"

local MutationKind = {
	Attack = "Attack" :: "Attack",
	Passive = "Passive" :: "Passive",
}

return MutationKind
