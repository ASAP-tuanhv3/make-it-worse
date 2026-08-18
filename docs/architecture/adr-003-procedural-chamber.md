# ADR-003: Procedural Chamber Generation (BSP Planner / Builder Split)

Date: 2026-08-18
Status: Accepted
Design source: `design/gdd/procedural-chamber.md` (chamber pivot, 2026-08-18 session)

## Context

The game is pivoting from the open 64×64 telegraph arena to a run structure of
lobby → chamber(s) → result: players navigate a Resident-Evil-2-style indoor
maze (rooms, long corridors, open halls, doors) and press scattered relay
buttons to unlock the exit. The core requirement is that **every run generates
a different chamber** — no authored layouts. v1 ships one chamber with no
monster inside; stalking AI and chamber chaining come later.

Constraints from the codebase: world geometry must be code-generated (the
headless test gate and fresh place files would lose Studio-placed geometry —
see ADR-002), layout logic must be unit-testable under the headless TestEZ
gate, and the server is authoritative over all game state (ADR-001).

## Decision

### BSP partition + seam corridors, not grid-maze or prefab stitching

The layout algorithm is binary space partition: recursively split a 240×240
stud footprint (4-stud grid) into 12–16 leaves, inset a variably-shrunk room
into each leaf (the two largest become full-size halls), carve one corridor
across each internal node's seam, then add extra loop connections. Chosen
over (a) grid-maze with stamped rooms — uniform corridors dominate and it
reads "labyrinth", not "building" — and (b) prefab room stitching — best
per-room feel but requires authored templates, socket-fitting logic, and
bounds variety by the template set. BSP gives varied room scale, guaranteed
connectivity by construction, and unbounded variety with zero authored
content.

### Pure planner / server builder split

- `ChamberPlanner` (ReplicatedStorage, pure Luau): `generate(seed, config) →
  ChamberPlan` — rooms, corridors, doorways, relay spots, entrance and exit —
  data only, no Instances, deterministic per seed (`Random.new(seed)`). This
  is the same pure-rule pattern as `LobbyRules`/`resolveVote`, and the entire
  generation contract is enforced by headless unit tests (determinism,
  connectivity flood-fill, relay spread, bounds).
- `ChamberBuilder` (ServerStorage): converts a plan into anchored greybox
  parts (floors, walls, ceilings, sliding doors, relay buttons, exit door,
  lamps), following the `createPart` idiom of `ArenaBuilder`/`LobbyBuilder`.
- `ChamberServer` (ServerStorage): owns runtime state — door prompts, the
  pressed-relay set, exit unlock, completion trigger. Relay presses and door
  opens are validated and executed server-side; clients only see replicated
  instances and announcements (no new remotes — reuses the snapshot /
  announcement channel).

### Self-validating generation with bounded seed retry

The planner flood-fills the walkable grid after generation; if any cell is
unreachable or geometry violates bounds, it retries with `seed + 1`, at most
`MaxRetries` times, then asserts. Connectivity is already guaranteed by
construction (one seam corridor per internal BSP node spans the tree), so the
check is a safety net that keeps a bad roll from ever shipping.

### v1 loop integration bypasses the arena

After the lobby countdown, `GameLoopServer` generates a chamber with a fresh
random seed and teleports players to its entrance; pressing all relays opens
the exit; the exit trigger ends the run back to the lobby. The vote/arena flow
remains in the codebase but is not entered in v1. Chamber chaining (1→2→3) and
the monster's in-maze behavior are deliberately out of scope here and will get
their own ADRs.

## Consequences

**Positive**

- Infinite layout variety with no content authoring; a seed reproduces any
  chamber exactly (bug reports can quote a seed).
- Generation logic is fully covered by the blocking headless test gate;
  visual/feel iteration is isolated in `ChamberBuilder`.
- Geometry stays version-controlled and present in every `rojo build`.

**Negative / accepted trade-offs**

- Greybox BSP rooms are rectilinear — no diagonal wings or authored set-piece
  rooms until a prefab layer is added on top (backlog).
- Building ~14 rooms of parts at run start costs a one-time server hitch
  (hundreds of anchored parts); acceptable at prototype scale, revisit if
  chamber chaining triples it.
- The arena flow is dormant code until the pivot is completed or it is
  deleted; it still builds and its tests still run.

## ADR Dependencies

- **ADR-001** (server-authoritative snapshots, procedural greybox world):
  extended — the chamber follows the same authority and world-in-code rules.
- **ADR-002** (procedural lobby, ready-up start): upstream — ready-up now
  feeds chamber generation instead of the arena teleport.

## Engine Compatibility

Roblox / Luau `--!strict`. Uses `Random.new(seed)` (deterministic),
`ProximityPrompt` (cross-platform input), `TweenService` (door slides),
anchored `Part` geometry, and `BasePart.Touched` for the exit trigger — all
stable, long-standing APIs; nothing version-sensitive.

## GDD Requirements Addressed

`design/gdd/procedural-chamber.md` — Detailed Rules (generation, doors,
relays, exit), Formulas (BSP bounds, corridor carving, relay spread, retry),
Acceptance Criteria 1–7 (automated) and 8–10 (manual).
