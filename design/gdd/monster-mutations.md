# Monster Mutations (The Vote Pool)

**Status:** All three batches implemented — the pool is 9 mutations (Laser Eye, Rocket Legs, Bomb Belly, Tar Glands, Iron Lung, Overclocked Legs, Static Hide, Relay Hunger, Third Eye).
**Depends on:** `design/gdd/monster-in-chamber.md`, `design/gdd/procedural-chamber.md`
**Code:** `MonsterGame/MutationId.luau`, `MutationInfo.luau`, `MutationKind.luau`,
`MutationRules.luau`, `pickVoteOptions.luau`, per-mutation rule modules

---

## 1. Overview

Every chamber opens with a public vote that bolts one more mutation onto the
monster that is about to hunt you. The original three mutations (Laser Eye,
Rocket Legs, Bomb Belly) are all the same *kind* of thing — a telegraphed shape
you step out of — so the ballot only ever asked "which shape do you want to
dodge". This document widens the pool with mutations that attack the player's
*systems* instead of their Integrity: the flashlight, the stamina bar, the relay
objective, and the monster's own sightlines.

Mutations now come in two kinds. **Attack** mutations install a telegraphed
attack and take part in the attack rotation. **Passive** mutations change the
monster or the chamber permanently and never fire anything. Every ballot
contains at least one of each, so a vote is always a trade between different
kinds of pressure rather than a choice of three ways to be shot at.

## 2. Player Fantasy

The vote is the joke of the game: you are building the thing that will hunt you,
in public, with your name on it. That only lands if the choice is genuinely
hard. Two failure modes to design against:

- **Least-bad picking.** When every option is pure punishment, the vote becomes
  damage control and the tie rule (lower danger wins) does the deciding. At
  least one card on the table should be *tempting* — scarier monster, but it
  hands the group something they want.
- **Same-shape fatigue.** Three dodge-the-shape attacks read as one mechanic
  with three skins. Pressure on light, breath, and progress feels like three
  different monsters.

The fantasy of a Passive is dread that never switches off: there is no telegraph
to survive, the whole chamber is just worse now, and you voted for it.

## 3. Detailed Rules

### 3.1 Kinds and the ballot

- Every mutation declares a `kind` in `MutationInfo` (`MutationKind.Attack` or
  `MutationKind.Passive`).
- Anything that schedules an attack filters the installed list through
  `MutationRules.getAttackIds()`. Passives are never scheduled, and a monster
  with only passives installed simply never telegraphs.
- Each chamber draws a fresh ballot of `CHAMBER_VOTE_OPTION_COUNT` (3) mutations
  from the pool, excluding anything already installed (`pickVoteOptions`):
  - at least one Attack and at least one Passive when the ballot has 2+ slots;
  - remaining slots filled at random;
  - final order shuffled, so card position tells you nothing;
  - fewer candidates left than slots → all of them are offered; exactly one
    left → it auto-attaches ("THE LAB MADE IT WORSE").
- The ballot RNG is the run's RNG, so a run's ballots are reproducible from its
  seed.
- Danger stars, counterplay line, and colour still come from `MutationInfo`;
  passives show `GameString.PassiveVerb` ("ALWAYS ON") where an attack names its
  action.

### 3.2 Overclocked Legs — Passive, Danger 3 (implemented)

Piston shins and two venting stacks. **It chases faster than you can sprint, but
it cannot hold the pace.**

- While chasing, it moves at `ChaseSpeedStuds` (25) — above the player sprint
  (20) and above a Rocket Legs chase (15.6).
- Chasing burns a heat budget of `VentAfterChaseSeconds` (8s), one second per
  second (`OverclockRules`).
- Budget empty → it **vents**: stops dead for `VentSeconds` (3s). While venting
  it does not move, does not turn, and fires no attacks. Steam shows at both
  stacks, the piston glow goes dark, and a growl plays positionally.
- Not chasing (Patrol / Investigate) refills the budget at
  `BudgetRegenPerSecond` (2s of budget per second), so breaking sight buys back
  part of its next sprint but a two-second corner is not a full reset.
- The vent always runs its full length, even if it can see you the whole time.
- **Speed sources never stack**: the fastest single source wins, so Overclocked
  Legs replaces the Rocket Legs multiplier rather than compounding with it.
