# SoundManager One-Shot Playback + Random Pitch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix SFX cutoff/drop on rapid repeats (e.g. multi-coin pickup) by switching `PlaySFX1`/`PlayLocalSound` to clone-per-play one-shot sounds, with optional per-sound random pitch variation configured in `Sounds.luau`.

**Architecture:** Each play call clones a template `Sound`, applies the data-driven `SoundEntry` properties plus a random `PlaybackSpeed`, plays it, and self-destroys on `Ended` (with a `Debris` fallback for sounds that never load). `SoundManager.luau` is brought up to codebase standards (`--!strict`, typed entries, `UPPER_SNAKE_CASE` name constants).

**Tech Stack:** Roblox Luau (strict mode), Rojo 7.5.1 for build verification.

**Spec:** `docs/superpowers/specs/2026-08-07-soundmanager-oneshot-pitch-design.md`

## Global Constraints

- `--!strict` at the top of every Luau file.
- No magic strings: instance names become module-level `UPPER_SNAKE_CASE` constants.
- Public API signatures are unchanged: `SoundController:PlaySFX1(name)`, `SoundController:PlayLocalSound(name, parent)`, etc. — existing call sites must keep working.
- `PlayMainSound`, `CustomSound`, `CustomSoundGroup`, `RemoveCustom`, `SetUp` keep their current behavior; only strict-mode type fixes and constant extraction.
- `PitchVariation` semantics: half-width of a uniform random `PlaybackSpeed` range centred on 1.0 (e.g. `0.1` → 0.9–1.1). Absent → exactly 1.0.
- One-shot clone fallback lifetime: `10` seconds (`ONE_SHOT_LIFETIME_SECONDS`).
- Commit messages must reference the spec path (project standard: commits reference the design doc).

## Verification Reality (read first)

This repo has **no automated test runner**: no `tests/` directory, no selene config (`selene src/` currently errors — do not try to fix that here), no headless Luau analyzer, and the project's testing standards place audio playback under "What NOT to Automate". Therefore:

- **Automated gate per task:** `rojo build -o /private/tmp/claude-501/-Users-azure-Developer-Roblox-Template/8a70d9d3-4213-45db-9f65-69113eb28ff1/scratchpad/Game.rbxl` must succeed (validates the Rojo project tree still maps and files parse as far as Rojo checks).
- **Behavioral gate (advisory, per testing standards):** the manual Studio checklist in Task 3, executed by the user. Task 3 prepares the evidence document and paste-ready snippet; a human runs it in Roblox Studio.

Do not write TestEZ tests for this change — there is no runner wired up, and the code under test requires live `workspace` Instances and audible output.

---

### Task 1: `SoundEntry` type + `PitchVariation` field in `Sounds.luau`

**Files:**
- Modify: `src/ReplicatedStorage/Source/SharedConstants/Sounds.luau` (entire file, currently 8 lines)

**Interfaces:**
- Consumes: nothing.
- Produces: exported Luau type `SoundEntry = { SoundId: string, Volume: number, Looped: boolean?, PitchVariation: number? }` and the module return type `{ [string]: SoundEntry }`. Task 2 imports the type as `SoundList.SoundEntry` via `require`.

- [ ] **Step 1: Replace the file contents**

Replace the entire contents of `src/ReplicatedStorage/Source/SharedConstants/Sounds.luau` with:

```lua
--!strict

export type SoundEntry = {
	SoundId: string,
	Volume: number,
	Looped: boolean?,
	-- Half-width of the random PlaybackSpeed range centred on 1.0.
	-- e.g. 0.1 → each play picks a pitch in [0.9, 1.1]. Omit to always play at exact pitch.
	PitchVariation: number?,
}

-- TODO: Add your game's sound effects here.
local sounds: { [string]: SoundEntry } = {
	-- ["ExampleCoinPickup"] = { SoundId = "rbxassetid://000000000", Volume = 1, PitchVariation = 0.1 },
	-- ["ExampleMusic"] = { SoundId = "rbxassetid://000000000", Volume = 1, Looped = true },
}

return sounds
```

- [ ] **Step 2: Verify the project still builds**

Run from the repo root:
```bash
rojo build -o /private/tmp/claude-501/-Users-azure-Developer-Roblox-Template/8a70d9d3-4213-45db-9f65-69113eb28ff1/scratchpad/Game.rbxl
```
Expected: exits 0, no output errors.

- [ ] **Step 3: Commit**

