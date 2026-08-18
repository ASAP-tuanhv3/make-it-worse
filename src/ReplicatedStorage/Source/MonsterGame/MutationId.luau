--!strict

--[[
	Unique IDs for every Mutation that can be voted onto the monster.
	Never reference mutations as raw strings — always use this enum.

	Each id must also have an entry in MutationInfo (card language + kind) and,
	for Attack-kind mutations, a runner in ServerStorage Attacks/. Passive-kind
	mutations change the monster or the chamber instead of firing anything —
	see design/gdd/monster-mutations.md.
--]]

export type EnumType =
	"LaserEye"
	| "RocketLegs"
	| "BombBelly"
	| "TarGlands"
	| "IronLung"
	| "OverclockedLegs"
	| "StaticHide"
	| "RelayHunger"
	| "ThirdEye"

local MutationId = {
	-- Attack kind: each installs a telegraphed attack
	LaserEye = "LaserEye" :: "LaserEye",
	RocketLegs = "RocketLegs" :: "RocketLegs",
	BombBelly = "BombBelly" :: "BombBelly",
	TarGlands = "TarGlands" :: "TarGlands",
	IronLung = "IronLung" :: "IronLung",

	-- Passive kind: each changes the monster instead of firing anything
	OverclockedLegs = "OverclockedLegs" :: "OverclockedLegs",
	StaticHide = "StaticHide" :: "StaticHide",
	RelayHunger = "RelayHunger" :: "RelayHunger",
	ThirdEye = "ThirdEye" :: "ThirdEye",
}

return MutationId
