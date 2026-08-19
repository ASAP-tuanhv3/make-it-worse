# Monster In Chamber (Full Game Loop)

Status: Approved (2026-08-18) · Revised 2026-08-18 (patrol/perception and
the eye tell: §§1–8) · Owner: game-designer · Fuses the monster, mutation voting,
and survival rules into the procedural chamber run.
Depends on [procedural-chamber](procedural-chamber.md) (ADR-003); architecture
in ADR-004.

## 1. Overview

The full run becomes: lobby ready-up → three procedural chambers → result →
lobby. Each chamber opens with the monster standing dormant in its farthest
room while the group votes a mutation onto it (chambers 1–2; chamber 3
auto-attaches the last remaining part). After an assembly reveal and a
5-second wake countdown, the monster wakes and patrols: it walks a circuit
of the rooms whose relays are still unpressed, and only chases once it
actually sees a player. Sight lost means it searches their last known
position, then goes back to patrolling. In every mode it slides doors open
as it approaches, damages on contact, and uses its installed mutations as
chase attacks. Players must
still press all relays and escape the exit. Clearing all three chambers wins
the run; everyone captured fails it. A result screen frames the complete
monster either way.

## 2. Player Fantasy

"We armed the thing that is hunting us — and then we locked ourselves in a
maze with it." The dormant monster looms while you vote, making the choice
feel consequential and personal. The wake countdown converts the vote into
dread. During the hunt the maze flips meaning: corridors you mapped calmly
now have footsteps in them, doors you left open are escape routes, and the
relay you saved for last is in *its* half of the map. Because it patrols the
relays you have not pressed, every remaining objective is a place you know
it will come back to — and because it only chases what it can see, there is
always a choice between the safe wait and the run for it.

The chase itself has a shape now: the moment it spots you is a moment, and
breaking line of sight buys hope rather than safety, because it still comes
to where you were. Blame is social and
funny: "YOU gave it Rocket Legs, now it outruns us."

## 3. Detailed Rules

- **Per-chamber sequence:** teleport in (monster dormant in the exit room) →
  vote → assembly reveal + harmless preview → "THE MONSTER WAKES IN 5" →
  5-second countdown → hunt begins. Relays/exit rules are unchanged from
  [procedural-chamber](procedural-chamber.md).
- **Vote options:** chamber 1: Laser Eye vs Rocket Legs. Chamber 2: Bomb
  Belly vs the chamber-1 loser. Chamber 3: no vote — the one remaining
  mutation auto-attaches with "THE LAB MADE IT WORSE" attribution. The
  monster keeps all parts across chambers; it resets only when the run ends.
- **Alert modes:** the monster is always in exactly one of Patrol,
  Investigate, or Chase (`MonsterAlertMode`); `MonsterSenses` owns every
  transition. It wakes into Patrol. Any closed door within
  `DoorOpenRadiusStuds` slides open in every mode (the lab obeys its
  creature; no hiding behind doors), and contact damage is live in every
  mode — walking into a patrolling monster still costs Integrity.
