--!strict

--[[
	Unique IDs for every Mutation that can be voted onto the monster.
	Never reference mutations as raw strings — always use this enum.
--]]

export type EnumType = "LaserEye" | "RocketLegs" | "BombBelly"

local MutationId = {
	LaserEye = "LaserEye" :: "LaserEye",
	RocketLegs = "RocketLegs" :: "RocketLegs",
	BombBelly = "BombBelly" :: "BombBelly",
}

return MutationId