```bash
git add src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
git commit -m "feat: Add typed SoundEntry with optional PitchVariation

Refs: docs/superpowers/specs/2026-08-07-soundmanager-oneshot-pitch-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 2: One-shot playback + pitch variation in `SoundManager.luau`

**Files:**
- Modify: `src/ReplicatedStorage/Source/SoundManager.luau` (entire file — full replacement below)

**Interfaces:**
- Consumes: `SoundList.SoundEntry` type and the `{ [string]: SoundEntry }` dictionary from Task 1 (`require(ReplicatedStorage.Source.SharedConstants.Sounds)`).
- Produces: unchanged public API used by game code and `src/ServerScriptService/start.server.luau:70`:
  - `SoundController:PlaySFX1(name: string)` — now one-shot, non-cutting, pitch-varied
  - `SoundController:PlayLocalSound(name: string, parent: Instance)` — now one-shot, non-blocking (no longer yields), no silent drop
  - `SoundController:PlayMainSound(name: string)`
  - `SoundController:CustomSound(soundName: string, customName: string, soundGroupName: string)`
  - `SoundController:CustomSoundGroup(properties: { [string]: any })`
  - `SoundController:RemoveCustom(name: string, parentName: string)`
  - `SoundController:SetUp()`

Behavioral notes locked in by the spec:
1. `PlaySFX1` / `PlayLocalSound` clone a template per call → overlapping plays all audible, each with its own pitch roll.
2. Entries with `Looped = true` through the one-shot paths: `warn` and play nothing (a looped clone never fires `Ended` → leak).
3. Every clone gets `Ended:Once(destroy)` **and** `Debris:AddItem(clone, 10)` as a bad-asset leak net.
4. Unknown sound name errors loudly (fail fast in development).
5. `PitchVariation` is **not** a `Sound` property — it must never be written onto the instance (the old `setProp`-the-whole-entry approach would error). `applySoundEntry` sets `SoundId`/`Volume`/`Looped` explicitly.

- [ ] **Step 1: Replace the file contents**

Replace the entire contents of `src/ReplicatedStorage/Source/SoundManager.luau` with:

```lua
--!strict
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SoundList = require(ReplicatedStorage.Source.SharedConstants.Sounds)

type SoundEntry = SoundList.SoundEntry

local SOUNDS_FOLDER_NAME = "Sounds"
local BACKGROUND_GROUP_NAME = "BackgroundGroup"
local SFX_GROUP_NAME = "SFXGroup"
local MAIN_SOUND_NAME = "MainSound"
local SFX_TEMPLATE_NAME = "SFX1"
local LOCAL_SOUND_TEMPLATE_NAME = "LocalSound"

-- Fallback lifetime for one-shot clones whose Ended never fires (e.g. a bad
-- or unloaded asset id). Any one-shot SFX longer than this gets cut off —
-- raise it if the game ships longer one-shot sounds.
local ONE_SHOT_LIFETIME_SECONDS = 10

local rng = Random.new()

local SoundController = {}

local SoundsFolder = workspace:WaitForChild(SOUNDS_FOLDER_NAME)

local function setProps(instance: Instance, props: { [string]: any })
	local target = instance :: any
	for propName, value in props do
		target[propName] = value
	end
end

local function getSoundEntry(name: string): SoundEntry
	local entry = SoundList[name]
	if not entry then
		error(`Sound "{name}" is not defined in SharedConstants/Sounds.`)
	end
	return entry
end

local function applySoundEntry(sound: Sound, entry: SoundEntry)
	sound.SoundId = entry.SoundId
	sound.Volume = entry.Volume
	sound.Looped = entry.Looped == true
end

-- Clones the template, applies the entry plus a random pitch roll, plays it,
-- and lets the clone destroy itself. Overlapping calls never cut each other off.
local function playOneShot(name: string, template: Sound, parent: Instance)
	local entry = getSoundEntry(name)
	if entry.Looped then
		warn(`Sound "{name}" is Looped — one-shot playback would never end. Use PlayMainSound for looped audio.`)
		return
	end

	local sound = template:Clone()
	sound.Name = name
	applySoundEntry(sound, entry)

	local pitchVariation = entry.PitchVariation
	if pitchVariation ~= nil and pitchVariation > 0 then
		sound.PlaybackSpeed = 1 + rng:NextNumber(-pitchVariation, pitchVariation)
	end

	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, ONE_SHOT_LIFETIME_SECONDS)

	sound.Parent = parent
	sound:Play()
end

--- Plays a one-shot 2D sound effect through the SFX group. Safe to call
--- rapidly: each call gets its own Sound instance and pitch roll.
function SoundController:PlaySFX1(name: string)
	local sfxGroup = SoundsFolder:WaitForChild(SFX_GROUP_NAME)
	local template = sfxGroup:WaitForChild(SFX_TEMPLATE_NAME) :: Sound
	playOneShot(name, template, sfxGroup)
end