- **Perception:** a player is *sensed* when grid line of sight exists AND
  either they are inside the forward vision cone (`SightConeDegrees` total,
  centered on the monster's facing) within `SightRangeStuds`, or they are
  within `ProximitySenseRadiusStuds` regardless of facing (you cannot stand
  silently at its shoulder). Walls always hide: no line of sight, no
  sensing, at any distance. Captured players are never sensed.
- **Patrol:** with nobody sensed, the monster walks a circuit of the rooms
  containing relays that are still unpressed, always heading for the nearest
  room it has not yet swept this circuit; the circuit restarts when every
  room has been swept. Once all relays are pressed there is nothing left to
  guard, so the circuit becomes all relay rooms plus the exit room. On
  arriving it pauses `PatrolPauseSeconds` and turns in place at
  `PatrolScanDegreesPerSecond` — the scan is what catches players crossing
  behind it. It moves at `PatrolSpeedMultiplier` of its chase speed, so
  patrol reads as searching rather than charging. An unreachable patrol room
  is marked swept and skipped.
- **The tell:** an eye floats over the head of every player the monster can
  currently sense — wide open, alarm red, and pulsing. When it loses them it
  narrows, turns amber, and dims for as long as it is searching, then fades.
  It is drawn on every client for every player (including yourself), through
  walls, so being spotted is legible to the whole team: "it can see you, GO."
  The shared truth is one replicated attribute per character
  (`Attribute.MonsterAlert`, a `MonsterAlertMode` value, absent when the
  monster is unaware) written by the server — the same model the flashlight
  uses, so the tell costs no remotes and a client cannot fake being unseen.
- **Chase:** sensing any active player switches to Chase immediately,
  targeting the nearest sensed one and repathing every `RepathSeconds`. It
  moves at `WalkSpeedStuds` (below sprint speed 20 — outrunnable by a
  sprinting player, lethal to a walker and in dead ends). Mutation attacks
  fire **only** in Chase.
- **Investigate:** losing sight of the chase target switches to Investigate
  for `LoseSightGraceSeconds`, during which the monster walks to the target's
  last known position. **Relay holds enter this same mode from the other
  direction:** powering a relay takes a `Relay.HoldSeconds` hold that
  broadcasts the holder's position on its first frame, and the monster is
  called there with the longer `Relay.SummonGraceSeconds` window
  (`MonsterSenses.lure` + `ChamberMonsterServer.summonTo`; full rules in
  [procedural-chamber](procedural-chamber.md)). A called monster breaks off a
  patrol scan mid-turn, repaths immediately, answers audibly so the room can
  hear how far away it is, and **rushes** at `Relay.RushSpeedStuds = 20`
  instead of prowling — a tie with sprint speed, so sprinting holds distance
  but never gains any. The rush ends with the call. A live Chase outranks the call — it already has
  somebody and never hears the bell. Re-sensing anyone at any point resumes Chase. The
  grace expiring, or arriving at the last known position and finding nobody,
  drops it back to Patrol from wherever it is standing (a called monster ends
  the same way: it arrives, finds the relay room empty, and moves on) — after one last
  `PatrolPauseSeconds` sweep of its cone at the give-up point, so hugging a
  corner a few studs away is not a free escape. One corner is therefore
  never enough to shake it.
- **Contact damage:** an active player within `ContactRadiusStuds` of the
  monster loses 1 Integrity (`HitCause.Monster`), then has the standard
  protection window. Captured players are never targeted or hit.
- **Mutation attacks** (at most one attack active at a time; contact damage
  always live; every attack telegraphed with the existing shape language):
  - *Laser Eye* — with line of sight inside `LaserSightRangeStuds`: the
    monster stops, the eye charges, and a narrow wedge sweeps across the
    target's position. 1 Integrity on hit. Cooldown `LaserCooldownSeconds`.
  - *Rocket Legs* — passive `RocketSpeedMultiplier` to walk speed; when a
    straight clear lane of at least `DashMinRangeStuds` leads toward the
    target, telegraph a lane then dash it; wall-stun wobble afterwards.
    1 Integrity on hit. Cooldown `DashCooldownSeconds`.
  - *Bomb Belly* — while hunting, every `BombIntervalSeconds` the hatch
    opens and a bomb marker drops at the monster's position with the
    standard fuse/radius; explosion costs 1 Integrity inside the radius.
- **Capture and revival:** 0 Integrity → Captured (existing rules: spectate
  an active player, see the capturing cause). Clearing the chamber revives
  everyone with full Integrity for the next chamber. All players captured →
  the run fails immediately.
- **Run end:** clearing chamber 3 wins ("YOU SURVIVED YOUR IDEA"); failure
  shows "THE MONSTER YOU BUILT WON". Both show the Result screen with the
  full monster (moved to its arena containment for framing), contributors,
  and a BACK TO THE LOBBY button. Players are returned to the lobby when the
  result appears; the chamber is destroyed.

## 4. Formulas

- **Pathfinding:** breadth-first search over the chamber plan's walkable
  grid (4-neighbor), then string-pulled (`smoothPath`): only the farthest
  path cell still in line of sight of the previous kept cell survives, so
  the walk is straight segments instead of a grid staircase. Repath cost
  per tick ≤ gridCells² = 3600 cell visits — negligible at
  `RepathSeconds = 0.5`.
- **Line of sight:** supercover Bresenham traversal of the grid between two
  cells; sight exists iff every crossed cell is walkable, including both
  side cells of a diagonal crossing (the monster is wider than a corner
  gap). Used for path smoothing, the laser gate, and the dash-lane check.
- **Vision cone:** with `look` the monster's flat facing unit vector and
  `offset` the flat vector to the player, the player is inside the cone iff
  `look · offset̂ ≥ cos(SightConeDegrees / 2)`. Sensing is flat (Y ignored),
  so height never affects it. Full rule:
  `sensed = hasLineOfSight AND (distance ≤ ProximitySenseRadiusStuds OR
  (distance ≤ SightRangeStuds AND inside cone))`.
- **Alert transitions:** `sensed → Chase` (grace refilled to
  `LoseSightGraceSeconds`); `Chase AND NOT sensed → Investigate` (full grace,
  undiminished by the transition tick); `Investigate AND (grace ≤ 0 OR
  reached last known) → Patrol`; otherwise the mode holds and grace decays by
  the tick delta. Grace is 0 in every mode but Investigate.
- **Patrol goal:** the nearest room center (by flat distance) among rooms
  holding an unpressed relay and not yet swept this circuit; "reached" means
  within `PatrolArriveRadiusStuds`. With `RelayCount = 5` the circuit is at
  most 5 rooms, so a full sweep at 0.72 × 13 ≈ 9.4 studs/s over a 240-stud
  chamber is on the order of 1–2 minutes — comparable to the clear time,
  which is what makes an unpressed relay feel guarded rather than owned.
- **Movement:** per-frame (Heartbeat) glide along the smoothed path at
  `speed = WalkSpeedStuds × (RocketSpeedMultiplier if installed else 1) ×
  (PatrolSpeedMultiplier outside Chase)`;
  with defaults 13 × 1.2 = 15.6 chasing (below the 20 sprint, above the 10
  walk: a sprinting player escapes in a straight chase, a walker loses
  ground) and 15.6 × 0.72 ≈ 11.2 patrolling. The
  heading lerps toward the walk direction at `TurnSpeedDegreesPerSecond`
  (position stays exactly on the path; only the facing eases).
- **Contact hit rate:** `applyHit` protection (1.25 s) bounds damage to at
  most 1 Integrity per 1.25 s regardless of overlap time; time-to-capture
  from full health under permanent contact ≈ 2 × 1.25 s + ε ≈ 2.5 s.
- **Chamber clear time vs pressure:** minimum walking route (≈25 s pure
  walk, see procedural-chamber §4) is unchanged; the hunt adds detours, so
  expected clear time per chamber rises to ≈3–5 min with threat.

## 5. Edge Cases

- **Solo player:** votes lock early (existing solo rule); the hunt targets
  the only player; capture = instant run fail (all captured).
- **Target becomes captured mid-chase:** the captured player stops being
  sensed, so the monster retargets the nearest remaining *sensed* player on
  the next tick, or falls to Investigate/Patrol if it can see nobody. If
  none remain active the run has already failed.
- **Player hides and holds still:** hiding works — there is no hearing model
  and no omniscience. Break line of sight or stay outside the cone and the
  monster gives up after `LoseSightGraceSeconds`. Standing within
  `ProximitySenseRadiusStuds` is not hiding, however close to a wall. Hiding
  inside a *locker* is a separate, stronger thing — see `chamber-lockers.md`:
  a concealed occupant is skipped by `collectSensedPlayers` entirely, so
  neither range nor cone nor the Third Eye can reach them, and
  `PlayerStateServer.applyHit` refuses every hit while they are inside.
- **Two players sensed at once:** it chases the nearest sensed one; the
  other is free to press relays behind it. This is the intended team play.
  Both wear the eye, however — the tell reports what the monster can see, not
  who it picked, so the second player knows they are not safe either.
- **Player sensed while the monster is mid-attack:** the attack lock and
  movement lock are unchanged; perception keeps running, so the alert mode
  is already correct when the attack releases.
- **Patrol room unreachable:** a relay room with no BFS route (should not
  occur — the planner guarantees a connected raster) is marked swept and
  skipped, so patrol can never deadlock on it.
- **Player leaves mid-hunt:** removed from targeting on the next repath; if
  the server empties, the chain aborts and everything resets to Waiting.
- **Late joiner mid-hunt:** spawns at the chamber entrance with full
  Integrity, becomes a valid target (existing PlayerStateServer join flow).
- **Monster and exit alcove:** the monster never enters the alcove (it is
  not walkable in the plan); it cannot camp the trigger, only the exit room.
- **Captured player bodies:** captured players are stored in the arena Lab
  Jars (outside the chamber) while their camera spectates an active player —
  deliberate reuse; revisit only if it reads as a bug in playtests.
- **Vote during dormancy:** the monster is fully inert (no contact damage,
  no attacks, no door-opening, no perception) until the wake countdown ends.
- **All relays pressed:** patrol widens to every relay room plus the exit
  room, so the escape run is contested rather than free.
- **Attack fairness:** telegraphs never overlap (one attack lock); bombs use
  the standard fuse; the laser wedge is narrow (< 90°) and escapable by
  crossing it; every attack still leaves the standard protection window.

## 6. Dependencies

- **procedural-chamber.md / ADR-003:** chamber generation, relays, exit,
  chain flow — this document adds the occupant. `ChamberNav` consumes the
  plan's walkable grid.
- **PlayerStateServer:** integrity, protection, capture, revival (as-is).
- **MonsterRig:** monster body, mutation attachment, previews, movement
  primitives (as-is).
- **VoteServer / UIMutationVote / UIRunResult / CameraDirector /
  AttackVisualsClient:** vote, assembly, result, telegraph rendering (as-is;
  telegraph payloads are position-based and chamber-agnostic).
- **GameLoopServer:** owns the new per-chamber sequence.
- **AlertEyeClient / `Attribute.MonsterAlert`:** draws the eye tell from the
  per-character attribute the monster publishes. Purely presentational — the
  hunt is unaffected if it is removed.
- **monster-mutations.md:** the vote pool this hunt installs from. Passive
  mutations change this document's hunt directly (Overclocked Legs adds the
  chase-and-vent cycle to the think loop; Static Hide degrades flashlights),
  and the chamber-only attacks (Tar Glands, Iron Lung) are implemented in
  `ChamberMonsterServer` alongside the original three.
