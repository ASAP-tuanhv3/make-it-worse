# Chamber Lockers (Hiding)

**Status:** Implemented — sparse wall lockers, sense immunity while concealed,
rattle-then-rip when found.

**Related:** `procedural-chamber.md` (§3 placement, §6 dependencies),
`monster-in-chamber.md` (§5 "Player hides and holds still" is superseded by §3.3
below), ADR-003 (chamber generation), ADR-004 (monster perception),
ADR-006 (this system).

> Lockers are the first and only feature that writes to `plan.walkable`. Any
> future pass that adds objects to a chamber should default to the opposite
> rule — non-colliding, raster untouched — unless it has a locker's reason.

## 1. Overview

Steel lockers are recessed into room walls across the chamber — roughly seven
per layout, spread as far from each other and from the relays as the geometry
allows. A survivor can climb into one. While concealed they cannot be perceived
by the monster or its Third Eye, and nothing in the game can damage them.

Concealment is not a switch you flip in front of the monster. A hide is
**compromised** if the monster could sense you at the instant the door closed,
or if you hid inside the area it is already searching. A compromised hide ends
with the monster at the door: it rattles for two seconds — your window to bail
out and run — and then rips you out for one Integrity.

Lockers are the chamber's only hard counter to a chase, and the price of using
one is that it only works if you had already broken away.

## 2. Player Fantasy

You are being hunted through a lab you do not know by something faster than you
are. You round a corner, break its sight, and keep running — because you know
that the first locker past the corner is exactly where it will look.

Three rooms later, lungs empty, you fold yourself into a cabinet and pull the
door shut. Through the slit you watch it come into the room. It stops. It turns.
It walks past you close enough to touch, and it does not know.

That is the fantasy: not safety, but *earned* safety. The locker rewards the
player who stayed calm enough to keep running when running felt worse than
hiding. And when you get it wrong, the door starts to shake, and you have two
seconds to decide whether to take your chances outside.

## 3. Detailed Rules

### 3.1 Placement

- `GameConfig.Chamber.LockerCount` (default 7) lockers per chamber, placed by
  `ChamberPlanner` — deterministic per seed, like relays.
- One locker per room, maximum. Rooms are chosen by the same greedy max-min
  walk-distance spread the relays use, **seeded with the relay rooms as
  existing anchors**, so lockers settle in the gaps between objectives rather
  than beside them.
- A locker never shares a room with a relay, ever. When free rooms run out the
  chamber gets fewer lockers instead — holding a relay is meant to be exposed,
  and cover beside the objective would undo the whole spread.
- The entrance room is excluded (spawn cover is worthless cover).
- If fewer eligible rooms exist than `LockerCount`, the chamber simply gets
  fewer lockers. This never invalidates a plan.
- Each locker mounts flush in a wall via the existing `pickWallCell` picker,
  which guarantees a solid cell behind it. Relay cells, the exit cell, spawn
  cells, and doorway crossings are excluded from candidacy.
- **Rooms only.** Corridors are `CorridorCells = 2` (8 studs); recessing a
  locker would leave a 4-stud squeeze, and the monster's torso is 7 studs wide.

### 3.2 Lockers are solid

Each locker's cell is carved out of `plan.walkable` before the plan is
returned. This is the load-bearing decision of the whole system, and it is the
opposite of how any *scenery* in the chamber should be handled — scenery must
stay non-colliding and off the raster, because a solid prop the planner cannot
see is either a trap or cover that stops bodies but not sight. A locker is not
scenery:

- `ChamberNav.findPath` routes the monster **around** the locker, so it cannot
  walk through the body of a hiding player.
- `ChamberNav.hasLineOfSight` treats the locker as opaque, which is what a
  steel cabinet is. Sight and collision agree.
- `ChamberBuilder` builds walls from `not plan.walkable` minus an exclusion
  list (already used for the exit alcove); locker cells join that list, so the
  wall pass leaves a recess and the locker model fills it.

A carve that would disconnect the walkable raster is reverted and that locker
is skipped, checked by BFS per carve, so a plan is never rejected for a locker.
Note that this check is currently **unreachable by construction** and is kept as
insurance: rooms rasterize as solid rectangles and corridors only ever add
cells, so a room-edge cell always retains interior neighbours, and doorway
crossings are excluded from candidacy anyway. It would start earning its keep
the moment room shapes stop being convex. The failure it guards against — an
unreachable relay, i.e. an unwinnable chamber — is severe enough to keep paying
7 BFS per plan for.

