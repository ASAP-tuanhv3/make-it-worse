# ADR-001: BUILD A MONSTER... THEN RUN! Prototype Architecture

- **Status:** Accepted
- **Date:** 2026-08-17
- **Context:** Prototype build from `design/gdd/build-a-monster-prototype-brief.md`

## Context

The brief requires a complete playable two-round prototype (vote → attach →
attack → survive → play again) on the existing genre-agnostic template, with
full implementation freedom and hard scope limits (no progression, saving,
economy usage, or content systems).

## Decision

### Server-authoritative snapshot model

The server owns all game state in a single run state machine
(`ServerStorage/Source/MonsterGame/GameLoopServer.luau`) and broadcasts a full
`GameSnapshotType` on every meaningful change plus a 2s keep-alive (covers
late joiners and dropped packets). Clients are pure presenters. All hit
detection is server-side geometry against `HumanoidRootPart` positions — no
Touched events, no client trust.

### Client-rendered telegraphs

Attack telegraphs and attack visuals are rendered entirely client-side
(`MonsterGame/Client/AttackVisualsClient.luau`), driven by one
`MutationTelegraph` remote carrying server timestamps. Rationale: server-side
tweens replicate at replication rate and look choppy; client rendering with
`workspace:GetServerTimeNow()` anchoring keeps beams/fuses smooth *and* in
sync with server hit checks.

### Procedural greybox world

The arena (`ArenaBuilder`) and monster (`MonsterRig`) are built from code at
runtime — no `.rbxm` assets. This keeps the prototype reviewable in git,
trivially tunable via `GameConfig`, and disposable. The monster is a welded
assembly around an anchored invisible root, moved only by authored CFrame
tweens between four perches (no pathfinding, per the brief).

### Pure-function game rules

Vote resolution (`resolveVote`) and attack scheduling (`getNextAttackId`) are
pure shared modules with TestEZ coverage in `tests/unit/monstergame/`. All
tuning values live in `MonsterGame/GameConfig.luau`; player-facing text lives
in `MonsterGame/GameString.luau` (no magic strings/numbers).

### Template integration

Uses the template's `Network` enum-keyed remotes, `UIHandler` layer system
(vote/result as Menu layers, HUD/announcements as HeadsUpDisplay layers), and
the two entry points' marked integration blocks. PlayerData/FTUE/Market remain
untouched — the prototype persists nothing by design.

## Alternatives considered

- **Server-rendered telegraph parts:** simpler (one code path) but visibly
  choppy on clients; rejected for readability reasons.
- **Humanoid-based monster with animations:** better motion quality but far
  more asset/rig work than a greybox prototype warrants; rejected for scope.
- **Per-event granular remotes instead of snapshots:** less bandwidth but
  much more client state-reconciliation code and more desync failure modes;
  rejected for prototype reliability.

## Consequences

- Any new mutation = one server attack module + one client renderer case +
  one `MutationInfo`/`GameConfig` entry.
- Snapshot broadcast is O(players) small tables at ≤4 players — negligible.
- If the run fails while an attack is mid-animation, the Result screen can lag
  the final capture by up to ~2s (attacks run to completion). Accepted for
  prototype scope.
