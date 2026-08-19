# Procedural Chamber System

Status: Approved (2026-08-18) · Owner: game-designer · Implements the chamber
pivot approved in-session: the run becomes lobby → chamber(s) → result, with
relay buttons gating progress. This document covers **Chamber v1**: one
procedurally generated chamber, no monster inside yet.

## 1. Overview

Players teleport from the lobby into a procedurally generated indoor chamber —
a Resident-Evil-2-style greybox building of small rooms, long corridors, and
open halls connected by openable doors. Five relay buttons are scattered in
rooms far apart from each other; pressing all five unlocks a distinct exit
door. Every run generates a different layout from a random seed via a BSP
(binary space partition) planner, so no two chambers are the same. Generation
is a pure, seedable, unit-tested function (`ChamberPlanner`); a server builder
(`ChamberBuilder`) turns the plan into anchored greybox parts.

## 2. Player Fantasy

"We're locked inside an unfamiliar facility and have to power the exit."
The intended feeling is exploratory dread-lite: you never know what is behind
a closed door, long corridors make you commit, loops make the space click into
a mental map ("wait — this connects back to the entrance hall!").

Powering a relay is the chamber's whole decision, because the relay is not a
checkbox — it is a bell. Holding it for 3.5 seconds broadcasts your exact
position, and the monster answers out loud from wherever it is. So every
objective asks the same question: do we do this now, here, with it *there*?
The victory ("RELAYS 3/5") and the mistake ("YOU RANG IT FOR NOTHING") are both
broadcast to the whole team, which is what turns the chamber into a
conversation — someone baits, someone holds, someone watches the door. The last
relay flips the mood to "get out."

## 3. Detailed Rules

- On run start (after the lobby ready-up countdown), the server generates one
  chamber from a fresh random seed and teleports all players to spawn pads in
  the **entrance room** (the room nearest the south edge).
- The chamber is fully enclosed: floor, outer walls, ceilings. Rooms connect
  to corridors and to each other only through doorways.
- Every interior doorway has a **sliding door**, closed by default, opened by
  a ProximityPrompt ("OPEN"). The door slides up over `DoorOpenSeconds`
  (6 s) — slow enough that the doorway is a commitment, not a reflex. It
  blocks movement and sight for the whole slide. Once fully open, a door
  stays open for the rest of the run. Doors are opaque — players cannot see
  through a closed door.
- **Door jams.** On its first open, a door has a `DoorJamChance` (20%) of
  seizing partway (`DoorJamProgressMin`–`DoorJamProgressMax`, 35–60% of the
  travel). It stops there, still blocking the doorway, and the prompt returns
  reading "FORCE / JAMMED DOOR". Triggering it again always finishes the
  slide — a door jams at most once, so a player can never be sealed in. The
  remaining travel takes the remaining share of `DoorOpenSeconds`, so a jammed
  door costs the same 6 s of motion plus the player's reaction time.
- The monster **forces** doors: its own opens skip the jam roll and also
  finish a door a player left jammed.
- **5 relay buttons** are wall-mounted in 5 distinct rooms, never in the
  entrance room, chosen to maximize spread. Each has a ProximityPrompt
  ("HOLD TO POWER — RELAY — IT WILL HEAR YOU"). Powering one is a
  `Relay.HoldSeconds = 3.5` hold, not a tap. Pressing is one-time: the button
  turns from red to green and its prompt is disabled. Every press announces
  `RELAYS n/5` to all players.
