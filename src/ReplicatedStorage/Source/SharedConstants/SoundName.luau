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
	| "RelayCall"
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
	-- The drone under a relay hold. Its PlaybackSpeed is ramped by the caller
	-- as the hold fills, so it has to be a loop rather than a one-shot.
	RelayCall = "RelayCall" :: "RelayCall",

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
