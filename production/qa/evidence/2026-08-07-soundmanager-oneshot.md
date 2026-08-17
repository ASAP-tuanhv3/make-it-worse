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
      `SFX1`, `LocalSound`, and no leftover `TestPickup_OneShot` clones

### 3. Looped guard

```lua
local SoundManager = require(game.ReplicatedStorage.Source.SoundManager)
SoundManager:PlaySFX1("TestLooped")
```

- [ ] Warning appears in Output; nothing plays; no clone is left behind

### 4. Positional one-shots

Setup: insert a new `Part` in Workspace named `SoundTestPart`, positioned at
spawn (or anywhere reachable), before running the snippet below. Using a
named, known part avoids picking an arbitrary/nonexistent part out of an
empty or unpredictable Workspace.

```lua
local SoundManager = require(game.ReplicatedStorage.Source.SoundManager)
local part = workspace:WaitForChild("SoundTestPart")
for _ = 1, 5 do
	SoundManager:PlayLocalSound("TestPickup", part)
	task.wait(0.05)
end
```

- [ ] All plays audible (old code silently dropped all but the first)
- [ ] Sound is positional (attenuates with camera distance)
- [ ] Clones under the part clean themselves up afterwards

### 5. No regressions in other paths

- [ ] `PlayMainSound` still plays/restarts the background music (e.g.
      `SoundManager:PlayMainSound("TestLooped")` audibly starts, and calling
      it again restarts from the beginning)
- [ ] `CustomSound` with a missing `SoundGroup` name warns in Output instead
      of erroring (this was a fixed crash — e.g.
      `SoundManager:CustomSound("TestPickup", "Foo", "DoesNotExist")`)

## Result

- [ ] PASS — all checks above
- Notes: (fill in)

Cleanup: remove the temporary `TestPickup`/`TestLooped` entries from Sounds.luau,
and delete the temporary `SoundTestPart` from Workspace.