- **The hold calls the monster.** On the *first frame* of the hold — not on
  completion — the monster is summoned to that relay's exact position
  (`ChamberMonsterServer.summonTo`). The 3.5 seconds are the consequence, not
  a delay before one: you are standing still, lit up, in a room the monster is
  now walking toward. This is the chamber's central decision — every objective
  costs you the one thing you have, which is not being found.
  - The call is an **Investigate** pointed at the relay with
    `Relay.SummonGraceSeconds = 14` of grace (`MonsterSenses.lure`), so it is
    handled from the next think tick by exactly the same code as a lost-sight
    search: it walks there, hunts the spot, and gives up on arrival or when the
    window closes. No fourth alert mode exists.
  - **It rushes.** A called monster travels at `Relay.RushSpeedStuds = 20`,
    not at its prowling pace — the same speed as a sprinting player, so
    sprinting holds distance from an incoming rush but never gains any.
    Stopping to hold a second relay, or running the stamina bar dry, is what
    lets it arrive. The rush ends exactly when the call does: on arrival, on
    the window closing, or on it actually seeing somebody — the rush closes
    distance, the chase does the hunting.
  - **A live chase outranks the call.** If the monster is already chasing
    somebody it never hears the bell, and the relay keeps its call for later.
  - **One call per relay** (`Relay.SummonOncePerRelay`), so a hold abandoned at
    90% cannot be farmed into a permanent alarm. Only a call that actually
    landed burns it. Relay Hunger draining a relay back to red re-arms it: the
    relay is red again, so powering it costs another call.
- **Releasing loses everything.** Let go — or get hit, flung, or killed — and
  the hold resets to zero. It does not recall the monster: the call has already
  gone out. The HUD names it (`YOU RANG IT FOR NOTHING`).
- **The "calling it here" tell**, so the cost is legible to the whole team and
  never reads as random:
  - The relay goes hot orange (`Relay.CallLightRGB`) — button, point light, and
    the through-wall way-finding highlight together.
  - A pulsing column of light stands over it, and rings travel outward across
    the floor, one leaving on every beat, fading as they go.
  - A drone climbs in pitch for exactly the length of the hold, positional at
    the relay, so the rest of the team hears *which room* rang.
  - The monster answers out loud from wherever it is, so distance and walls
    tell you how much time the hold just cost.
  - The caller wears the amber "it is searching for you" eye
    (`Attribute.MonsterAlert`), so the blame is personal and visible.
  - The world-space half is client-drawn from one replicated attribute
    (`Attribute.RelayCalling` on the relay button), the same model as
    `Attribute.FlashlightOn`: no remotes, and the server never animates
    replicated parts.
- The **exit door** sits on an outer wall of the room with the greatest
  walk distance from the entrance. It is visibly distinct (oversized, bolted,
  red status light) and cannot be opened by prompt. When the 5th relay is
  pressed, the server announces `EXIT UNLOCKED`, the status light turns
  green, and the door slides open permanently.
- A trigger volume just past the exit door completes the chamber when any
  player's character touches it.
- **Chamber chain:** a run consists of `ChamberCount = 3` chambers played in
  sequence, all with identical config but a fresh random seed each (no two
  chambers alike). Clearing chamber *i* tears it down and builds chamber
  *i+1* on the same footprint; players are teleported to its entrance.
  Banners announce `CHAMBER n/3` on entry, `CHAMBER n/3 CLEARED` per clear,
  and `ALL CHAMBERS CLEARED` after the last, which returns everyone to the
  lobby. Escalating difficulty is deliberately deferred to a tuning pass.
- **Way-finding:** unpressed relays glow red through walls (Roblox Highlight,
  AlwaysOnTop, on the relay unit Model); the glow is removed on press. When
  the exit unlocks, the exit assembly (door + frame + light Model) glows
  green through walls until the chamber ends. Highlights must adorn opaque
  geometry — a Highlight never renders on fully transparent parts.
- Any player who falls out of bounds (below `FallYThreshold`) is returned to
  the entrance room spawn pads (no Integrity system is active in v1).

## 4. Formulas

**Grid.** All geometry snaps to a grid of `g = 4` studs. The footprint is
`F = 300` studs square → a `75 × 75` cell grid.

**BSP splitting.** Split recursively; a node of size `w × h` (cells) splits on
its longer axis at a uniform-random position leaving both children
`≥ Lmin = 15` cells (60 studs). Stop splitting when a node is
`≤ Lmax = 24` cells (96 studs) on both axes, or when splitting would violate
`Lmin`. Expected leaf count with these bounds: 13–17 (measured mean 15.0 over
30 seeds).

