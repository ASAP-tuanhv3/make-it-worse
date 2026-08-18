--!strict

--[[
	Causes of an Integrity loss. Mutation hits use the MutationId values;
	falling out of the arena uses Fall; the monster's body contact during a
	chamber hunt uses Monster. Kept as one enum so hit events, capture
	attribution, and HUD feedback all share a single vocabulary.
--]]

export type EnumType = "LaserEye" | "RocketLegs" | "BombBelly" | "Fall" | "Monster"

local HitCause = {
	LaserEye = "LaserEye" :: "LaserEye",
	RocketLegs = "RocketLegs" :: "RocketLegs",
	BombBelly = "BombBelly" :: "BombBelly",
	Fall = "Fall" :: "Fall",
	Monster = "Monster" :: "Monster",
}

return HitCause
