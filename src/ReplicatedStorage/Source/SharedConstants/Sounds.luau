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

-- TODO: Add your game's sound effects here.
local sounds: { [string]: SoundEntry } = {
	-- ["ExampleCoinPickup"] = { SoundId = "rbxassetid://000000000", Volume = 1, PitchVariation = 0.1 },
	-- ["ExampleMusic"] = { SoundId = "rbxassetid://000000000", Volume = 1, Looped = true },
}

return sounds