**Rooms.** Each leaf of size `w × h` cells contains one room inset randomly:
room width `rw = w − 2·P − shrinkW`, where the **room padding**
`P = 3` cells (12 studs) is solid wall on every side and
`shrinkW ~ U{0 .. floor(w/6)}` (same for height), with `rw ≥ 8` cells
(32 studs) enforced. The two largest leaves become **halls**: no shrink,
ceiling height `HallHeight = 24` studs instead of `WallHeight = 14` studs.

**Corridor length.** Padding is what makes a corridor a corridor. Two rooms in
neighbouring leaves are each pulled `P` cells back from the seam they share, so
the gutter between them — the space every link is carved through — is
`2·P = 6` cells (24 studs) at minimum, never the single wall cell that would
make the layout read as abutting rooms. Longer runs come free where a corridor
crosses several gutters in line: measured longest straight run per chamber is
32 studs worst case, ~52 studs median, up to 204 studs.

**Corridors.** For every internal BSP node, carve one corridor of width
`c = 2` cells (8 studs) across the split seam at a uniform-random position
where it can reach a room or corridor on both sides. Then add
`extraLoops = 3` additional connections between randomly chosen pairs of
adjacent rooms that are not yet directly connected (adjacent = separated by
one wall). Connectivity is guaranteed by construction (one connection per
internal node spans the BSP tree), verified by flood fill.

**Exit selection.** Build the room adjacency graph; `exitRoom =
argmax_r BFS(entranceRoom, r)` by hop count, ties broken by seed order.
Example: entrance at south, 14 rooms, typical BFS depth 5–7 hops.

**Relay placement.** Candidate rooms = all rooms except entrance. Greedy
max-min spread: pick the room farthest (BFS hops) from the entrance, then
repeatedly pick the candidate maximizing the minimum hop distance to already
chosen relay rooms, until `RelayCount = 5` are chosen. With 5 relays in a
13-candidate typical set, expected min pairwise distance ≥ 2 hops.

**Seed retry.** After generation, flood-fill the walkable grid from the
entrance. If any room cell is unreachable or any geometry overlaps/escapes
the footprint, regenerate with `seed + 1`, at most `MaxRetries = 8` times
(assert-fail after that; in practice retry probability per seed is ~0 because
connectivity is by construction — the check is a safety net).

**Walk-length sanity.** Minimum expected clear time ≈
`(sum of BFS path lengths entrance→relays→exit) × cellSize / walkSpeed`
≈ `(≈40 hops × ~10 studs/hop) / 16 studs·s⁻¹ ≈ 25 s` of pure walking → 2–4
minutes with exploration, matching the medium-scale target.

## 5. Edge Cases

- **Solo player:** identical rules; 5 relays are all pressed by one player.
  No scaling in v1.
- **Two players press the same relay simultaneously:** the server accepts the
  first press, ignores the rest (relay already green); the count increments
  exactly once.
- **Two players hold the same relay:** the tell is ref-counted per player, so
  one column and one drone, not two. It stops only when the last of them lets
  go. The call itself is spent on the first hold either way.
- **Hold interrupted by a hit, fling, or capture:** Roblox ends the prompt hold
  on its own, so progress resets to zero and the tell stops. The monster is
  still inbound.
- **Holding a relay while the monster is already chasing someone:** the tell
  still plays (the relay is genuinely broadcasting), but no summon is issued
  and the relay stays armed for a later hold.
- **Holding a relay before the monster wakes:** `summonTo` returns false while
  the hunt has not started, so nothing is called and nothing is spent. The
  dormant-monster vote window is safe to power relays in — by design, since
  that is the only calm the chamber offers.
- **Player leaves mid-chamber:** nothing special; remaining players continue.
  If *all* players leave, the chamber chain aborts: the current chamber is
  destroyed and the loop resets to Waiting (no later chambers are built).
- **Player joins mid-chamber:** spawned at the chamber entrance pads (via
  CharacterSpawner phase check), sees current relay count on next
  announcement.
- **Falling out of geometry:** below `FallYThreshold`, teleport back to
  entrance pads. No damage in v1.
- **Generation failure (unreachable room / overlap):** planner retries with
  `seed + 1` up to 8 times; a hard assert fires if all retries fail (should
  never happen — connectivity is by construction).
