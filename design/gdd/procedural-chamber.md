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
a mental map ("wait — this connects back to the entrance hall!"). Pressing a
relay is a small victory broadcast to the whole team ("RELAYS 3/5"); the last
relay flips the mood to "get out." v1 has no threat inside, so the fantasy is
navigation and teamwork; tension escalates in later versions when the monster
stalks these halls.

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
  ("PRESS RELAY"). Pressing is one-time: the button turns from red to green
  and its prompt is removed. Every press announces `RELAYS n/5` to all
  players.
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

Manual (Studio playtest):

10. From lobby ready-up, players teleport into the chamber entrance; doors
    open via prompt; all 5 relays can be found and pressed; `RELAYS n/5`
    announcements appear; exit unlocks and opens on the 5th press; walking
    through the exit returns everyone to the lobby.
11. Two consecutive runs produce visibly different chambers.
12. Opening a door takes ~6 s from trigger to fully open, and the doorway is
    impassable for the whole slide.
13. Over ~50 first opens, roughly 1 in 5 doors jams partway; a jammed door
    stays blocking, shows the "FORCE" prompt, and a second trigger always
    opens it fully. No door jams twice.
14. A closed door fully blocks sight and movement; ceilings enclose the
    chamber (no seeing over walls).
15. Corridors read as corridors: walking one takes several seconds, the walls
    are close enough to feel like a passage, and its ceiling lamps form a chain
    of pools rather than one lit patch with darkness at both ends.
