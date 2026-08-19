# ADR-006: Chamber Lockers (Solid Grid Carve + Pure Concealment Resolution)

Date: 2026-08-19
Status: Accepted
Design source: `design/gdd/chamber-lockers.md`

## Context

The chamber hunt (ADR-004) gave the monster patrol, sight, a proximity sense,
and a rush. What it never gave the survivor is a way to *end* a chase. Breaking
line of sight starts an `Investigate` that runs for `LoseSightGraceSeconds`
toward your last known position, and until it expires the only tool you have is
running — against a monster whose rush speed is tied to your sprint speed, so
you can hold distance but never gain any.

Hiding needs a place to happen and a rule for when it works.

The naive version is a locker that makes you invisible on command. That is a
dominant strategy: dive into the nearest cabinet the instant you round a
corner, every time, forever. The system is only interesting if concealment can
be earned and can fail.

## Decision

### 1. Lockers are planner-owned and carved out of `plan.walkable`

`ChamberPlanner` places lockers (deterministic per seed, same greedy max-min
spread as relays) and sets `walkable[y][x] = false` for each locker cell.

This is deliberately the opposite of the rule any *scenery* pass should follow.
Scenery wants `CanCollide = false` and must not touch `plan.walkable`, because
the planner is the single source of truth for where things can walk and see: a
solid prop the planner cannot see is either a trap or cover that stops bodies
but not sight.

A locker is not scenery — it is cover with a player inside it, so both of those
failure modes become intolerable:

- If the cell stays walkable, `ChamberNav.findPath` will route the monster
  **through** the locker and through the body of the person hiding in it.
- If the cell stays walkable, `ChamberNav.hasLineOfSight` will see **through**
  a steel cabinet — the "I hid behind the tank and it saw me" failure, except
  the player is *inside* the thing rather than behind it.

Carving the cell makes pathing and sight agree with the geometry, for free, and
buys no new invariant for future code to violate.

Two mechanisms make the carve safe:

- **Wall rendering.** `ChamberBuilder` greedy-merges walls from
  `not plan.walkable` minus an exclusion list. That list already exists for the
  exit alcove; locker cells join it, so the wall pass leaves a recess rather
  than burying the locker in a solid block.
- **Connectivity.** Each carve is BFS-validated and reverted if it would split
  the walkable raster. A locker can be skipped; a plan is never rejected for
  one. (`pickWallCell` already requires a solid outward neighbour, so doorway
  crossings were never candidates.) Mutation testing showed this check cannot
  currently fire — rooms rasterize as solid rectangles, corridors only add
  cells, so a room-edge cell always keeps interior neighbours. It is kept
  anyway: it costs 7 BFS per plan and the failure it guards against is an
  unreachable relay, which is an unwinnable run.

### 2. Concealment resolution is pure, and reuses the alert state that already exists

`LockerHideRules` (ReplicatedStorage, no Roblox instance dependencies, in the
same family as `MonsterSpeedRules` and `RelayHungerRules`) answers two
questions:

```
resolve(isSensedByMonster, alertMode, lockerPosition,
        huntedPosition, isHuntedPositionReached, searchRadiusStuds?)
    -> "Concealed" | "Compromised"
```

One function, evaluated at two moments — as the door closes, and again on every
think tick while somebody is inside — because "seen entering" and "searched out"
are the same question asked at different times. Everything it needs is state the
think loop already maintains. No second memory timer was added.

The rejected alternative was an explicit per-player `lastSensedAt` in
`ChamberMonsterServer`, with a hide inside `MemorySeconds` counting as
compromised. It is more tunable, but it introduces a second decay timer running
alongside `LoseSightGraceSeconds` with no defined precedence between them — and
worse, it hides the rule from the player. "How long until it forgets me" is not
something a countdown they cannot see can teach.

Deriving compromise from `Investigate` instead means the rule is legible in
world space: the monster searches where it lost you, so do not hide there. The
player can watch that happen and learn it.

