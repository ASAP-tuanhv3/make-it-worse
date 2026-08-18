--!strict

export type SoundEntry = {
	SoundId: string,
	Volume: number,
	Looped: boolean?,
	-- Half-width of the random PlaybackSpeed range centred on 1.0.
	-- e.g. 0.1 → each play picks a pitch in [0.9, 1.1]. Omit to always play at exact pitch.
	-- Sane range is 0 < value < 1. Values >= 1 are clamped at playback time so
	-- PlaybackSpeed never drops to zero or negative (see MIN_PLAYBACK_SPEED in
	-- SoundManager.luau) — playback will still sound heavily pitched down, but
	-- keep it well under 1 for musical results.
	PitchVariation: number?,
}

-- Every id below is a free Pro Sound Effects asset (Roblox's official audio
-- partner), so all of them are licensed for in-experience playback. Keys come
-- from SharedConstants/SoundName.luau — add there first, then here.
local sounds: { [string]: SoundEntry } = {
	-- Looped. Only PlayMainSound / PlayLocalLoop accept these; the one-shot
	-- helpers warn and bail, because a looped one-shot never ends.
	["ChamberAmbience"] = { SoundId = "rbxassetid://9125603019", Volume = 0.35, Looped = true },
	["MonsterBreathLoop"] = { SoundId = "rbxassetid://9112863181", Volume = 0.7, Looped = true },
	-- PLACEHOLDER: shares MonsterBreathLoop's asset on purpose — the rising
	-- breath reads as the thing waking up to you — until a dedicated summon
	-- drone is sourced. ChamberBuilder ramps its PlaybackSpeed across the hold.
	["RelayCall"] = { SoundId = "rbxassetid://9112863181", Volume = 0.85, Looped = true },

	-- Monster. PitchVariation keeps repeat hits from sounding machine-stamped.
	["MonsterChase"] = { SoundId = "rbxassetid://9116302323", Volume = 1, PitchVariation = 0.08 },
	["MonsterGrowl"] = { SoundId = "rbxassetid://9125475729", Volume = 0.9, PitchVariation = 0.15 },
	["MonsterHit"] = { SoundId = "rbxassetid://9113510182", Volume = 1, PitchVariation = 0.12 },
	["PlayerCaptured"] = { SoundId = "rbxassetid://9113524237", Volume = 0.9, PitchVariation = 0.1 },

	-- Chamber interaction.
	["RelayPress"] = { SoundId = "rbxassetid://9113936794", Volume = 1, PitchVariation = 0.05 },
	["DoorOpen"] = { SoundId = "rbxassetid://9114749906", Volume = 0.9 },
	["FlashlightToggle"] = { SoundId = "rbxassetid://9119730203", Volume = 1, PitchVariation = 0.06 },
}

return sounds
