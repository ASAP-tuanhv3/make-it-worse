# ADR-004: Monster In Chamber (Grid Nav + Per-Chamber Vote Arc)

Date: 2026-08-18
Status: Accepted
Design source: `design/gdd/monster-in-chamber.md` (full-game wiring, 2026-08-18 session)

## Context

The chamber pivot (ADR-003) shipped traversal without a threat. The full game
puts the monster inside every chamber: dormant during an in-chamber mutation
vote, then hunting after a wake countdown. The monster must navigate
procedurally generated mazes, damage on contact, and fire its mutation
attacks — while reusing the already-shipped vote/assembly/capture/result
systems and staying verifiable under the headless test gate.

## Decision

### Own grid pathfinding (`ChamberNav`), not PathfindingService

The chamber plan's walkable grid is already a perfect nav mesh. A pure
module `ChamberNav` (ReplicatedStorage, same pattern as `ChamberPlanner`)
provides BFS `findPath` and Bresenham `hasLineOfSight` over that grid — 
deterministic, unit-tested headlessly, zero dependence on Roblox
PathfindingService (which requires world geometry baking, is asynchronous,
and cannot be covered by the blocking TestEZ gate). The grid is coarse
(4 studs) but the monster is 7 studs wide — cell-resolution paths are
adequate by construction.

### Server-driven kinematic monster, no Humanoid

`ChamberMonsterServer` (ServerStorage) drives the existing anchored-root
`MonsterRig` along `ChamberNav` waypoints from a single server loop
(~10 Hz): retarget nearest active player, repath on an interval, advance the
root CFrame at configured speed, auto-open doors within radius (reusing
`ChamberBuilder.openDoor`), apply contact hits through
`PlayerStateServer.applyHit` (new `HitCause.Monster`). No Humanoid, no
physics replication cost; clients see smooth interpolated movement of
anchored parts. Mutation attacks are simplified chamber-native
implementations (laser wedge / dash lane / bomb marker) that fire the
existing `MutationTelegraph` payloads — `AttackVisualsClient` renders them
unchanged because they are position-based. An attack lock guarantees one
telegraph at a time (brief rule 10.1 carried over).

### Arc rewiring inside the existing phase machine

Per chamber, `GameLoopServer` now runs: build + dormant monster → phase
`Chamber` (entry banner) → phase `Vote` (chambers 1–2; chamber 3
auto-attaches the remaining mutation) → phase `Assembly` (existing reveal on
the in-chamber monster) → phase `Chamber` + wake countdown → hunt until the
exit trigger or all-captured. The arena's Vote/Assembly/Result phases and
UI are reused verbatim rather than duplicated. On run end the monster
tweens to its arena containment for the existing result camera framing,
players return to the lobby under the Result screen, and `MonsterRig.reset`
clears mutations for the next run. Captured players continue to use the
arena Lab Jars while spectating (accepted reuse; see GDD edge cases).

## Consequences

**Positive**

- Nav and LOS logic land in the blocking unit gate; monster behavior bugs
  reduce to inspectable path/LOS data instead of engine pathfinding flakes.
- Full reuse of vote/assembly/capture/spectate/result — the fused game ships
  without duplicating any UI or player-state code.
- All pressure values live in `GameConfig.Monster`; the hunt is tunable
  without code changes.

**Negative / accepted trade-offs**

- BFS repaths ignore diagonal shortcuts and path smoothing — movement can
  look grid-square at corners (greybox-acceptable; smoothing is a polish
  item).
- Simplified chamber attacks diverge from the arena attack modules
  (`Attacks/*` remain arena-only); if the arena loop is ever revived the two
  implementations coexist.
- The monster ignores physics (anchored glide): it can brush through thin
  geometry edges without collision. Contact damage is radius-based, so
  gameplay is unaffected.

## ADR Dependencies

- **ADR-003** (chamber generation, planner/builder split): provides the
  walkable grid, doors, relays, exit, and chain flow this ADR occupies.
- **ADR-001** (server-authoritative snapshots): the hunt state, hits, and
  captures all flow through the existing snapshot/remotes.
- **ADR-002** (lobby ready-up): unchanged entry point of the loop.

## Engine Compatibility

Roblox / Luau `--!strict`. Uses task loops + `Workspace:GetServerTimeNow()`
for telegraph timing (as the arena attacks already do), CFrame updates on
anchored welded assemblies, and existing RemoteEvents. Deliberately avoids
`PathfindingService` and `Humanoid` for the monster. Nothing
version-sensitive.

## GDD Requirements Addressed

`design/gdd/monster-in-chamber.md` — Detailed Rules (dormancy, hunt, contact,
attacks, arc), Formulas (BFS/LOS/speeds), Acceptance Criteria 1–3
(automated) and 4–8 (scripted playthrough).