--- Plays a one-shot positional sound parented to `parent` (3D falloff from
--- the LocalSound template). Returns immediately; the clone cleans itself up.
function SoundController:PlayLocalSound(name: string, parent: Instance)
	local sfxGroup = SoundsFolder:WaitForChild(SFX_GROUP_NAME)
	local template = sfxGroup:WaitForChild(LOCAL_SOUND_TEMPLATE_NAME) :: Sound
	playOneShot(name, template, parent)
end

--- Plays (or restarts) the shared background music/sound.
function SoundController:PlayMainSound(name: string)
	local entry = getSoundEntry(name)
	local backgroundGroup = SoundsFolder:WaitForChild(BACKGROUND_GROUP_NAME)
	local mainSound = backgroundGroup:WaitForChild(MAIN_SOUND_NAME) :: Sound
	applySoundEntry(mainSound, entry)
	mainSound.TimePosition = 0
	mainSound:Play()
end

--- Creates (or reuses) a named, non-local sound inside an existing SoundGroup
--- and plays it from the start.
function SoundController:CustomSound(soundName: string, customName: string, soundGroupName: string)
	local entry = SoundList[soundName]
	if not entry then
		return
	end

	local soundGroup = SoundsFolder:FindFirstChild(soundGroupName)
	if not soundGroup or not soundGroup:IsA("SoundGroup") then
		warn(`SoundGroup "{soundGroupName}" not found.`)
		return
	end

	local existing = soundGroup:FindFirstChild(customName)
	local sound: Sound
	if existing and existing:IsA("Sound") then
		sound = existing
	else
		sound = Instance.new("Sound")
		sound.Name = customName
		sound.SoundGroup = soundGroup
		sound.Parent = soundGroup
	end

	applySoundEntry(sound, entry)
	sound.TimePosition = 0
	sound:Play()
end

--- Creates a custom SoundGroup under the Sounds folder with the given properties.
function SoundController:CustomSoundGroup(properties: { [string]: any })
	local newGroup = Instance.new("SoundGroup")
	setProps(newGroup, properties)
	newGroup.Parent = SoundsFolder
end

--- Removes a created (or predetermined) sound or group by name.
function SoundController:RemoveCustom(name: string, parentName: string)
	if parentName == SOUNDS_FOLDER_NAME then
		SoundsFolder:WaitForChild(name):Destroy()
	else
		SoundsFolder:WaitForChild(parentName):WaitForChild(name):Destroy()
	end
end

--- Creates the SoundGroups and template Sounds. Call once from the server entry point.
function SoundController:SetUp()
	local backgroundGroup = Instance.new("SoundGroup")
	backgroundGroup.Name = BACKGROUND_GROUP_NAME
	backgroundGroup.Volume = 0.4
	backgroundGroup.Parent = SoundsFolder

	local sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = SFX_GROUP_NAME
	sfxGroup.Volume = 0.2
	sfxGroup.Parent = SoundsFolder

	local mainSound = Instance.new("Sound")
	mainSound.Name = MAIN_SOUND_NAME
	mainSound.SoundGroup = backgroundGroup
	mainSound.Volume = 0.3
	mainSound.Parent = backgroundGroup

	local sfxTemplate = Instance.new("Sound")
	sfxTemplate.Name = SFX_TEMPLATE_NAME
	sfxTemplate.SoundGroup = sfxGroup
	sfxTemplate.Parent = sfxGroup

	local localSoundTemplate = Instance.new("Sound")
	localSoundTemplate.Name = LOCAL_SOUND_TEMPLATE_NAME
	localSoundTemplate.SoundGroup = sfxGroup
	localSoundTemplate.RollOffMaxDistance = 30
	localSoundTemplate.Parent = sfxGroup
end

return SoundController
```

Intentional behavior changes vs. the old file (all from the approved spec — do not "fix" them back):
- `PlaySFX1` no longer mutates the shared `SFX1` instance; `SFX1` (and `LocalSound`) are now pure templates.
- `PlayLocalSound`'s early-return-if-any-Sound-exists is gone, and it no longer yields (`Ended:Wait()` removed).
- `PlayLocalSound`'s second parameter was named `Instance` (shadowing the `Instance` global) — renamed to `parent`. Callers are positional, so no call-site changes.
- `CustomSound`'s debug `print` statements are removed.

- [ ] **Step 2: Verify the project still builds**

Run from the repo root:
```bash
rojo build -o /private/tmp/claude-501/-Users-azure-Developer-Roblox-Template/8a70d9d3-4213-45db-9f65-69113eb28ff1/scratchpad/Game.rbxl
```
Expected: exits 0.

- [ ] **Step 3: Re-read the diff for the five behavioral notes**

Run `git diff src/ReplicatedStorage/Source/SoundManager.luau` and confirm, reading the new code (not from memory):
1. No code path writes `PitchVariation` onto a `Sound` instance.
2. Both one-shot paths go through `playOneShot` (clone → `Ended:Once` destroy → `Debris` fallback).
3. The looped guard `warn`s and returns before cloning.
4. `getSoundEntry` errors on unknown names; `CustomSound` keeps its old silent-return-if-unknown behavior.
5. Public method names/signatures match the Interfaces block above.

- [ ] **Step 4: Commit**

```bash
git add src/ReplicatedStorage/Source/SoundManager.luau
git commit -m "fix: One-shot SFX playback with random pitch variation

