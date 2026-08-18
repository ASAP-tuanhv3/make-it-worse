--!strict

--[[
	Every sound the game plays, by name. Call sites pass these values instead
	of raw strings (CLAUDE.md — "No magic strings"); each one must have a
	matching entry in SharedConstants/Sounds.luau, which is where the asset id
	and mix values live. SoundManager errors on a name with no entry.
--]]

export type EnumType =
	"ChamberAmbience"
	| "MonsterBreathLoop"
	| "MonsterChase"
	| "MonsterGrowl"
	| "MonsterHit"
	| "PlayerCaptured"
	| "RelayPress"
	| "DoorOpen"
	| "FlashlightToggle"

local SoundName = {
	-- Looped
	ChamberAmbience = "ChamberAmbience" :: "ChamberAmbience",
	MonsterBreathLoop = "MonsterBreathLoop" :: "MonsterBreathLoop",

	-- Monster one-shots
	MonsterChase = "MonsterChase" :: "MonsterChase",
	MonsterGrowl = "MonsterGrowl" :: "MonsterGrowl",
	MonsterHit = "MonsterHit" :: "MonsterHit",
	PlayerCaptured = "PlayerCaptured" :: "PlayerCaptured",

	-- Chamber interaction one-shots
	RelayPress = "RelayPress" :: "RelayPress",
	DoorOpen = "DoorOpen" :: "DoorOpen",
	FlashlightToggle = "FlashlightToggle" :: "FlashlightToggle",
}

return SoundName
