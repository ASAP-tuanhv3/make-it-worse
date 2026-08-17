# SoundManager One-Shot Playback + Random Pitch — Design

**Date:** 2026-08-07
**Status:** Approved (brainstorming session)
**Files affected:** `src/ReplicatedStorage/Source/SoundManager.luau`, `src/ReplicatedStorage/Source/SharedConstants/Sounds.luau`

## Problem

Rapidly repeated SFX (e.g. collecting several coins in quick succession) cut each other off or are dropped entirely:

- `SoundController:PlaySFX1` reuses a single shared `Sound` instance (`SFX1`). Calling `:Play()` while it is already playing restarts it from position 0, cutting off the previous playback. Only one SFX can ever be audible at a time.
- `SoundController:PlayLocalSound` returns early (silently plays nothing) if the target instance already has any `Sound` child, so rapid pickups drop sounds.
- No support for pitch variation, so repeated SFX sound monotonous.

## Goals

1. Overlapping plays of the same SFX must all be audible (no cutoff, no drops).
2. Optional per-sound random pitch variation, configured in data (`Sounds.luau`), not at call sites.
3. Bring `SoundManager.luau` up to codebase standards: `--!strict`, typed sound entries, no magic strings, no undeclared yielding.

## Non-Goals

- No changes to `PlayMainSound`, `CustomSound`, `CustomSoundGroup`, `RemoveCustom`, or `SetUp` beyond strict-mode type fixes.
- No sound pooling or polyphony cap (YAGNI — revisit only if profiling shows instance churn matters).
- No public API changes; existing call sites keep working.

## Chosen Approach: Clone-Per-Play (One-Shot Sounds)

Each play call clones a template `Sound`, applies the entry's properties plus a random `PlaybackSpeed`, plays it, and destroys it when `Ended` fires. N simultaneous pickups produce N short-lived, overlapping `Sound` instances, each with its own pitch roll.

### Alternatives considered

- **Pre-allocated pool:** caps polyphony but still cuts off sounds when the pool wraps under burst load — the original bug in a smaller box. More code and state.
- **`PlayOnRemove` trick:** fewest lines but fire-and-forget — untrackable, unstoppable, harder to debug.

## Detailed Design

### `SharedConstants/Sounds.luau`

Export a `SoundEntry` type; entries gain an optional `PitchVariation`:

```lua
export type SoundEntry = {
    SoundId: string,
    Volume: number,
    Looped: boolean?,
    PitchVariation: number?, -- e.g. 0.1 → PlaybackSpeed random in [0.9, 1.1]
}
```

`PitchVariation` is the half-width of a uniform random range centred on 1.0. Sounds without it play at exactly `PlaybackSpeed = 1`.

### `SoundManager.luau`

- `--!strict` at top; all `table` annotations replaced with real types (`SoundEntry`, property dictionaries).
- Instance names (`Sounds`, `SFXGroup`, `BackgroundGroup`, `SFX1`, `LocalSound`, `MainSound`) become module-level `UPPER_SNAKE_CASE` constants.
- One module-level `Random.new()` used for all pitch rolls.
- **`PlaySFX1(name)`** — clones the `SFX1` template (inherits its `SoundGroup`), applies entry props, sets `PlaybackSpeed = 1 + rng:NextNumber(-v, v)` when `PitchVariation = v` is present, calls `:Play()`, destroys the clone via `Ended:Once`.
- **`PlayLocalSound(name, instance)`** — early-return removed. Same clone-per-play flow using the `LocalSound` template (keeps `RollOffMaxDistance = 30` for 3D falloff), parented to the target instance. The existing `Ended:Wait()` (an undeclared yield) is replaced with `Ended:Once(destroy)` so the function returns immediately.
- **Looped guard:** if a `SoundEntry` has `Looped = true`, the one-shot paths `warn(...)` and return without playing — a looped clone never fires `Ended` and would leak. Looped audio belongs in `PlayMainSound`.
- **Leak safety net:** in addition to `Ended:Once`, each clone gets `Debris:AddItem(clone, 10)` so a sound that never loads (bad asset ID, network failure) cannot accumulate instances.

## Error Handling

- Unknown sound name: keep erroring loudly (current `setProp` errors on nil) — a typo'd enum-less string should fail fast in development.
- Bad/unloaded asset: covered by the `Debris` fallback; no crash, instance reclaimed within 10 s.
- Looped entry through a one-shot path: `warn` + no-op (see above).

## Testing (manual, per project standards)

1. Spam-trigger one SFX ~10× within a frame → all plays audible, pitches audibly vary (with `PitchVariation` set).
2. Inspect `workspace.Sounds` in Explorer after sounds finish → no lingering clones.
3. Entry with `Looped = true` through `PlaySFX1` → warning in output, nothing plays, no leak.
4. `PlayLocalSound` on a moving instance → sound is positional and overlapping plays coexist.