- **chamber-lockers.md** (dependent): a concealed player is skipped inside
  `collectSensedPlayers`, so both the body and the Third Eye lose them
  entirely. Compromise is defined in terms of this document's `Investigate`
  mode and last known position, and the monster is re-lured to a locker it has
  worked out — so anything here that changes what `Investigate` means, or when
  the last known position is cleared, changes when hiding works.
- **Future dependents:** difficulty escalation pass; sound pass.

## 7. Tuning Knobs

All in `GameConfig.Monster`. Safe ranges keep the hunt outrunnable.

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `WakeCountdownSeconds` | 5 | 3–10 | Dread beat after assembly |
| `WalkSpeedStuds` | 13 | 8–14 (< 16) | Base chase pressure |
| `TurnSpeedDegreesPerSecond` | 540 | 240–720 | Heading smoothness at corners |
| `RepathSeconds` | 0.5 | 0.25–1 | Chase accuracy vs cost |
| `ContactRadiusStuds` | 5 | 4–7 | Contact hit reach |
| `DoorOpenRadiusStuds` | 8 | 6–12 | How early doors yield to it |
| `SightRangeStuds` | 55 | 30–80 | How far a clear line gets you spotted |
| `SightConeDegrees` | 100 | 70–160 | Total forward cone; how flankable it is |
| `ProximitySenseRadiusStuds` | 9 | 6–14 | Close-range awareness (keep > `ContactRadiusStuds`) |
| `LoseSightGraceSeconds` | 4 | 2–8 | How long it pursues a lost target |
| `PatrolSpeedMultiplier` | 0.72 | 0.5–1 | Patrol pace vs chase pace |
| `PatrolArriveRadiusStuds` | 6 | 4–10 | "Reached" radius for patrol rooms and last known position |
| `PatrolPauseSeconds` | 1.2 | 0–3 | Scan beat on arriving at a patrol room |
| `PatrolScanDegreesPerSecond` | 70 | 30–140 | How fast it sweeps its cone while scanning |
| `Relay.SummonGraceSeconds` | 14 | 8–25 | How long a relay hold keeps it hunting that spot (must exceed `LoseSightGraceSeconds`) |
| `Relay.RushSpeedStuds` | 20 | 13–26 | Speed while answering a call; ties `Stamina.SprintSpeedStuds` |
| `LaserSightRangeStuds` | 44 | 24–60 | Laser threat range |
| `LaserCooldownSeconds` | 7 | 5–12 | Laser frequency |
| `RocketSpeedMultiplier` | 1.2 | 1.1–1.45 | Post-Rocket chase speed (default keeps 13 × 1.2 < 16) |
| `DashMinRangeStuds` | 20 | 12–40 | How often dashes trigger |
| `DashCooldownSeconds` | 8 | 6–14 | Dash frequency |
| `BombIntervalSeconds` | 6 | 4–12 | Bomb pressure |