### 3. The hidden flag lives in `PlayerStateServer`, not in the locker module

`ChamberLockerServer` owns the locker handles, occupancy, and the rattle. It
does **not** own the hidden flag. That lives on the player record in
`PlayerStateServer` (`setHidden` / `isHidden`).

The reason is a require cycle: the rip-out needs `PlayerStateServer.applyHit`,
so `ChamberLockerServer` must require `PlayerStateServer`. Had the flag lived
in the locker module, `PlayerStateServer` would have had to require back into
it to answer "can this player be hit?".

Siting it in `PlayerStateServer` also collapses damage immunity to a single
guard at the top of `applyHit`. Contact damage, Laser Eye, Bomb Belly, tar, and
every attack not yet written are all covered by that one early return, instead
of by a check that each attack path has to remember to make.

Perception immunity is the mirror of it: one `isHidden` skip inside
`collectSensedPlayers`. Because the Third Eye calls that same function with a
different `senseConfig`, the eye is blind to concealed players without a line
of code of its own.

### 4. The rattle is an attribute, not replicated animation

A compromised locker publishes `Attribute.LockerState`; clients animate the
shaking door and the camera shake locally. This follows `Attribute.RelayCalling`
exactly — the whole room sees the tell without the server animating replicated
parts every frame.

Bailing out needs no special handling on the monster's side: the player is
ejected 4 studs from a monster whose `ProximitySenseRadiusStuds` is far larger,
so the next think tick senses them and the chase resumes through the ordinary
path.

## Consequences

**Good:**

- Sight, pathing, and collision agree about lockers, with no new invariant.
- Damage immunity and perception immunity are each exactly one guard, at the
  choke points every current and future attack already flows through.
- Concealment rules are headlessly unit-testable.
- Hiding has a teachable counterplay (break sight, *then* gain distance) rather
  than a hidden timer.

**Bad / accepted:**

- Lockers are rooms-only. Corridors are 8 studs wide; a recess would leave a
  4-stud squeeze against a 7-stud-wide monster torso. Corridor hiding, which is
  the more evocative version, is cut.
- A chamber can ship with fewer than `LockerCount` lockers when rooms are
  scarce or a carve is reverted — a locker is never placed in a relay room to
  make up the count. Accepted over rejecting otherwise-valid plans, and over
  putting cover next to an objective that is supposed to be exposed.
- Concealment is evaluated once at door-close. A monster that saw nothing
  cannot be made suspicious by anything that happens afterward — there is no
  noise model to give it one.
- Hiding can stall a run indefinitely. It cannot win one (clearing requires
  touching the exit), so this is a stalemate, not an exploit.

## ADR Dependencies

- **ADR-003** (chamber generation, planner/builder split): lockers are placed
  by the planner and are the first feature to WRITE to its walkable raster.
- **ADR-004** (monster perception): concealment is expressed entirely in terms
  of that ADR's alert modes and last-known position; `MonsterSenses` itself is
  untouched, the skip happens in its caller.
- **ADR-001** (server-authoritative state): the hidden flag, occupancy, and the
  rip-out are all server-side; the client is told through one replicated
  attribute and asks to leave through one remote.

## Engine Compatibility

Roblox / Luau `--!strict`. Uses `ProximityPrompt` holds, instance attributes for
replicated state, `ContextActionService` for the get-out input, an anchored
`HumanoidRootPart` to pin the occupant, and `LocalTransparencyModifier` so the
occupant's own body does not block their view out of the slit. All long-standing
API; nothing version-sensitive.

## GDD Requirements Addressed

`design/gdd/chamber-lockers.md` — Detailed Rules §3.1–3.5 (placement, the carve,
concealment, the rattle, use), Formulas (locker spread, search-out test,
time-to-consequence), Acceptance Criteria 1, 2 and 4 (automated in
`ChamberPlanner_generation_test` and `LockerHideRules_logic_test`) and 3, 5, 6
(Studio verification).