- Counterplay: "YOU CANNOT OUTRUN IT — OUTLAST IT." Chases become a rhythm —
  survive the sprint, use the vent window to move or press a relay.

### 3.3 Static Hide — Passive, Danger 2 (implemented)

Matte, near-black plates over torso and skull. **Its hide drinks light.**

- Inside `CorruptRadiusStuds` (25) of the monster, every survivor's flashlight
  degrades with proximity: beam throw falls toward `MinRangeFraction` (0.4) and
  brightness toward `MinBrightnessFraction` (0.45), with a flicker at
  `FlickerHz` (9).
- While the monster is actively chasing *that holder* (their replicated
  `Attribute.MonsterAlert` is `Chase`), the flicker becomes a strobe at
  `ChaseFlickerHz` (18) and the deepest troughs cut the bulb out entirely
  (`BlackoutSeverity`).
- `BaseDipFraction` (0.35) of the effect is constant rather than flicker, so
  proximity alone dims the beam even at the wave's brightest instant.
- The effect applies to **every** rig, so a teammate's beam stuttering across
  the room is information about where the monster is.
- Rendered entirely client-side from data every client already has (the rig's
  world position, the holder's alert attribute) — no remotes, and the curve is
  pure and deterministic (`StaticHideRules`), so every client watching the same
  holder sees the same beam.
- Counterplay: "YOUR TORCH DIES NEAR IT." Stop trusting the beam and move
  between the chamber's lamp pools — and read the flicker as a proximity
  warning you would not otherwise have.

### 3.4 Tar Glands — Attack, Danger 2 (implemented)

Two heavy sacs low on the flanks. **It puts sprint-denying tar on your floor.**

- Fires from the chase, on `Monster.TarIntervalSeconds` (7s), needing grid line
  of sight and a target within `Monster.TarRangeStuds` (40).
- The sacs swell for `AnticipationSeconds` (0.5s), then a patch lands on the
  floor under up to `SoloPatchCount`/`GroupPatchCount` (1 solo, 2 in a group)
  randomly chosen active players. Patches are placed where players *were* and
  never follow them afterwards, exactly like Bomb Belly's markers.
- Patches keep `PatchMinSeparationStuds` (12) apart, so the way out of one pool
  stays readable.
- A patch costs **no Integrity**. Standing in one refuses sprint entirely, and
  the refusal lingers `SprintLockLingerSeconds` (2s) after stepping clear — so
  charging through a pool is worse than walking around it. The bar itself keeps
  regenerating; you simply cannot spend it.
- Radius `PatchRadiusStuds` (9), lifetime `PatchLifetimeSeconds` (12s) plus a
  `PatchFadeSeconds` (1.5s) fade. The lock is live from the frame the patch
  spawns, even while the visual is still growing in.
- The patch test is flat-radius with a `PatchHeightToleranceStuds` (8) vertical
  slack, so a patch only grabs the floor it is on.
- Patches are non-collidable, glossy, and lighter at the rim — the rim is what
  tells a player standing *in* the pool which way is out.
- **Replication:** the server owns the patches (`TarPatchServer`) as ordinary
  replicated Parts in one named Workspace folder; each client tests its own
  character against that folder (`TarRules`, `StaminaClient`). No remote, and
  consistent with stamina being simulated client-side everywhere else.
- HUD: the stamina bar turns tar-grey while the lock holds — the bar can be full
  and still refuse, so the colour is the only thing that explains it.
- Counterplay: "WALK AROUND THE TAR."

### 3.5 Iron Lung — Attack, Danger 2 (implemented)

A cracked-open ribcage around a throat sac that lights when it screams.
**Acquiring you IS the attack.**

- Fires on the `Patrol`/`Investigate` → `Chase` transition — the same instant the
  chase stinger plays — on its own `Monster.ScreamCooldownSeconds` (12s), so a
  monster losing and re-finding you across a doorway cannot scream every other
  second.
- No telegraph and nothing to dodge. Two effects land at once:
  - **Breath:** every player within `ScreamRadiusStuds` (60) loses
    `StaminaDrainFraction` (0.5) of *whatever is left* in their bar, and regen is
    held off for `Stamina.RegenDelaySeconds`. Draining to empty trips the normal
    exhaustion lockout, exactly as sprinting dry would. Walls do not stop it —
    the check is distance only, on purpose.
  - **Exits:** every open or part-open door within `DoorSlamRadiusStuds` (45)
    slams shut in `DoorSlamSeconds` (0.35) — except any door with a player within
    `DoorSlamPlayerClearanceStuds` (6), which is left alone. A slammed door
    becomes solid only when it lands, never mid-travel, and hands its interaction
    prompt back so it can be opened again.
- Costs no Integrity: what it takes is the sprint you were about to spend and the
  route you were about to take.
- **Replication:** the doors are the server's business; the breath rides
  `RemoteEvents.MonsterScream` (origin, radius, drain fraction) and each client
  applies it to its own bar. The server stays the authority on tuning even though
  the client does the arithmetic.
- Feedback: a banner ("IT SCREAMED" / "YOUR BREATH IS GONE AND THE DOORS ARE
  SHUT") for anyone inside the radius, plus the throat sac lighting the chest for
  `IRON_LUNG_FLARE_SECONDS` (0.8s) and several doors slamming at once.
- Counterplay: "SPEND YOUR SPRINT BEFORE IT SCREAMS."
- Audio TODO: no dedicated scream asset yet, so the existing chase stinger plus
  the door slams carry it. Worth a real scream when one is sourced.

### 3.6 Relay Hunger — Passive, Danger 3 (implemented)

A feeding claw and a lit intake maw. **It can undo your work.**

- Only while **prowling** (`Patrol`): chasing and investigating take priority, so
  it never gives up a hunt to go eat a relay.
- Standing within `DrainRadiusStuds` (10) of a relay the group has already
  pressed, it works on that relay for `DrainSeconds` (8s). At the end the relay
  flips back to red and the relay count drops.
- **Watching it saves your work.** Any player with grid line of sight to the
  monster interrupts the drain, and the hold restarts from **full** — there is no
  partial credit. Distance is deliberately not part of the check: if you can see
  it down a corridor, you have saved the relay.
- Moving to a different relay also restarts the hold, so it cannot bank progress
  across the chamber.
- While it is making progress the relay's light goes **amber** (still savable)
  rather than green; the light returns to green the instant it is interrupted.
- Guardrails, so a run always converges:
  - one relay at a time (it can only stand in one place);
  - `MaxDrainsPerChamber` (2) hard cap per chamber, reset on entering the next;
  - **nothing at all once every relay is pressed** — with the exit open, progress
    is locked in and the final stretch can never be taken back;
  - a relay drained back to red keeps its interaction prompt, so the group can
    simply press it again.
- Patrol priority: a drainable relay outranks the patrol circuit as a goal, so
  with this installed the monster naturally camps the work you have done.
- Feedback: a loud banner ("IT UNDID A RELAY" / "RELAYS n/5 — GO BACK") the
  moment a relay is lost — without it, players walk to an exit that never opens.
  It rides the existing chamber snapshot, so no new remote.
- Ownership: the brain decides *when* a drain finishes and fires `relayDrained`;
  `ChamberServer` owns the un-press and the tally, so lights and count can never
  desync.
- Counterplay: "DON'T LEAVE A RELAY BEHIND."

### 3.7 Third Eye — Passive, Danger 3 (implemented)

An **empty** socket and stalks on the skull — the eye that belongs in it is
somewhere else. **Whatever the eye sees, the body chases.**

- A separate rig (`ThirdEyeRig`) detaches from the body when the hunt begins, so
  players see where it came from, then flies off on its own patrol.
- It watches a *different* room from the body: the farthest room still worth
  guarding that the body is not already heading for. When it arrives it moves on
  to the next one, forever. It only shares the body's room when that is the only
  candidate left.
- It follows the same `ChamberNav` grid paths as the body and the same grid line
  of sight, so **walls and closed doors hide you from it exactly as they hide you
  from the monster** — the perception contract players have already learned still
  holds.
- Its own eyes, though: `SightConeDegrees` (150 — nearly all-round) but only
  `SightRangeStuds` (40, against the body's 55), and
  `ProximitySenseRadiusStuds` (7). It cannot be flanked; it can be outranged.
- `SpeedStuds` (8) is below the player walk speed (10), so you can always leave
  it behind on foot.
- Anything it perceives goes straight to the body: the body enters `Chase` and
  paths to that player's position even with no sight of them itself. The body's
  own eyes win when it has someone; otherwise it takes the eye's target and comes
  running blind. Eye-spotted players get the normal red alert tell, so being seen
  is never silent.
- Iris tell: amber while searching, red the instant it has someone — and it
  carries a light, so the eye is visible in the dark before it is close.
- Indestructible on purpose: the counterplay is knowing where it is, not removing
  it. It keeps moving while the body is mid-attack or venting, which is the whole
  reason to have it.
- Counterplay: "THE EYE IS WHERE IT ISN'T."

## 4. Formulas

**Ballot size:** `min(CHAMBER_VOTE_OPTION_COUNT, #pool − #installed)`, with the
kind guarantee applied first.

**Monster chase speed (studs/s):**

```
base       = Monster.WalkSpeedStuds                               -- 13
base      *= Monster.RocketSpeedMultiplier   if Rocket Legs       -- ×1.2
chasing:   speed = max(base, OverclockedLegs.ChaseSpeedStuds)     if Overclocked
otherwise: speed = base × Monster.PatrolSpeedMultiplier           -- ×0.72
venting:   speed = 0
```

**Overclock cycle (per think tick, `delta` clamped to 0.5s):**

```
venting:      ventRemaining -= delta;  ventRemaining <= 0 -> cool, budget = max
chasing:      budget -= delta;         budget <= 0        -> vent, ventRemaining = VentSeconds
not chasing:  budget  = min(max, budget + BudgetRegenPerSecond × delta)
```

Time to force a vent from full, chasing continuously: `VentAfterChaseSeconds` =
8s. Time to refill a fully spent budget while prowling:
`VentAfterChaseSeconds / BudgetRegenPerSecond` = 4s.

**Tar sprint lock (per frame, `delta` clamped to 0.25s):**

```
in tar:   lockRemaining  = SprintLockLingerSeconds        -- held, never ticking down
clear:    lockRemaining  = max(0, lockRemaining - delta)
sprint refused while lockRemaining > 0
in patch = |y - patchY| <= PatchHeightToleranceStuds  AND  flatDistance <= PatchRadiusStuds
```

**Iron Lung scream:**

```
affected   = flatDistance(player, monster) <= ScreamRadiusStuds        -- no line of sight
stamina    = max(0, stamina x (1 - clamp(drainFraction, 0, 1)))
slam door  = not closed
             AND flatDistance(door, monster) <= DoorSlamRadiusStuds
             AND no player within DoorSlamPlayerClearanceStuds of the door
```

**Relay Hunger drain (per think tick, `delta` clamped to 0.5s):**

```
canDrain      = drainsUsed < MaxDrainsPerChamber
                AND relaysPressed > 0
                AND relaysPressed < relayTotal          -- exit open: never
at a relay    = prowling AND flatDistance(monster, nearest pressed relay) <= DrainRadiusStuds
watched       = any active player has grid line of sight to the monster
not at one, watched, or a different relay than last tick:
                holdRemaining = DrainSeconds            -- full reset, no partial credit
otherwise:    holdRemaining -= delta;  <= 0 -> relay flips red, drainsUsed += 1
```

**Third Eye:** same `MonsterSenses.canSense` geometry as the body, with
`GameConfig.ThirdEye` substituted for `GameConfig.Monster`:

```
sensed = hasGridLineOfSight
         AND ( flatDistance <= ProximitySenseRadiusStuds
               OR ( flatDistance <= SightRangeStuds
                    AND angleToTarget <= SightConeDegrees / 2 ) )
body target = own sensed target, else the eye's sensed target
```

**Static Hide beam (per rig per frame):**

```
proximity  = clamp(1 − distance / CorruptRadiusStuds, 0, 1)          -- 0 outside
hz         = isChaseAlert and ChaseFlickerHz or FlickerHz
wave       = 0.5 × (sin(t·hz·2π) + sin(t·hz·2π·0.37))                -- −1..1
dip        = clamp((1 − wave) / 2, 0, 1)                             -- 0 brightest .. 1 darkest
severity   = proximity × (BaseDipFraction + (1 − BaseDipFraction) × dip)
range      = 1 − severity × (1 − MinRangeFraction)
brightness = 1 − severity × (1 − MinBrightnessFraction)
brightness = 0   if isChaseAlert and severity >= BlackoutSeverity
```

Two summed sines at an incommensurate ratio (0.37) read as an unstable bulb; one
alone reads as a metronome.

## 5. Edge Cases

- **No attack installed.** A run whose votes all went passive has an empty
  attack rotation. The arena survival loop rides the timer out instead of
  indexing a nil runner; the chamber hunt simply never telegraphs (contact
  damage and doors stay live).
- **Newest-attacks-first.** The "newest mutation attacks first" rule only
  applies when the newest install can actually attack; a passive install leaves
  the rotation to normal alternation.
- **Pool exhausted.** More chambers than pool entries → later chambers get an
  empty ballot and no vote; the monster keeps what it has.
- **Speed stacking.** Rocket Legs + Overclocked Legs does not compound (max, not
  product), so a chase never becomes unreadably fast.
- **Vent during an attack.** Attacks are gated on not venting, and a running
  attack holds its own movement lock, so the two cannot fight over the rig.
- **Lag spike.** Every rule module clamps its step (0.5s / 0.25s), so one long
  frame can neither burn a whole budget, swallow a vent, nor clear a tar lock.
- **Slammed door reopened.** `openDoor` now disables its prompt instead of
  destroying it, so a door Iron Lung slams can still be opened again (and
  `ChamberServer`'s connection to that prompt survives). Without this, a slam
  could seal a route permanently.
- **Player in a doorway.** Never slammed, so the scream can neither crush a
  player nor shut one into a room through the part they are standing in.
- **Slam vs slide.** A door already sliding is left alone, and a fully closed
  door is a no-op, so a slam can never fight a tween that is already running.
- **Tar under a venting monster.** Unrelated systems: tar patches persist
  through a vent, and a vent does not stop the sprint lock from expiring.
- **Tar while captured / between chambers.** Patches are cleared on hunt stop
  and on `placeDormant`, so tar never survives into the next chamber, and a
  captured player's lock lapses on its own.
- **Scream with no chamber built.** The breath half still fires (it only needs
  the monster's position); the door half no-ops when there are no handles.
- **Relay drained to zero.** `canDrain` refuses when nothing is pressed, so a
  chamber can never go below 0 relays, and the count is clamped at 0 anyway.
- **Relay drained as the last one is pressed.** `ChamberServer` ignores a drain
  once the exit is unlocked or the chamber is cleared, so a drain in flight at
  the moment the exit opens cannot close it again.
- **Drained relay must be re-pressable.** `markRelayPressed` now disables its
  prompt and way-finding highlight instead of destroying them, so an un-pressed
  relay is fully interactive again (and `ChamberServer`'s connection survives).
- **Lag spike during a drain.** The step clamps to 0.5s, so one long frame can
  never cost a relay.
- **Drain cap and chamber transitions.** The cap is per chamber and resets on
  `placeDormant`/`release`, so chamber 3 is exactly as dangerous as chamber 1 —
  not three times.
- **Third Eye with one room left.** `chooseEyeRoom` falls back to the body's own
  room rather than returning nothing, so the eye never stalls.
- **Third Eye path unreachable.** A failed BFS clears its room so it picks
  another next tick rather than hovering forever.
- **Third Eye across chambers.** The rig is destroyed on `placeDormant` and on
  hunt stop, and rebuilt at the next wake, so it never survives into a chamber it
  was not built for.
- **Third Eye during an attack or vent.** It moves on its own Heartbeat pass,
  outside the body's movement lock — deliberately, so the eye keeps watching
  while the body is busy.
- **Chamber-only attacks in the arena loop.** Tar Glands and Iron Lung live in
  `ChamberMonsterServer` and have no runner in `Attacks/`. The dormant arena
  rotation filters to attacks that actually have a runner, so flipping
  `UseChamberPrototype = false` cannot crash on a nil runner.
- **Monster absent (lobby, result).** Static Hide finds no rig and returns a
  clean beam rather than a divide-by-nothing; turning the passive off restores
  every rig's configured beam immediately instead of leaving one stuck dim.
- **Spectating.** Static Hide is computed per rig from that rig's holder, so a
  spectated teammate's beam behaves correctly on the spectator's screen.
- **Mid-run join / character respawn.** A fresh rig is built with configured
  values and picks the effect up on its next frame.

## 6. Dependencies

| System | Why |
|---|---|
| `monster-in-chamber.md` (ChamberMonsterServer, MonsterSenses) | Overclocked Legs reads Chase state and drives the vent from the think loop |
| `procedural-chamber.md` (ChamberBuilder, ChamberNav) | Batch 2–3 mutations touch doors, relays, and grid patrol |
| `MonsterRig` | Every mutation needs an oversized silhouette part set + its tell |
| `FlashlightClient` / `GameConfig.Flashlight` | Static Hide scales the configured beam values |
| `Attribute.MonsterAlert` | Static Hide's chase strobe; already published per character |
| `StaminaRules` / `StaminaClient` | Tar Glands refuses sprint; Iron Lung drains the bar — both applied client-side |
| `TarPatchServer` | Owns tar patch Instances, their lifetime, and chamber teardown |
| `ChamberBuilder.slamDoor` | Iron Lung's door half; needs the prompt to survive an open |
| `RemoteEvents.MonsterScream` | Carries the scream's origin, radius, and drain to clients |
| `UISurvivalHud.setStamina` | Tar-locked bar colour (a full bar that still refuses) |
| `ChamberBuilder.unpressRelay` / `setRelayDraining` | Relay Hunger's flip and its amber warning light |
| `ChamberServer` (`relayDrained` signal) | Owns the relay tally and the un-press; the brain only decides when |
| `ThirdEyeRig` | The detached eye's body, glide, and iris tell |
| `MonsterSenses.SenseConfigType` | Lets the eye reuse the body's perception geometry with its own numbers |
| `ChamberNav` | The eye paths on the same walkable grid as the body |
| `VoteServer` / `resolveVote` / `UIMutationVote` | Ballot presentation; the card layout now scales to N options |
| `GameLoopServer` | Owns the pool, the ballot draw, and the attack rotation |

## 7. Tuning Knobs

`GameConfig.TarGlands`

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `PatchRadiusStuds` | 9 | 6–14 | How much floor one patch denies |
| `PatchLifetimeSeconds` | 12 | 6–20 | How long a room stays compromised |
| `SprintLockLingerSeconds` | 2 | 1–4 | How much wading through costs |
| `AnticipationSeconds` | 0.5 | 0.3–1 | Warning before a patch lands |
| `GroupPatchCount` | 2 | — | Patches per drop with 2+ active players |
| `PatchMinSeparationStuds` | 12 | — | Keeps pools from merging into one blob |
| `PatchHeightToleranceStuds` | 8 | 5–12 | Vertical slack on the "in the tar" test |

`GameConfig.IronLung`

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `ScreamRadiusStuds` | 60 | 35–90 | How much of the chamber loses breath |
| `StaminaDrainFraction` | 0.5 | 0.3–0.8 | How hard the scream bites |
| `DoorSlamRadiusStuds` | 45 | 25–70 | How many exits it takes away |
| `DoorSlamPlayerClearanceStuds` | 6 | 4–10 | Safety margin around a player in a doorway |
| `DoorSlamSeconds` | 0.35 | 0.2–0.8 | Slam speed (a normal slide is `Chamber.DoorOpenSeconds`) |

Chamber cadence for both lives in `GameConfig.Monster`: `TarIntervalSeconds`,
`TarRangeStuds`, `ScreamCooldownSeconds`.

`GameConfig.RelayHunger`

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `DrainSeconds` | 8 | 5–15 | How long you can ignore it before losing a relay |
| `DrainRadiusStuds` | 10 | 6–16 | How obviously it has to be "at" the relay |
| `MaxDrainsPerChamber` | 2 | 1–4 | Worst case progress loss per chamber |
| `WarningLightRGB` | amber | — | The savable-state tell on the relay |

`GameConfig.ThirdEye`

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `SpeedStuds` | 8 | 5–12 | Keep below `Stamina.WalkSpeedStuds` (10) or it cannot be left behind |
| `SightRangeStuds` | 40 | 24–60 | How much of a room it covers |
| `SightConeDegrees` | 150 | 90–200 | How flankable it is |
| `ProximitySenseRadiusStuds` | 7 | 5–10 | Sneaking past it at close range |
| `HoverHeightStuds` | 7 | 5–10 | Readability over furniture and doorways |
| `RepathSeconds` | 0.75 | 0.5–1.5 | Responsiveness of its route |
| `BobStuds` / `BobSeconds` | 0.5 / 2.4 | — | Float animation only |

`GameConfig.OverclockedLegs`

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `ChaseSpeedStuds` | 25 | 21–30 | Must stay above `Stamina.SprintSpeedStuds` (20) or the mutation has no teeth |
| `VentAfterChaseSeconds` | 8 | 5–14 | How long a chase can last before the window opens |
| `VentSeconds` | 3 | 2–5 | Size of the player's opportunity |
| `BudgetRegenPerSecond` | 2 | 0.5–4 | How much breaking sight is worth |
| `VentSteamStuds` | 3.4 | 2–5 | Readability of the tell at distance |

`GameConfig.StaticHide`

| Knob | Default | Safe range | Effect |
|---|---|---|---|
| `CorruptRadiusStuds` | 25 | 15–40 | How early the warning arrives |
| `MinRangeFraction` | 0.4 | 0.25–0.6 | Worst-case beam throw |
| `MinBrightnessFraction` | 0.45 | 0.2–0.7 | Worst-case bulb |
| `FlickerHz` | 9 | 4–14 | Unease while it is not chasing you |
| `ChaseFlickerHz` | 18 | 12–30 | Panic rate while it is |
| `BaseDipFraction` | 0.35 | 0.2–0.6 | Constant share vs flicker share |
| `BlackoutSeverity` | 0.9 | 0.75–1 | 1 disables blackouts entirely |

Ballot: `CHAMBER_VOTE_OPTION_COUNT` and `CHAMBER_MUTATION_POOL` in
`GameLoopServer`.

## 8. Acceptance Criteria

Batch 1 (verifiable now):

1. A chamber ballot shows 3 evenly laid-out cards containing at least one Attack
   and at least one Passive; nothing already installed is ever re-offered.
   *(covered: `PickVoteOptions_logic_test`)*
2. Passives never appear in the attack rotation, and a passive-only monster
   never telegraphs and never errors. *(covered: `MutationRules_logic_test`)*
3. With Overclocked Legs installed, a sprinting player loses ground during a
   chase, and after ~8s of continuous chase the monster stops for ~3s with
   visible steam and an audible growl, dealing no attacks in that window.
   *(cycle covered: `OverclockRules_logic_test`; feel = Studio verification)*
4. Rocket Legs + Overclocked Legs together is no faster than Overclocked Legs
   alone.
5. With Static Hide installed, a player's beam visibly shortens and flickers as
   the monster closes, strobes with blackout blips while it chases them, and
   returns exactly to normal outside 25 studs. *(curve covered:
   `StaticHideRules_logic_test`; look = Studio verification)*
6. Teammates' beams show the same degradation from their own distance.
7. `selene src/` clean, `rojo build` succeeds, full unit suite passes.

Batch 2 (verifiable now):

8. With Tar Glands installed, a chased player gets a visible pool under their
   feet within ~0.5s of the sacs swelling, loses no Integrity, and cannot sprint
   while in it or for ~2s after — with the stamina bar reading tar-grey.
   *(lock + patch test covered: `TarRules_logic_test`)*
9. Two patches never overlap into one unreadable pool, and patches disappear
   after ~12s and never survive into the next chamber.
10. With Iron Lung installed, the moment it acquires a target every player within
    60 studs loses half their remaining stamina, sees the scream banner, and
    hears/sees nearby open doors slam — with no Integrity lost.
    *(range, drain, and slam rules covered: `IronLungRules_logic_test`)*
11. A door standing in a doorway is never slammed, and any slammed door can be
    opened again with its prompt.
12. Iron Lung cannot scream more than once every 12s no matter how often the
    monster loses and re-acquires a target.

Batch 3 (verifiable now):

13. With Relay Hunger installed, leaving the monster alone at a pressed relay
    turns that relay amber and then red after ~8s, dropping the relay count and
    firing the "IT UNDID A RELAY" banner; the relay can then be pressed again.
    *(guardrails covered: `RelayHungerRules_logic_test`)*
14. Keeping line of sight on the monster while it works resets the drain
    completely — the relay light returns to green and no progress is banked.
15. A chamber never loses more than 2 relays, and once all 5 are pressed nothing
    can be drained at all.
16. With Third Eye installed, an eye detaches from the body at wake, flies to a
    different room, and cannot be destroyed; it never sees through a wall or a
    closed door.
17. When the eye spots a player, that player gets the red alert tell and the body
    starts pathing to them from wherever it is — even with no sight of its own.
18. A walking player (10 studs/s) can leave the eye behind.