- **Door prompt spammed:** the prompt is disabled while the door is sliding
  and re-triggering a moving or fully open door is a no-op; the prompt is
  destroyed only once the door is fully open.
- **Player walks away from a jammed door:** it stays jammed and blocking
  indefinitely; the prompt waits. Any later trigger (player or monster)
  completes it.
- **Chamber torn down mid-slide:** the tween's completion handler bails when
  the door part has left the DataModel, so no state is written after teardown.
- **Exit touched before all relays pressed:** impossible — the door is closed
  and collidable; the trigger sits outside the closed door plane.

## 6. Dependencies

- **GameLoopServer** (existing): starts/ends the chamber phase, teleports
  players; this GDD adds a Chamber phase that bypasses the arena flow in v1.
- **LobbyServer / LobbyRules** (existing, `adr-002`): ready-up flow feeds
  directly into chamber generation.
- **CharacterSpawner** (existing): must spawn to chamber entrance during the
  chamber phase.
- **UIAnnouncement** layer + Network snapshot channel (existing): relay count
  and exit-unlocked announcements.
- **GameConfig / GameString** (existing): all tuning values and player-facing
  text live there.
- **chamber-lockers.md** (dependent): hiding lockers are placed by
  `ChamberPlanner` and are the ONLY feature that writes to `plan.walkable` —
  each locker carves its cell to non-walkable so the monster paths around it and
  cannot see through it (ADR-006). Anything here that assumed the raster is
  read-only after generation, or that every cell inside a room rect is floor,
  must account for that. `ChamberBuilder`'s wall pass excludes locker cells the
  same way it excludes the exit alcove.
- **monster-mutations.md** (dependent): two mutations reach into this system.
  Relay Hunger drains a pressed relay back to red (`ChamberBuilder.unpressRelay`,
  tally owned by `ChamberServer`), which is why `markRelayPressed` disables its
  prompt and highlight instead of destroying them. Iron Lung slams open doors
  shut (`ChamberBuilder.slamDoor`), which is why `openDoor` does the same with
  its prompt. Anything here that assumed "pressed and open are one-way" must stay
  reversible.
- **Future dependents:** lock/key doors (backlog). Those documents must reference
  this system.

## 7. Tuning Knobs

All in `GameConfig.Chamber`. Safe ranges preserve generation validity.

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `ChamberCount` | 3 | 1–5 | Chambers chained per run / run length |
| `FootprintStuds` | 300 | 160–400 | Overall size / clear time |
| `CellStuds` | 4 | 4 (fixed) | Grid resolution |
| `LeafMinCells` | 15 | 10–20 | Smallest room scale |
| `LeafMaxCells` | 24 | 16–30 | Largest room scale / room count |
| `MinRoomCells` | 8 | 6–10 | Room floor (`LeafMinCells − 2·RoomPaddingCells` must stay above it) |
| `RoomPaddingCells` | 3 | 1–3 | **Corridor length** (`2×` this) vs room size |
| `CorridorCells` | 2 | 2–3 | Corridor width (8–12 studs) |
| `ExtraLoopConnections` | 3 | 0–5 | Map loopiness vs maze-ness |
| `HallCount` | 2 | 0–3 | Open halls per chamber |
| `WallHeightStuds` | 14 | 10–20 | Interior scale |
| `HallHeightStuds` | 24 | 16–32 | Hall grandeur |
| `RelayCount` | 5 | 3–8 (< room count) | Chamber length / teamwork |
| `Relay.HoldSeconds` | 3.5 | 2–6 | How long you stand still and lit |
| `Relay.SummonGraceSeconds` | 14 | 8–25 | How long it hunts the called spot (must exceed `Monster.LoseSightGraceSeconds`) |
| `Relay.SummonOncePerRelay` | true | — | Whether a spent bell can be rung again |
| `Relay.RushSpeedStuds` | 20 | 13–26 | How fast it answers (13 = no rush, 20 = ties sprint, >20 = unoutrunnable) |
| `Relay.CallPulseHz` | 3.4 | 1–6 | Alarm beat of the tell |
| `Relay.CallRingCount` | 3 | 1–5 | Rings in flight at once |
| `Relay.CallRingPeriodSeconds` | 1.15 | 0.6–2 | Ring travel time |
| `Relay.CallRingMaxRadiusStuds` | 22 | 10–40 | How far the broadcast reads |
| `Relay.CallRingSegments` | 12 | 8–24 | Ring roundness vs mobile cost |
| `Relay.CallDroneStartSpeed` / `EndSpeed` | 0.72 / 1.65 | — / 1.2–2.4 | Pitch climb across the hold |
| `DoorOpenSeconds` | 6 | 3–8 | Door feel / commitment cost |
| `DoorJamChance` | 0.2 | 0–0.5 | How often doors betray you |
| `DoorJamProgressMin` | 0.35 | 0.2–0.5 | Earliest jam point |
| `DoorJamProgressMax` | 0.6 | 0.5–0.8 | Latest jam point |
| `MaxRetries` | 8 | 4–16 | Generation robustness |