Attack telegraph times/radii reuse the existing `GameConfig.LaserEye/
RocketLegs/BombBelly` values (already tuned for readability).

The eye tell has its own block, `GameConfig.AlertEye` — presentation only,
nothing here changes the hunt.

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `HeightStuds` | 3.1 | 2–4.5 | How far above the head the eye floats |
| `WidthStuds` | 2.4 | 1.6–3.5 | Eye size |
| `HeightScale` | 0.62 | 0.5–0.8 | Eye aspect (height as a fraction of width) |
| `MaxDistanceStuds` | 140 | 60–250 | How far away the tell is still drawn |
| `FadeSeconds` | 0.18 | 0.05–0.4 | Fade in/out and chase↔search blend time |
| `SearchOpenFraction` | 0.42 | 0.25–0.7 | How far the eye narrows while searching |
| `SearchAlpha` | 0.45 | 0.2–0.7 | How much it dims while searching |
| `PulseScale` | 1.14 | 1–1.3 | Chase pulse depth (1 = no pulse) |
| `PulseSeconds` | 0.9 | 0.4–2 | Chase pulse period |

Colors (`ChaseIrisRGB`, `SearchIrisRGB`, `ScleraRGB`, `PupilRGB`,
`OutlineRGB`) are in the same block.

## 8. Acceptance Criteria