### 3.3 Concealment and compromise

Resolved by `LockerHideRules` (pure). A hide is **compromised** if either:

1. **Seen entering.** The monster (or its Third Eye) could sense the player at
   the instant the door closed.
2. **Searched out.** While the monster is in `Investigate`, on arriving at the
   position it is hunting, every occupied locker within
   `GameConfig.Locker.SearchRadiusStuds` of that position is opened.

Because `Investigate`'s target is the player's last known position, hiding in
the first locker after breaking sight lands inside the search radius. The
counterplay is to break sight **and then put distance between yourself and the
locker you intend to use**.

Otherwise the hide is **concealed**, and while concealed:

- `collectSensedPlayers` skips the player, so neither the monster nor the Third
  Eye can perceive them at any range, in or out of the vision cone.
- `PlayerStateServer.applyHit` refuses every hit: contact damage, Laser Eye,
  Bomb Belly, tar, falls. One choke point, so no future attack can leak
  through.
- The player is anchored inside the locker and does not collide with anything.

Concealment is evaluated once, at door-close. A monster that wanders in
afterwards without having seen the player enter does not find them.

### 3.4 The rattle

When a compromised locker is reached, it enters `Rattling`
(`Attribute.LockerState`, which clients animate locally — no per-frame server
replication, same pattern as `Attribute.RelayCalling`):

