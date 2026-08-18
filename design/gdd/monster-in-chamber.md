# Monster In Chamber (Full Game Loop)

Status: Approved (2026-08-18) · Owner: game-designer · Fuses the monster,
mutation voting, and survival rules into the procedural chamber run.
Depends on [procedural-chamber](procedural-chamber.md) (ADR-003); architecture
in ADR-004.

## 1. Overview

The full run becomes: lobby ready-up → three procedural chambers → result →
lobby. Each chamber opens with the monster standing dormant in its farthest
room while the group votes a mutation onto it (chambers 1–2; chamber 3
auto-attaches the last remaining part). After an assembly reveal and a
5-second wake countdown, the monster hunts: it pathfinds the maze toward the
nearest active player, slides doors open as it approaches, damages on
contact, and uses its installed mutations as chase attacks. Players must
still press all relays and escape the exit. Clearing all three chambers wins
the run; everyone captured fails it. A result screen frames the complete
monster either way.

## 2. Player Fantasy

"We armed the thing that is hunting us — and then we locked ourselves in a
maze with it." The dormant monster looms while you vote, making the choice
feel consequential and personal. The wake countdown converts the vote into
dread. During the hunt the maze flips meaning: corridors you mapped calmly
now have footsteps in them, doors you left open are escape routes, and the
relay you saved for last is in *its* half of the map. Blame is social and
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
- **Hunting:** the monster targets the nearest active (non-captured) player
  by walk distance, repathing every `RepathSeconds`. It moves at
  `WalkSpeedStuds` (below player speed 16 — outrunnable in the open, lethal
  in dead ends). Any closed door within `DoorOpenRadiusStuds` of the monster
  slides open (the lab obeys its creature; no hiding behind doors).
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
- **Movement:** per-frame (Heartbeat) glide along the smoothed path at
  `speed = WalkSpeedStuds × (RocketSpeedMultiplier if installed else 1)`;
  with defaults 13 × 1.2 = 15.6 — still below player 16, so a healthy
  player escapes in a straight chase but loses ground at corners. The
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
- **Target becomes captured mid-chase:** the monster retargets the nearest
  remaining active player on the next repath tick; if none remain the run
  has already failed.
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
  no attacks, no door-opening) until the wake countdown ends.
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
| `LaserSightRangeStuds` | 44 | 24–60 | Laser threat range |
| `LaserCooldownSeconds` | 7 | 5–12 | Laser frequency |
| `RocketSpeedMultiplier` | 1.2 | 1.1–1.45 | Post-Rocket chase speed (default keeps 13 × 1.2 < 16) |
| `DashMinRangeStuds` | 20 | 12–40 | How often dashes trigger |
| `DashCooldownSeconds` | 8 | 6–14 | Dash frequency |
| `BombIntervalSeconds` | 6 | 4–12 | Bomb pressure |

Attack telegraph times/radii reuse the existing `GameConfig.LaserEye/
RocketLegs/BombBelly` values (already tuned for readability).

## 8. Acceptance Criteria

Automated (TestEZ, blocking — `tests/unit/monstergame/`):

1. `ChamberNav.findPath` returns a path between any two walkable cells of a
   generated plan (20 seeds); every path cell is walkable and 4-adjacent to
   its neighbor; endpoints match the request.
2. `findPath` is deterministic for identical inputs.
3. `hasLineOfSight` is true along an unobstructed straight corridor and
   false through a wall cell; symmetric in its endpoints.

Manual / scripted playthrough:

4. Entering each chamber shows the vote with the dormant monster visible;
   nothing damages players until the wake countdown ends.
5. Chamber 3 skips the vote and auto-attaches the final mutation with a
   callout.
6. After the countdown the monster pursues, opens doors it approaches, and
   contact costs exactly 1 Integrity per protection window.
7. Installed mutations produce their telegraphed attacks during the hunt;
   only one attack telegraphs at a time.
8. All players captured → immediate Result (fail); clearing chamber 3 →
   Result (win); both show the full monster and return to the lobby via the
   button, with the monster reset for the next run.
