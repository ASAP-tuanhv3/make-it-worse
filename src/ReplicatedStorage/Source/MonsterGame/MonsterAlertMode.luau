--!strict

--[[
	What the chamber monster is currently doing (design/gdd/monster-in-chamber.md).
	The brain (ChamberMonsterServer) is in exactly one of these at a time;
	MonsterSenses owns every transition between them.

	Patrol      — no one sensed: walks a circuit of the rooms whose relay is
	              still unpressed, guarding the objectives players still need
	Investigate — lost the player it was chasing: walks to their last known
	              position for LoseSightGraceSeconds before giving up
	Chase       — a player is sensed right now: paths straight at them and
	              fires its installed mutation attacks
--]]

export type EnumType = "Patrol" | "Investigate" | "Chase"

local MonsterAlertMode = {
	Patrol = "Patrol" :: "Patrol",
	Investigate = "Investigate" :: "Investigate",
	Chase = "Chase" :: "Chase",
}

return MonsterAlertMode