- **Bail** (the player's own input, `RequestLeaveLocker`) — ejected to the
  adjacent walkable cell, no damage. The monster is standing within
  `ProximitySenseRadiusStuds`, so the next think tick senses them and the chase
  resumes through the ordinary path. No special-case code.
- **Wait it out** — after `GameConfig.Locker.RattleSeconds` the player is
  ejected and then takes `applyHit(HitCause.Monster, lockerPosition)`: one
  Integrity, the standard fling, standard hit protection.

Ejection always precedes the hit, because a concealed player is immune (§3.3)
and the immunity clears on ejection.

### 3.5 Using a locker

- Entering is a `ProximityPrompt` hold of `GameConfig.Locker.EnterSeconds`
  (0.6) — a commitment, not a tap, consistent with doors and relays.
- Leaving is instant, on the player's own input.
- One occupant per locker. A second player sees an `OCCUPIED` prompt and
  cannot enter.
- Hiding at 1 Integrity is permitted. Being found there is a capture. That is
  the gamble, and it is the player's to take.

## 4. Formulas

**Locker room selection** (greedy max-min, `n` = `LockerCount`):

```
anchors_0  = { entrance room } + { rooms holding a relay }
candidates = { non-entrance rooms without a relay }

room_k     = argmax   ( min          walkDistance(a, r) )
             r in C   ( a in anchors_{k-1} )
anchors_k  = anchors_{k-1} + { room_k }
candidates = candidates - { room_k }

stop when k = LockerCount OR candidates is empty
```

`walkDistance` is BFS over `plan.walkable` between room centers — the same
metric and the same precomputed `roomDistance` maps the relay spread uses.
Candidates are consumed, never replenished: running out ends the loop with
fewer lockers rather than reaching into the relay rooms.

**Search-out test**, evaluated on arrival at the hunted position `H`:

```
found(locker) = occupied(locker)
            AND alertMode == Investigate
            AND hasArrived
            AND |flatten(locker.position - H)| <= SearchRadiusStuds
```

**Time-to-consequence when found:**

```
t_bail_window = RattleSeconds                        = 2.0 s
t_rip         = RattleSeconds                        = 2.0 s after arrival
integrity_cost(wait) = 1        integrity_cost(bail) = 0
```

A player who hides at full Integrity (3) and is found survives with 2 and a
live chase. A player who hides at 1 and waits it out is captured.

## 5. Edge Cases

- **Chamber teardown while occupied.** `ChamberServer.cleanup` ejects every
  hidden player before `ChamberBuilder.destroy()`. Without this an anchored
  character is left parented into a destroyed folder.
- **Player disconnects while hidden.** The locker is freed and the hidden flag
  dies with the player record; a pending rattle finds no occupant and stops.
- **Character removed while hidden** (respawn, round transition). The hide drops
  with the body: `CharacterRemoving` frees the locker and clears the flag.
  Without that the flag outlives the character that earned it and the player
  walks into the *next* chamber permanently unsensable and unhittable.
- **Captured player tries to hide.** Refused. They are anchored in a jar across
  the map so the prompt cannot reach anyway, but `enter` checks active status
  explicitly rather than relying on distance.
- **Player captured by an earlier hit, then the rattle fires.** `applyHit`
  already refuses hits on captured players, so the rip-out is a no-op and the
  locker frees normally.
- **Monster is called to a relay beside an occupied locker.** A relay call is
  an `Investigate` with a longer window, so the search-out test in §3.3 applies
  unchanged: hiding next to the relay you just rang is not a plan.
- **Third Eye passes an occupied locker.** It calls the same
  `collectSensedPlayers` with a different `senseConfig`, so it is blind to
  concealed players for free. The eye cannot compromise a hide it never saw
  begin.
- **All surviving players hidden.** Nothing resolves: the chamber is cleared by
  touching the exit, so hiding can stall a run but never win it. The monster
  returns to `Patrol` when its grace expires.
- **Locker carve would split the raster.** Reverted and skipped (§3.2). A
  chamber can legitimately ship with fewer than `LockerCount` lockers.
- **Hiding mid-fling or mid-attack-lock.** The prompt hold cannot complete
  while the character is being flung (the prompt's own distance check fails as
  they travel); no explicit guard is needed.

## 6. Dependencies

| System | Relationship |
|---|---|
| `ChamberPlanner` | places lockers, carves `walkable`, exports `plan.lockers` |
| `ChamberBuilder` | builds the models, excludes locker cells from the wall pass |
| `ChamberNav` | consumes the carved grid — pathing and LOS both change |
| `ChamberLockerServer` | owns handles, occupancy, and the rattle |
| `PlayerStateServer` | owns the hidden flag; `applyHit` immunity |
| `ChamberMonsterServer` | skips hidden players when sensing; drives compromise |
| `MonsterSenses` | unchanged — the skip happens in its caller |
| `LockerHideRules` | pure concealment resolution |
| `Attribute.LockerState` | client-side door, rattle, and camera |
| `RemoteEventName.RequestLeaveLocker` | client → server bail/exit |

## 7. Tuning Knobs

| Knob | Default | Effect |
|---|---|---|
| `Chamber.LockerCount` | 7 | lockers per chamber; safe 4–10 |
| `Locker.EnterSeconds` | 0.6 | prompt hold to climb in; safe 0.3–1.5 |
| `Locker.RattleSeconds` | 2 | bail window before the rip-out; safe 1–4 |
| `Locker.SearchRadiusStuds` | 20 | how wide an `Investigate` sweeps for lockers; the single biggest dial on how safe hiding feels; safe 8–40 |
| `Locker.PromptDistance` | 8 | prompt activation range |

`SearchRadiusStuds` is the balance lever. Raise it and panic-hiding stops
working entirely; lower it and diving into the nearest locker becomes the
dominant response to every chase.

## 8. Acceptance Criteria

1. A chamber generated from a fixed seed contains the same lockers every time,
   each in a distinct room, never in the entrance room, never in a room that
   holds a relay (even when that means fewer lockers), and never overlapping a
   relay cell, doorway crossing, spawn cell, or the exit cell.
   *(test: `ChamberPlanner_generation_test`)*
2. Every locker cell is non-walkable in the returned plan, and the walkable
   raster remains fully connected from the spawn.
   *(test: `ChamberPlanner_generation_test`)*
3. A player concealed in a locker is not returned by `collectSensedPlayers` at
   any distance, including inside `ProximitySenseRadiusStuds`, and receives no
   damage from any source. *(look = Studio verification)*
4. Hiding while the monster can sense you marks the hide compromised; hiding
   inside the radius it is searching marks it compromised; hiding while it
   patrols elsewhere does not. *(test: `LockerHideRules_logic_test`)*
5. A compromised hide produces: monster arrives → door rattles for
   `RattleSeconds` → occupant ejected and loses exactly 1 Integrity. Bailing
   during the rattle ejects with 0 Integrity lost and the monster gives chase.
   *(look = Studio verification)*
6. Tearing down a chamber with an occupied locker leaves no anchored character
   and no orphaned instances. *(look = Studio verification)*