Rapidly repeated SFX (multi-coin pickups) no longer cut off or drop:
PlaySFX1/PlayLocalSound clone a template per play and self-destroy on
Ended, with a Debris fallback for unloaded assets. Optional per-sound
PitchVariation randomizes PlaybackSpeed. Module brought to --!strict.

Refs: docs/superpowers/specs/2026-08-07-soundmanager-oneshot-pitch-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 3: Manual Studio verification evidence document

Audio behavior cannot be verified headlessly (see "Verification Reality"). This task prepares the evidence doc and a paste-ready Studio snippet; **a human runs the checks in Roblox Studio** and fills in results. Per project testing standards this is an ADVISORY gate recorded in `production/qa/evidence/`.

**Files:**
- Create: `production/qa/evidence/2026-08-07-soundmanager-oneshot.md`

**Interfaces:**
- Consumes: `SoundController:PlaySFX1(name)` and `SoundController:PlayLocalSound(name, parent)` from Task 2; a `SoundEntry` with `PitchVariation` from Task 1.
- Produces: filled-in evidence document (human-completed).

- [ ] **Step 1: Create the evidence document**

Create `production/qa/evidence/2026-08-07-soundmanager-oneshot.md` with:

```markdown
# Manual Verification — SoundManager One-Shot Playback + Random Pitch

**Spec:** docs/superpowers/specs/2026-08-07-soundmanager-oneshot-pitch-design.md
**Date tested:** (fill in)
**Tester:** (fill in)
**Gate level:** ADVISORY (audio/feel — not automatable per testing standards)

## Setup

1. Add a temporary test entry to `src/ReplicatedStorage/Source/SharedConstants/Sounds.luau`
   (use any valid, owned SFX asset id — do not commit this entry):

   ```lua
   ["TestPickup"] = { SoundId = "rbxassetid://YOUR_SFX_ID", Volume = 1, PitchVariation = 0.15 },
   ["TestLooped"] = { SoundId = "rbxassetid://YOUR_SFX_ID", Volume = 1, Looped = true },
   ```

2. `rojo serve`, connect from Studio, and press Play (server must run `SoundManager:SetUp()`).
3. Run each snippet below in the Studio command bar (server side is fine).

## Checks

### 1. Rapid repeats overlap — no cutoff, varied pitch

```lua
local SoundManager = require(game.ReplicatedStorage.Source.SoundManager)
for _ = 1, 10 do
	SoundManager:PlaySFX1("TestPickup")
	task.wait(0.05)
end
```

- [ ] All 10 plays are audible and overlap (no restarts/cutoffs)
- [ ] Pitches audibly vary between plays

### 2. No instance leak

- [ ] ~15 seconds after check 1, `workspace.Sounds.SFXGroup` contains only
      `SFX1`, `LocalSound`, and no leftover `TestPickup` clones

### 3. Looped guard

```lua
local SoundManager = require(game.ReplicatedStorage.Source.SoundManager)
SoundManager:PlaySFX1("TestLooped")
```

- [ ] Warning appears in Output; nothing plays; no clone is left behind

### 4. Positional one-shots

```lua
local SoundManager = require(game.ReplicatedStorage.Source.SoundManager)
local part = workspace:FindFirstChildWhichIsA("BasePart", true)
for _ = 1, 5 do
	SoundManager:PlayLocalSound("TestPickup", part)
	task.wait(0.05)
end
```

- [ ] All plays audible (old code silently dropped all but the first)
- [ ] Sound is positional (attenuates with camera distance)
- [ ] Clones under the part clean themselves up afterwards

## Result

- [ ] PASS — all checks above
- Notes: (fill in)

Cleanup: remove the temporary `TestPickup`/`TestLooped` entries from Sounds.luau.
```

- [ ] **Step 2: Commit the evidence template**

```bash
git add production/qa/evidence/2026-08-07-soundmanager-oneshot.md
git commit -m "test: Add manual verification checklist for one-shot SoundManager

Refs: docs/superpowers/specs/2026-08-07-soundmanager-oneshot-pitch-design.md

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

- [ ] **Step 3: Hand off to the user**

Report that implementation is complete and the manual checklist at `production/qa/evidence/2026-08-07-soundmanager-oneshot.md` is ready to run in Studio. Do not claim the sound behavior is verified — only the human Studio run can confirm it.