## 8. Acceptance Criteria

Automated (TestEZ, blocking — `tests/unit/monstergame/`):

1. `generate(seed)` called twice with the same seed returns structurally
   identical plans.
2. Two different seeds produce different room layouts (compare room rects).
3. Flood fill from the entrance reaches every room and corridor cell in the
   plan, for 20 consecutive seeds.
4. Exactly `RelayCount` relays, each in a distinct room, none in the
   entrance room.
5. Exit room's BFS distance from entrance is the maximum over all rooms.
6. No two rooms overlap; all rooms and corridors lie inside the footprint.
7. Leaf/room count falls within the expected band (≥ 10 rooms) for 20 seeds.
8. Every pair of rooms is separated by at least `2 · RoomPaddingCells` cells,
   for 20 seeds — the invariant that guarantees corridor length.
9. Every plan contains at least one straight corridor run (walkable, outside
   every room) of `≥ 2 · RoomPaddingCells` cells, for 20 seeds.
10. `MonsterSenses.lure` puts a patrolling or investigating monster into
    Investigate with the full `Relay.SummonGraceSeconds`, leaves a chasing one
    untouched, never mutates the state passed in, and decays back to Patrol
    through the normal `step` paths.
11. `Relay.SummonGraceSeconds > Monster.LoseSightGraceSeconds`, so a called
    monster cannot give up before it finishes the walk.
12. `MonsterSpeedRules.compute` returns `Relay.RushSpeedStuds` while rushing a
    call, the chase speed the moment it is chasing (a rush never survives a
    sighting), 0 while venting, and never compounds two speed mutations.
13. `Relay.RushSpeedStuds == Stamina.SprintSpeedStuds`, the tie the rush is
    balanced on.

Manual (Studio playtest):

14. From lobby ready-up, players teleport into the chamber entrance; doors
    open via prompt; all 5 relays can be found and powered; `RELAYS n/5`
    announcements appear; exit unlocks and opens on the 5th press; walking
    through the exit returns everyone to the lobby.
15. Holding a relay takes ~3.5 s, lights it hot orange, raises the beacon and
    the outward rings, climbs the drone, and makes the monster audibly answer.
    Releasing early drops progress to zero and shows `YOU RANG IT FOR NOTHING`.
16. A player in another room can tell *which* room rang the bell from the
    beacon and the drone alone, without looking at the HUD.
17. After a hold, the monster visibly changes course toward that relay at a
    visibly urgent pace, and the caller wears the amber search eye. A player
    sprinting away from the relay keeps its distance but does not shake it.
18. Two consecutive runs produce visibly different chambers.
19. Opening a door takes ~6 s from trigger to fully open, and the doorway is
    impassable for the whole slide.
20. Over ~50 first opens, roughly 1 in 5 doors jams partway; a jammed door
    stays blocking, shows the "FORCE" prompt, and a second trigger always
    opens it fully. No door jams twice.
21. A closed door fully blocks sight and movement; ceilings enclose the
    chamber (no seeing over walls).
22. Corridors read as corridors: walking one takes several seconds, the walls
    are close enough to feel like a passage, and its ceiling lamps form a chain
    of pools rather than one lit patch with darkness at both ends.