Automated (TestEZ, blocking — `tests/unit/monstergame/`):

1. `ChamberNav.findPath` returns a path between any two walkable cells of a
   generated plan (20 seeds); every path cell is walkable and 4-adjacent to
   its neighbor; endpoints match the request.
2. `findPath` is deterministic for identical inputs.
3. `hasLineOfSight` is true along an unobstructed straight corridor and
   false through a wall cell; symmetric in its endpoints.
4. `MonsterSenses.canSense` is true for a player ahead within
   `SightRangeStuds` with line of sight, false without line of sight at any
   distance, false beyond `SightRangeStuds`, false directly behind, true
   directly behind inside `ProximitySenseRadiusStuds`, and flips exactly at
   the cone edge (one degree inside true, one degree outside false).
5. `MonsterSenses.step` starts on Patrol, enters Chase on a sense, enters
   Investigate with the full grace on losing sight, returns to Patrol when
   the grace expires or the last known position is reached, resumes Chase on
   re-sensing, and never mutates the state passed to it.

Manual / scripted playthrough:

6. Entering each chamber shows the vote with the dormant monster visible;
   nothing damages players until the wake countdown ends.
7. Chamber 3 skips the vote and auto-attaches the final mutation with a
   callout.
8. After the countdown the monster patrols between the rooms holding
   unpressed relays, pausing to scan at each, and does not walk at a player
   it has not seen. It opens doors it approaches in every mode, and contact
   costs exactly 1 Integrity per protection window.
9. Stepping into its cone in line of sight starts a chase within a tick;
   breaking line of sight sends it to the last known position and then back
   to patrol; re-entering its view during that search resumes the chase.
10. Being sensed puts a pulsing red eye over that player's head on every
   client, including their own; losing sight narrows and dims it to amber for
   the search, and it fades once the monster gives up. Every sensed player
   wears one, not only the one being chased.
11. Installed mutations produce their telegraphed attacks while it chases,
   and only then — a patrolling monster never telegraphs; only one attack
   telegraphs at a time.
12. All players captured → immediate Result (fail); clearing chamber 3 →
   Result (win); both show the full monster and return to the lobby via the
   button, with the monster reset for the next run.
