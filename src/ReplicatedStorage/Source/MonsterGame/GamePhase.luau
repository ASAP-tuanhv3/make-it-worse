--!strict

--[[
	Phases of a single run of BUILD A MONSTER... THEN RUN!
	The server game loop moves through these in order; the client drives
	UI, camera, and announcements off the current phase.

	Waiting  — no run in progress (server empty / waiting for a player)
	Chamber  — procedural chamber run: find and press every relay, escape
	           through the exit door (design/gdd/procedural-chamber.md)
	Intro    — "CHOOSE WHAT WILL CHASE YOU" banner, run is about to begin
	Vote     — public mutation vote is open
	Assembly — winning part physically attaches to the monster + preview
	Survival — players must survive the monster's installed attacks
	Debrief  — round cleared, captured players return, integrity restored
	Result   — final screen: full monster reveal + Play Again
--]]

export type EnumType = "Waiting" | "Chamber" | "Intro" | "Vote" | "Assembly" | "Survival" | "Debrief" | "Result"

local GamePhase = {
	Waiting = "Waiting" :: "Waiting",
	Chamber = "Chamber" :: "Chamber",
	Intro = "Intro" :: "Intro",
	Vote = "Vote" :: "Vote",
	Assembly = "Assembly" :: "Assembly",
	Survival = "Survival" :: "Survival",
	Debrief = "Debrief" :: "Debrief",
	Result = "Result" :: "Result",
}

return GamePhase
