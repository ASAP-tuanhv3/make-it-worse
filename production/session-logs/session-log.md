## Session End: 20260414_163525
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_163853
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_164045
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_164734
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_164924
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_165328
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_165533
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Session End: 20260414_165631
### Commits
7461442 Initial commit
### Uncommitted Changes
CLAUDE.md
---

## Archived Session State: 20260817_182603
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Complete two-round playable loop
Task: Implemented — ready for in-Studio playtest
<!-- /STATUS -->

## Current task

Prototype implemented end-to-end from
`design/gdd/build-a-monster-prototype-brief.md`. All headless verification
passing. Next step: manual playtest in Studio (visual/feel verification).

## Progress checklist

- [x] Shared modules: MutationId, GamePhase, HitCause, GameConfig,
      MutationInfo, GameString, GameTypes, resolveVote, getNextAttackId
- [x] Server: ArenaBuilder, MonsterRig, PlayerStateServer, VoteServer,
      GameLoopServer, 3 attack modules (LaserEye, RocketLegs, BombBelly)
- [x] Client: MonsterGameClient, AttackVisualsClient, CameraDirector,
      UIBuilder + 4 UI layers (Vote, SurvivalHud, RunResult, Announcement)
- [x] Entry points wired (client + server), CharacterSpawner spawns on pads
- [x] Remotes added (5), UILayerIds added (4)
- [x] Unit tests: 8 new (vote resolution + attack scheduling) — 14/14 PASS
- [x] selene clean (0 errors; 6 pre-existing template warnings)
- [x] rojo build OK; headless boot smoke PASS (13/13 checks)
- [ ] Manual playtest in Studio (solo + multi-client)

## Key decisions

See `docs/architecture/adr-001-monster-prototype-architecture.md`:
server-authoritative snapshots, client-rendered telegraphs, procedural
greybox world, pure-function rules with tests.

## How to play

`rojo serve` → connect in Studio → Play (solo) or Test tab → Clients &
Servers (2+ players). ProfileStore falls back to its mock store in Studio,
so no published place is required.

## Open questions

- Tuning pass after first playtest (telegraph times, dash hit radius).
- No sounds yet (template SoundManager available; deliberate scope cut).
---

## Session End: 20260817_182603
### Commits
282bc35 Initial commit
### Uncommitted Changes
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_085631
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Complete two-round playable loop
Task: Implemented — ready for in-Studio playtest
<!-- /STATUS -->

## Current task

Prototype implemented end-to-end from
`design/gdd/build-a-monster-prototype-brief.md`. All headless verification
passing. Next step: manual playtest in Studio (visual/feel verification).

## Progress checklist

- [x] Shared modules: MutationId, GamePhase, HitCause, GameConfig,
      MutationInfo, GameString, GameTypes, resolveVote, getNextAttackId
- [x] Server: ArenaBuilder, MonsterRig, PlayerStateServer, VoteServer,
      GameLoopServer, 3 attack modules (LaserEye, RocketLegs, BombBelly)
- [x] Client: MonsterGameClient, AttackVisualsClient, CameraDirector,
      UIBuilder + 4 UI layers (Vote, SurvivalHud, RunResult, Announcement)
- [x] Entry points wired (client + server), CharacterSpawner spawns on pads
- [x] Remotes added (5), UILayerIds added (4)
- [x] Unit tests: 8 new (vote resolution + attack scheduling) — 14/14 PASS
- [x] selene clean (0 errors; 6 pre-existing template warnings)
- [x] rojo build OK; headless boot smoke PASS (13/13 checks)
- [ ] Manual playtest in Studio (solo + multi-client)

## Key decisions

See `docs/architecture/adr-001-monster-prototype-architecture.md`:
server-authoritative snapshots, client-rendered telegraphs, procedural
greybox world, pure-function rules with tests.

## How to play

`rojo serve` → connect in Studio → Play (solo) or Test tab → Clients &
Servers (2+ players). ProfileStore falls back to its mock store in Studio,
so no published place is required.

## Open questions

- Tuning pass after first playtest (telegraph times, dash hit radius).
- No sounds yet (template SoundManager available; deliberate scope cut).
---

## Session End: 20260818_085631
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_110910
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Underground Lobby & Ready-Up Start
Task: Implemented — ready for in-Studio playtest
<!-- /STATUS -->

## Current task

Lobby feature implemented (2026-08-18): players spawn in a dark underground
chemical-factory lobby, ready up via a console ProximityPrompt showing
`READY n/required`, and are teleported into the Test Lab when the minimum is
met. After the Result screen, "BACK TO THE LOBBY" returns everyone. See
`docs/architecture/adr-002-lobby-ready-up.md`.

## Progress checklist

- [x] LobbyRules (pure start rule) — TDD, 8 new tests
- [x] LobbyBuilder (procedural themed lobby: shell, vats, pipes, lamps,
      blast door, console + billboard)
- [x] LobbyServer (ready set, billboard, re-validated 3s countdown)
- [x] GameLoopServer loop integration + teleports; getPhase() exposed
- [x] CharacterSpawner spawns to lobby during Waiting, arena otherwise
- [x] GameConfig.Lobby + GameString lobby strings; Result button relabeled
- [x] Unit gate 22/22 PASS; selene clean (6 pre-existing warnings)
- [x] rojo build OK; headless boot smoke 16/16 PASS
- [ ] Manual playtest in Studio (solo + 2-client ready-up + full loop)
- [ ] Visual iteration on lobby theming (Studio MCP not connected this
      session — reconnect it to iterate with screenshots)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby (code is source of truth, MCP for visual
  iteration); start rule readyCount >= max(1, min(MinPlayers, players)),
  MinPlayers = 2; diegetic prompt + server-driven billboard (no new remotes).

## How to play

`rojo serve` → connect in Studio → Play. You spawn in the lobby; press the
red console button (READY UP) → 3s countdown → teleport to the Test Lab.
Multi-client: Test tab → Clients & Servers (2+ players), both must ready up.

## Open questions

- Lobby lighting pass (fog/ClockTime) deferred — must re-check arena
  telegraph readability if done.
- Tuning pass after first playtest (telegraph times, dash hit radius).
- No sounds yet (template SoundManager available; deliberate scope cut).
---

## Session End: 20260818_110910
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_120032
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Underground Lobby & Ready-Up Start
Task: Implemented — ready for in-Studio playtest
<!-- /STATUS -->

## Current task

Lobby feature implemented (2026-08-18): players spawn in a dark underground
chemical-factory lobby, ready up via a console ProximityPrompt showing
`READY n/required`, and are teleported into the Test Lab when the minimum is
met. After the Result screen, "BACK TO THE LOBBY" returns everyone. See
`docs/architecture/adr-002-lobby-ready-up.md`.

## Progress checklist

- [x] LobbyRules (pure start rule) — TDD, 8 new tests
- [x] LobbyBuilder (procedural themed lobby: shell, vats, pipes, lamps,
      blast door, console + billboard)
- [x] LobbyServer (ready set, billboard, re-validated 3s countdown)
- [x] GameLoopServer loop integration + teleports; getPhase() exposed
- [x] CharacterSpawner spawns to lobby during Waiting, arena otherwise
- [x] GameConfig.Lobby + GameString lobby strings; Result button relabeled
- [x] Unit gate 22/22 PASS; selene clean (6 pre-existing warnings)
- [x] rojo build OK; headless boot smoke 16/16 PASS
- [ ] Manual playtest in Studio (solo + 2-client ready-up + full loop)
- [ ] Visual iteration on lobby theming (Studio MCP not connected this
      session — reconnect it to iterate with screenshots)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby (code is source of truth, MCP for visual
  iteration); start rule readyCount >= max(1, min(MinPlayers, players)),
  MinPlayers = 2; diegetic prompt + server-driven billboard (no new remotes).

## How to play

`rojo serve` → connect in Studio → Play. You spawn in the lobby; press the
red console button (READY UP) → 3s countdown → teleport to the Test Lab.
Multi-client: Test tab → Clients & Servers (2+ players), both must ready up.

## Open questions

- Lobby lighting pass (fog/ClockTime) deferred — must re-check arena
  telegraph readability if done.
- Tuning pass after first playtest (telegraph times, dash hit radius).
- No sounds yet (template SoundManager available; deliberate scope cut).
---

## Session End: 20260818_120032
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_120152
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Underground Lobby & Ready-Up Start
Task: Implemented — ready for in-Studio playtest
<!-- /STATUS -->

## Current task

Lobby feature implemented (2026-08-18): players spawn in a dark underground
chemical-factory lobby, ready up via a console ProximityPrompt showing
`READY n/required`, and are teleported into the Test Lab when the minimum is
met. After the Result screen, "BACK TO THE LOBBY" returns everyone. See
`docs/architecture/adr-002-lobby-ready-up.md`.

## Progress checklist

- [x] LobbyRules (pure start rule) — TDD, 8 new tests
- [x] LobbyBuilder (procedural themed lobby: shell, vats, pipes, lamps,
      blast door, console + billboard)
- [x] LobbyServer (ready set, billboard, re-validated 3s countdown)
- [x] GameLoopServer loop integration + teleports; getPhase() exposed
- [x] CharacterSpawner spawns to lobby during Waiting, arena otherwise
- [x] GameConfig.Lobby + GameString lobby strings; Result button relabeled
- [x] Unit gate 22/22 PASS; selene clean (6 pre-existing warnings)
- [x] rojo build OK; headless boot smoke 16/16 PASS
- [ ] Manual playtest in Studio (solo + 2-client ready-up + full loop)
- [ ] Visual iteration on lobby theming (Studio MCP not connected this
      session — reconnect it to iterate with screenshots)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby (code is source of truth, MCP for visual
  iteration); start rule readyCount >= max(1, min(MinPlayers, players)),
  MinPlayers = 2; diegetic prompt + server-driven billboard (no new remotes).

## How to play

`rojo serve` → connect in Studio → Play. You spawn in the lobby; press the
red console button (READY UP) → 3s countdown → teleport to the Test Lab.
Multi-client: Test tab → Clients & Servers (2+ players), both must ready up.

## Open questions

- Lobby lighting pass (fog/ClockTime) deferred — must re-check arena
  telegraph readability if done.
- Tuning pass after first playtest (telegraph times, dash hit radius).
- No sounds yet (template SoundManager available; deliberate scope cut).
---

## Session End: 20260818_120152
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_120345
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Underground Lobby & Ready-Up Start
Task: Implemented — ready for in-Studio playtest
<!-- /STATUS -->

## Current task

Lobby feature implemented (2026-08-18): players spawn in a dark underground
chemical-factory lobby, ready up via a console ProximityPrompt showing
`READY n/required`, and are teleported into the Test Lab when the minimum is
met. After the Result screen, "BACK TO THE LOBBY" returns everyone. See
`docs/architecture/adr-002-lobby-ready-up.md`.

## Progress checklist

- [x] LobbyRules (pure start rule) — TDD, 8 new tests
- [x] LobbyBuilder (procedural themed lobby: shell, vats, pipes, lamps,
      blast door, console + billboard)
- [x] LobbyServer (ready set, billboard, re-validated 3s countdown)
- [x] GameLoopServer loop integration + teleports; getPhase() exposed
- [x] CharacterSpawner spawns to lobby during Waiting, arena otherwise
- [x] GameConfig.Lobby + GameString lobby strings; Result button relabeled
- [x] Unit gate 22/22 PASS; selene clean (6 pre-existing warnings)
- [x] rojo build OK; headless boot smoke 16/16 PASS
- [ ] Manual playtest in Studio (solo + 2-client ready-up + full loop)
- [ ] Visual iteration on lobby theming (Studio MCP not connected this
      session — reconnect it to iterate with screenshots)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby (code is source of truth, MCP for visual
  iteration); start rule readyCount >= max(1, min(MinPlayers, players)),
  MinPlayers = 2; diegetic prompt + server-driven billboard (no new remotes).

## How to play

`rojo serve` → connect in Studio → Play. You spawn in the lobby; press the
red console button (READY UP) → 3s countdown → teleport to the Test Lab.
Multi-client: Test tab → Clients & Servers (2+ players), both must ready up.

## Open questions

- Lobby lighting pass (fog/ClockTime) deferred — must re-check arena
  telegraph readability if done.
- Tuning pass after first playtest (telegraph times, dash hit radius).
- No sounds yet (template SoundManager available; deliberate scope cut).
---

## Session End: 20260818_120345
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_120759
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber v1 implemented + playtested — chambers 2–3 chaining and monster-in-maze are next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [ ] Chambers 2–3 chaining (3 connected chambers per run)
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_120759
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_124652
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber v1 implemented + playtested — chambers 2–3 chaining and monster-in-maze are next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [ ] Chambers 2–3 chaining (3 connected chambers per run)
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_124652
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_125645
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber v1 implemented + playtested — chambers 2–3 chaining and monster-in-maze are next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [ ] Chambers 2–3 chaining (3 connected chambers per run)
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_125645
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/UILayerId.luau
src/ServerScriptService/start.server.luau
src/ServerStorage/Source/CharacterSpawner.luau
---

## Archived Session State: 20260818_131043
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber chain 1→2→3 shipped + verified — monster-in-maze is next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_131043
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
---

## Archived Session State: 20260818_131135
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber chain 1→2→3 shipped + verified — monster-in-maze is next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_131135
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
---

## Archived Session State: 20260818_135130
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber chain 1→2→3 shipped + verified — monster-in-maze is next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_135130
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/HitCause.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/CharacterSpawner.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
---

## Archived Session State: 20260818_135531
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Procedural Chamber (RE2-style maze)
Task: Chamber chain 1→2→3 shipped + verified — monster-in-maze is next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [ ] Monster stalking inside the maze (needs its own design + ADR)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_135531
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/HitCause.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/CharacterSpawner.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
---

## Archived Session State: 20260818_140009
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Full game loop (monster in the chambers)
Task: Shipped + fail-path verified live — win-path playthrough and tuning next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster speed/cooldowns after playtests; corridor length
- [ ] Commit the chaining + monster work (user has committed through v1)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_140009
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/HitCause.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/CharacterSpawner.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
---

## Archived Session State: 20260818_141815
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Full game loop (monster in the chambers)
Task: Shipped + fail-path verified live — win-path playthrough and tuning next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [ ] Commit the chaining + monster work (user has committed through v1)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_141815
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/HitCause.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/CharacterSpawner.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
---

## Archived Session State: 20260818_151345
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Full game loop (monster in the chambers)
Task: Shipped + fail-path verified live — win-path playthrough and tuning next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [ ] Commit the chaining + monster work (user has committed through v1)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_151345
### Commits
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
default.project.json
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/Lighting/Atmosphere.model.json
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/HitCause.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/CharacterSpawner.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
---

## Archived Session State: 20260818_151555
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Full game loop (monster in the chambers)
Task: Shipped + fail-path verified live — win-path playthrough and tuning next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_151555
### Commits
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
production/session-logs/session-log.md
---

## Archived Session State: 20260818_155826
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Full game loop (monster in the chambers)
Task: Shipped + fail-path verified live — win-path playthrough and tuning next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_155826
### Commits
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ServerStorage/Source/MonsterGame/Attacks/BombBellyAttack.luau
src/ServerStorage/Source/MonsterGame/Attacks/LaserEyeAttack.luau
src/ServerStorage/Source/MonsterGame/Attacks/RocketLegsAttack.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_160101
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Full game loop (monster in the chambers)
Task: Shipped + fail-path verified live — win-path playthrough and tuning next
<!-- /STATUS -->

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_160101
### Commits
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
production/session-logs/session-log.md
---

## Archived Session State: 20260818_204325
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_204325
### Commits
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
---

## Archived Session State: 20260818_205231
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_205231
### Commits
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
14b3e2a Add BUILD A MONSTER prototype, lobby, and procedural chamber v1
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/HorrorLighting.luau
---

## Archived Session State: 20260818_211019
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_211019
### Commits
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/HorrorLighting.luau
---

## Archived Session State: 20260818_211438
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_211438
### Commits
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Attribute.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/HorrorLighting.luau
---

## Archived Session State: 20260818_213305
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_213305
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
---

## Archived Session State: 20260818_213334
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_213334
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
---

## Archived Session State: 20260818_215323
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Movement — sprint + stamina
Task: Implemented, unit gate 61/61 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_215323
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
---

## Archived Session State: 20260818_220323
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate
Task: Implemented, unit gate 76/76 PASS; needs an in-Studio feel pass
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

Not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads), and no client-side tell for the alert mode (no music /
UI change when it spots you) — the snapshot carries no alert field.

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_220323
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/monster-in-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
---

## Archived Session State: 20260818_222458
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_222458
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/monster-in-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/SharedConstants/Attribute.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
---

## Archived Session State: 20260818_222926
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_222926
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/SharedConstants/Attribute.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
---

## Archived Session State: 20260818_222940
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_222940
### Commits
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/SharedConstants/Attribute.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
---

## Archived Session State: 20260818_223124
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_223124
### Commits
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
---

## Archived Session State: 20260818_223301
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_223301
### Commits
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
---

## Archived Session State: 20260818_223345
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_223345
### Commits
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
---

## Archived Session State: 20260818_223647
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_223647
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
---

## Archived Session State: 20260818_223750
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_223750
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
---

## Archived Session State: 20260818_223938
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- No sounds yet; lobby lighting pass still deferred.
---

## Session End: 20260818_223938
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_224111
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Lobby lighting pass still deferred.
---

## Session End: 20260818_224111
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_225212
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Lobby lighting pass still deferred.
---

## Session End: 20260818_225212
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_230414
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.
---

## Session End: 20260818_230414
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_230926
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).
---

## Session End: 20260818_230926
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
f4377c7 Wire the full game: chamber chain, hunting monster, horror lighting
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_232317
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).
---

## Session End: 20260818_232317
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
### Uncommitted Changes
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/ArenaObjectName.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/StaminaClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
---

## Archived Session State: 20260818_232859
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Implemented, unit gate 76/76 PASS; eye tell never rendered — verify in Studio
<!-- /STATUS -->

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).

**Batch 2 DONE — Tar Glands + Iron Lung.** (2026-08-18)

Tar Glands (Attack, ★2): fires from the chase (`Monster.TarIntervalSeconds` 7s,
needs LOS within `TarRangeStuds` 40). Sacs swell 0.5s, then 1–2 patches land
where players are standing (never following them, Bomb-Belly-style placement,
`PatchMinSeparationStuds` apart). Zero Integrity damage — a patch refuses sprint
while you are in it and for 2s after. Patches are server-owned Parts in the
`ArenaObjectName.TarPatchFolder` Workspace folder (`TarPatchServer`), and each
client tests its own character against that folder (`TarRules` +
`StaminaClient`) — no remote. HUD bar goes tar-grey while locked (a full bar
that still refuses needed an explanation).

Iron Lung (Attack, ★2): fires on the Patrol/Investigate → Chase transition on a
12s cooldown (`Monster.ScreamCooldownSeconds`), so chase yo-yo cannot spam it.
Two halves: breath — `RemoteEvents.MonsterScream` (new) carries origin/radius/
drain, each client halves its own remaining bar and holds regen off
(`IronLungRules` + `StaminaClient.applyScreamDrain`) + a banner; exits — every
open door within 45 studs slams in 0.35s via the new
`ChamberBuilder.slamDoor`, EXCEPT any door with a player within 6 studs.

Two structural changes worth remembering:
- `ChamberBuilder.openDoor` now DISABLES its prompt instead of destroying it.
  Destroying it meant a slammed door could never be reopened (and killed
  ChamberServer's Triggered connection). `slideDoorTo` gained an optional
  duration override and abs() on the remaining travel so it can run in reverse.
- `GameLoopServer.getRunnableAttackIds()` filters the dormant arena rotation to
  attacks that actually have a runner in `Attacks/`. Tar Glands and Iron Lung
  are chamber-only (implemented in ChamberMonsterServer), so flipping
  `UseChamberPrototype = false` can no longer crash on a nil runner.

Audio TODO: no dedicated scream or vent-hiss asset; both reuse existing stingers
(chase / growl). Swap when free assets are sourced.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 133 tests, 0 failures (15 new: `TarRules`, `IronLungRules`). NOTE: one
earlier run reported 2 failures in `ChamberPlanner_generation_test`
(`RoomPaddingCells` nil) — that was a race with a concurrent GameConfig save
from the chamber-tuning work in flight, not a real break; the re-run is green.
Studio playtest of feel for batches 1–2 still NOT done.

Next: batch 3 (Relay Hunger + Third Eye) — the un-press guardrails (1 at a
time, max 2/chamber, never after all relays are pressed) and a second
grid-pathing rig.
---

## Session End: 20260818_232859
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/ArenaObjectName.luau
src/ReplicatedStorage/Source/MonsterGame/ChamberPlanner.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/StaminaClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
tests/unit/monstergame/ChamberPlanner_generation_test.luau
---

## Archived Session State: 20260818_233215
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Long corridors landed (padding 3 + 300-stud footprint); unit gate 132/132 PASS — playtest for feel pending
<!-- /STATUS -->

## 2026-08-18 — Long corridors between chamber rooms (this session)

Complaint: the chamber read as "a series of connected rooms". Cause: rooms were
inset only 1 cell inside their BSP leaf, so the only non-room space between
neighbours was the 2-cell wall gutter (~8 studs) — a link, not a hallway.

Fix (padding + bigger footprint, chosen over a corridor-spine rewrite):

- `GameConfig.Chamber.RoomPaddingCells = 3` (new knob) — solid gutter kept
  between a room and its leaf border, so two rooms across a seam are 2x that
  apart and the corridor carved between them runs through all 24 studs.
  `ChamberPlanner.makeRoomRect` uses it in place of the hardcoded 1; the random
  shrink dropped from `leaf/4` to `leaf/6` (padding carries the length now).
- Footprint 240 -> 300 studs (grid 60x60 -> 75x75), `LeafMinCells` 12 -> 15,
  `LeafMaxCells` 20 -> 24, so rooms keep their old size and corridors are net
  new space. No other planner logic changed — carving, doorways, relay spread,
  exit pocket and connectivity BFS are untouched.
- `GameConfig.Lighting.LampSpacingStuds = 28` (new knob) +
  `ChamberBuilder.lampPointsForRect`: one fixture per 28 studs along a ceiling
  slab's long axis, applied to corridor AND room ceilings. A long hallway is
  now a chain of pools instead of one lit patch (49 lamps on the sample seed).

Measured over 30 seeds: 15.0 rooms avg (was 12-16), 0 generation retries, room
sides 32-92 studs, longest straight corridor per chamber 32 studs worst case,
~52 median, up to 204.

Verified: `./tools/run-unit-tests.sh` PASS — 132 tests, 0 failures (2 new in
`ChamberPlanner_generation_test`: room-pair separation >= 2 * padding, and
every seed has a corridor run >= 2 * padding). `selene src/` 0 errors (6
pre-existing template warnings), `rojo build` OK. Edit-mode Studio screenshots
(seed 2007, 15 rooms / 353 parts): top-down shows rooms as islands joined by
hallways; eye-level down the 56-stud corridor shows the lamp chain receding.
GDD `design/gdd/procedural-chamber.md` updated (§4 formulas incl. a corridor
length section, §7 knobs, §8 criteria 8-9 automated + 15 manual).

Still to do: live playtest for feel — traversal time per chamber is up ~25%
with `ChamberCount = 3`, and the monster's patrol knobs were tuned at 240
studs. Both are tuning calls, no code pending.

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).

**Batch 2 DONE — Tar Glands + Iron Lung.** (2026-08-18)

Tar Glands (Attack, ★2): fires from the chase (`Monster.TarIntervalSeconds` 7s,
needs LOS within `TarRangeStuds` 40). Sacs swell 0.5s, then 1–2 patches land
where players are standing (never following them, Bomb-Belly-style placement,
`PatchMinSeparationStuds` apart). Zero Integrity damage — a patch refuses sprint
while you are in it and for 2s after. Patches are server-owned Parts in the
`ArenaObjectName.TarPatchFolder` Workspace folder (`TarPatchServer`), and each
client tests its own character against that folder (`TarRules` +
`StaminaClient`) — no remote. HUD bar goes tar-grey while locked (a full bar
that still refuses needed an explanation).

Iron Lung (Attack, ★2): fires on the Patrol/Investigate → Chase transition on a
12s cooldown (`Monster.ScreamCooldownSeconds`), so chase yo-yo cannot spam it.
Two halves: breath — `RemoteEvents.MonsterScream` (new) carries origin/radius/
drain, each client halves its own remaining bar and holds regen off
(`IronLungRules` + `StaminaClient.applyScreamDrain`) + a banner; exits — every
open door within 45 studs slams in 0.35s via the new
`ChamberBuilder.slamDoor`, EXCEPT any door with a player within 6 studs.

Two structural changes worth remembering:
- `ChamberBuilder.openDoor` now DISABLES its prompt instead of destroying it.
  Destroying it meant a slammed door could never be reopened (and killed
  ChamberServer's Triggered connection). `slideDoorTo` gained an optional
  duration override and abs() on the remaining travel so it can run in reverse.
- `GameLoopServer.getRunnableAttackIds()` filters the dormant arena rotation to
  attacks that actually have a runner in `Attacks/`. Tar Glands and Iron Lung
  are chamber-only (implemented in ChamberMonsterServer), so flipping
  `UseChamberPrototype = false` can no longer crash on a nil runner.

Audio TODO: no dedicated scream or vent-hiss asset; both reuse existing stingers
(chase / growl). Swap when free assets are sourced.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 133 tests, 0 failures (15 new: `TarRules`, `IronLungRules`). NOTE: one
earlier run reported 2 failures in `ChamberPlanner_generation_test`
(`RoomPaddingCells` nil) — that was a race with a concurrent GameConfig save
from the chamber-tuning work in flight, not a real break; the re-run is green.
Studio playtest of feel for batches 1–2 still NOT done.

Next: batch 3 (Relay Hunger + Third Eye) — the un-press guardrails (1 at a
time, max 2/chamber, never after all relays are pressed) and a second
grid-pathing rig.
---

## Session End: 20260818_233215
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/ArenaObjectName.luau
src/ReplicatedStorage/Source/MonsterGame/ChamberPlanner.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/StaminaClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
tests/unit/monstergame/ChamberPlanner_generation_test.luau
---

## Archived Session State: 20260818_234343
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Long corridors landed (padding 3 + 300-stud footprint); unit gate 132/132 PASS — playtest for feel pending
<!-- /STATUS -->

## 2026-08-18 — Long corridors between chamber rooms (this session)

Complaint: the chamber read as "a series of connected rooms". Cause: rooms were
inset only 1 cell inside their BSP leaf, so the only non-room space between
neighbours was the 2-cell wall gutter (~8 studs) — a link, not a hallway.

Fix (padding + bigger footprint, chosen over a corridor-spine rewrite):

- `GameConfig.Chamber.RoomPaddingCells = 3` (new knob) — solid gutter kept
  between a room and its leaf border, so two rooms across a seam are 2x that
  apart and the corridor carved between them runs through all 24 studs.
  `ChamberPlanner.makeRoomRect` uses it in place of the hardcoded 1; the random
  shrink dropped from `leaf/4` to `leaf/6` (padding carries the length now).
- Footprint 240 -> 300 studs (grid 60x60 -> 75x75), `LeafMinCells` 12 -> 15,
  `LeafMaxCells` 20 -> 24, so rooms keep their old size and corridors are net
  new space. No other planner logic changed — carving, doorways, relay spread,
  exit pocket and connectivity BFS are untouched.
- `GameConfig.Lighting.LampSpacingStuds = 28` (new knob) +
  `ChamberBuilder.lampPointsForRect`: one fixture per 28 studs along a ceiling
  slab's long axis, applied to corridor AND room ceilings. A long hallway is
  now a chain of pools instead of one lit patch (49 lamps on the sample seed).

Measured over 30 seeds: 15.0 rooms avg (was 12-16), 0 generation retries, room
sides 32-92 studs, longest straight corridor per chamber 32 studs worst case,
~52 median, up to 204.

Verified: `./tools/run-unit-tests.sh` PASS — 132 tests, 0 failures (2 new in
`ChamberPlanner_generation_test`: room-pair separation >= 2 * padding, and
every seed has a corridor run >= 2 * padding). `selene src/` 0 errors (6
pre-existing template warnings), `rojo build` OK. Edit-mode Studio screenshots
(seed 2007, 15 rooms / 353 parts): top-down shows rooms as islands joined by
hallways; eye-level down the 56-stud corridor shows the lamp chain receding.
GDD `design/gdd/procedural-chamber.md` updated (§4 formulas incl. a corridor
length section, §7 knobs, §8 criteria 8-9 automated + 15 manual).

Still to do: live playtest for feel — traversal time per chamber is up ~25%
with `ChamberCount = 3`, and the monster's patrol knobs were tuned at 240
studs. Both are tuning calls, no code pending.

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).

**Batch 2 DONE — Tar Glands + Iron Lung.** (2026-08-18)

Tar Glands (Attack, ★2): fires from the chase (`Monster.TarIntervalSeconds` 7s,
needs LOS within `TarRangeStuds` 40). Sacs swell 0.5s, then 1–2 patches land
where players are standing (never following them, Bomb-Belly-style placement,
`PatchMinSeparationStuds` apart). Zero Integrity damage — a patch refuses sprint
while you are in it and for 2s after. Patches are server-owned Parts in the
`ArenaObjectName.TarPatchFolder` Workspace folder (`TarPatchServer`), and each
client tests its own character against that folder (`TarRules` +
`StaminaClient`) — no remote. HUD bar goes tar-grey while locked (a full bar
that still refuses needed an explanation).

Iron Lung (Attack, ★2): fires on the Patrol/Investigate → Chase transition on a
12s cooldown (`Monster.ScreamCooldownSeconds`), so chase yo-yo cannot spam it.
Two halves: breath — `RemoteEvents.MonsterScream` (new) carries origin/radius/
drain, each client halves its own remaining bar and holds regen off
(`IronLungRules` + `StaminaClient.applyScreamDrain`) + a banner; exits — every
open door within 45 studs slams in 0.35s via the new
`ChamberBuilder.slamDoor`, EXCEPT any door with a player within 6 studs.

Two structural changes worth remembering:
- `ChamberBuilder.openDoor` now DISABLES its prompt instead of destroying it.
  Destroying it meant a slammed door could never be reopened (and killed
  ChamberServer's Triggered connection). `slideDoorTo` gained an optional
  duration override and abs() on the remaining travel so it can run in reverse.
- `GameLoopServer.getRunnableAttackIds()` filters the dormant arena rotation to
  attacks that actually have a runner in `Attacks/`. Tar Glands and Iron Lung
  are chamber-only (implemented in ChamberMonsterServer), so flipping
  `UseChamberPrototype = false` can no longer crash on a nil runner.

Audio TODO: no dedicated scream or vent-hiss asset; both reuse existing stingers
(chase / growl). Swap when free assets are sourced.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 133 tests, 0 failures (15 new: `TarRules`, `IronLungRules`). NOTE: one
earlier run reported 2 failures in `ChamberPlanner_generation_test`
(`RoomPaddingCells` nil) — that was a race with a concurrent GameConfig save
from the chamber-tuning work in flight, not a real break; the re-run is green.
Studio playtest of feel for batches 1–2 still NOT done.

Next: batch 3 (Relay Hunger + Third Eye) — the un-press guardrails (1 at a
time, max 2/chamber, never after all relays are pressed) and a second
grid-pathing rig.
---

## Session End: 20260818_234343
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/ArenaObjectName.luau
src/ReplicatedStorage/Source/MonsterGame/ChamberPlanner.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/StaminaClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/MonsterSenses.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
tests/unit/monstergame/ChamberPlanner_generation_test.luau
---

## Archived Session State: 20260818_234830
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Long corridors landed (padding 3 + 300-stud footprint); unit gate 132/132 PASS — playtest for feel pending
<!-- /STATUS -->

## 2026-08-18 — Long corridors between chamber rooms (this session)

Complaint: the chamber read as "a series of connected rooms". Cause: rooms were
inset only 1 cell inside their BSP leaf, so the only non-room space between
neighbours was the 2-cell wall gutter (~8 studs) — a link, not a hallway.

Fix (padding + bigger footprint, chosen over a corridor-spine rewrite):

- `GameConfig.Chamber.RoomPaddingCells = 3` (new knob) — solid gutter kept
  between a room and its leaf border, so two rooms across a seam are 2x that
  apart and the corridor carved between them runs through all 24 studs.
  `ChamberPlanner.makeRoomRect` uses it in place of the hardcoded 1; the random
  shrink dropped from `leaf/4` to `leaf/6` (padding carries the length now).
- Footprint 240 -> 300 studs (grid 60x60 -> 75x75), `LeafMinCells` 12 -> 15,
  `LeafMaxCells` 20 -> 24, so rooms keep their old size and corridors are net
  new space. No other planner logic changed — carving, doorways, relay spread,
  exit pocket and connectivity BFS are untouched.
- `GameConfig.Lighting.LampSpacingStuds = 28` (new knob) +
  `ChamberBuilder.lampPointsForRect`: one fixture per 28 studs along a ceiling
  slab's long axis, applied to corridor AND room ceilings. A long hallway is
  now a chain of pools instead of one lit patch (49 lamps on the sample seed).

Measured over 30 seeds: 15.0 rooms avg (was 12-16), 0 generation retries, room
sides 32-92 studs, longest straight corridor per chamber 32 studs worst case,
~52 median, up to 204.

Verified: `./tools/run-unit-tests.sh` PASS — 132 tests, 0 failures (2 new in
`ChamberPlanner_generation_test`: room-pair separation >= 2 * padding, and
every seed has a corridor run >= 2 * padding). `selene src/` 0 errors (6
pre-existing template warnings), `rojo build` OK. Edit-mode Studio screenshots
(seed 2007, 15 rooms / 353 parts): top-down shows rooms as islands joined by
hallways; eye-level down the 56-stud corridor shows the lamp chain receding.
GDD `design/gdd/procedural-chamber.md` updated (§4 formulas incl. a corridor
length section, §7 knobs, §8 criteria 8-9 automated + 15 manual).

Still to do: live playtest for feel — traversal time per chamber is up ~25%
with `ChamberCount = 3`, and the monster's patrol knobs were tuned at 240
studs. Both are tuning calls, no code pending.

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).

**Batch 2 DONE — Tar Glands + Iron Lung.** (2026-08-18)

Tar Glands (Attack, ★2): fires from the chase (`Monster.TarIntervalSeconds` 7s,
needs LOS within `TarRangeStuds` 40). Sacs swell 0.5s, then 1–2 patches land
where players are standing (never following them, Bomb-Belly-style placement,
`PatchMinSeparationStuds` apart). Zero Integrity damage — a patch refuses sprint
while you are in it and for 2s after. Patches are server-owned Parts in the
`ArenaObjectName.TarPatchFolder` Workspace folder (`TarPatchServer`), and each
client tests its own character against that folder (`TarRules` +
`StaminaClient`) — no remote. HUD bar goes tar-grey while locked (a full bar
that still refuses needed an explanation).

Iron Lung (Attack, ★2): fires on the Patrol/Investigate → Chase transition on a
12s cooldown (`Monster.ScreamCooldownSeconds`), so chase yo-yo cannot spam it.
Two halves: breath — `RemoteEvents.MonsterScream` (new) carries origin/radius/
drain, each client halves its own remaining bar and holds regen off
(`IronLungRules` + `StaminaClient.applyScreamDrain`) + a banner; exits — every
open door within 45 studs slams in 0.35s via the new
`ChamberBuilder.slamDoor`, EXCEPT any door with a player within 6 studs.

Two structural changes worth remembering:
- `ChamberBuilder.openDoor` now DISABLES its prompt instead of destroying it.
  Destroying it meant a slammed door could never be reopened (and killed
  ChamberServer's Triggered connection). `slideDoorTo` gained an optional
  duration override and abs() on the remaining travel so it can run in reverse.
- `GameLoopServer.getRunnableAttackIds()` filters the dormant arena rotation to
  attacks that actually have a runner in `Attacks/`. Tar Glands and Iron Lung
  are chamber-only (implemented in ChamberMonsterServer), so flipping
  `UseChamberPrototype = false` can no longer crash on a nil runner.

Audio TODO: no dedicated scream or vent-hiss asset; both reuse existing stingers
(chase / growl). Swap when free assets are sourced.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 133 tests, 0 failures (15 new: `TarRules`, `IronLungRules`). NOTE: one
earlier run reported 2 failures in `ChamberPlanner_generation_test`
(`RoomPaddingCells` nil) — that was a race with a concurrent GameConfig save
from the chamber-tuning work in flight, not a real break; the re-run is green.
Studio playtest of feel for batches 1–2 still NOT done.

Next: batch 3 (Relay Hunger + Third Eye) — the un-press guardrails (1 at a
time, max 2/chamber, never after all relays are pressed) and a second
grid-pathing rig.

**Batch 3 DONE — Relay Hunger + Third Eye.** (2026-08-18) Pool is now 9.

Relay Hunger (Passive, ★3): only while prowling, standing within 10 studs of a
PRESSED relay for 8s unwatched flips it back to red. Any player with grid LOS to
the monster interrupts and resets the hold to FULL (no partial credit); switching
relays banks nothing. Relay light goes amber while it works = "still savable".
Guardrails: max 2 drains/chamber (reset per chamber), never once all relays are
pressed (exit open = locked in), drained relays are re-pressable. Ownership
split: brain fires `ChamberMonsterServer.relayDrained` (Signal), ChamberServer
does the un-press + tally + snapshot, client announces on a relaysPressed
DECREASE (no new remote).

Third Eye (Passive, ★3): new `ThirdEyeRig` — a floating eye that detaches from
the body at wake, patrols the farthest room the body isn't heading for, and
reports: anything it senses makes the BODY chase (its own eyes win when it has
someone). Grid-pathed on the same walkable grid + same grid LOS, so walls/closed
doors hide you from it identically. Wider cone (150°) but shorter range (40 vs
55) and slow (8 studs/s, below the 10 walk) so it can be flanked-proof yet
out-ranged and out-walked. Indestructible. Iris amber → red on sight. Moves on
its own Heartbeat pass so it keeps watching while the body attacks or vents.

Reusable bit: `MonsterSenses.canSense` now takes an optional
`SenseConfigType` (5th param, defaults to GameConfig.Monster) — that's how the
eye reuses the tested cone/range/LOS geometry with its own numbers.

Two more one-way→reversible fixes (same class as batch 2's door prompt):
`markRelayPressed` disables its prompt + highlight instead of destroying them.
Noted in procedural-chamber.md's dependencies: "pressed" and "open" are no
longer one-way states.

Bug I made and fixed mid-build: `local _, pos = if cond then f() else nil, nil`
parses as `(if…) , nil` so the second return was always dropped — silently. Now
a plain if statement. Worth remembering: never use an if-expression to capture a
multi-return.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 147 tests, 0 failures (14 new: `RelayHungerRules` + 3 Third-Eye sense
cases appended to `MonsterSenses_logic_test`). Two of my new tests failed first
on wrong assumptions (a re-targeting tick resets the hold rather than counting
down) — the rules were right, the assertions were fixed.

STILL NOT DONE: Studio playtest of feel for all three batches. Highest-value
checks: does the 3s vent read as an opportunity; is the 18Hz strobe dread or
annoyance; does losing a relay feel unfair (the amber warning is the mitigation);
can players tell the Third Eye is what spotted them.
---

## Session End: 20260818_234830
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/ArenaObjectName.luau
src/ReplicatedStorage/Source/MonsterGame/ChamberPlanner.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/StaminaClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/MonsterSenses.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
tests/unit/monstergame/ChamberPlanner_generation_test.luau
tests/unit/monstergame/MonsterSenses_logic_test.luau
---

## Archived Session State: 20260818_235449
# Session State

<!-- STATUS -->
Epic: BUILD A MONSTER... THEN RUN! Prototype
Feature: Monster AI — patrol / chase / investigate + eye tell
Task: Long corridors landed (padding 3 + 300-stud footprint); unit gate 132/132 PASS — playtest for feel pending
<!-- /STATUS -->

## 2026-08-18 — Long corridors between chamber rooms (this session)

Complaint: the chamber read as "a series of connected rooms". Cause: rooms were
inset only 1 cell inside their BSP leaf, so the only non-room space between
neighbours was the 2-cell wall gutter (~8 studs) — a link, not a hallway.

Fix (padding + bigger footprint, chosen over a corridor-spine rewrite):

- `GameConfig.Chamber.RoomPaddingCells = 3` (new knob) — solid gutter kept
  between a room and its leaf border, so two rooms across a seam are 2x that
  apart and the corridor carved between them runs through all 24 studs.
  `ChamberPlanner.makeRoomRect` uses it in place of the hardcoded 1; the random
  shrink dropped from `leaf/4` to `leaf/6` (padding carries the length now).
- Footprint 240 -> 300 studs (grid 60x60 -> 75x75), `LeafMinCells` 12 -> 15,
  `LeafMaxCells` 20 -> 24, so rooms keep their old size and corridors are net
  new space. No other planner logic changed — carving, doorways, relay spread,
  exit pocket and connectivity BFS are untouched.
- `GameConfig.Lighting.LampSpacingStuds = 28` (new knob) +
  `ChamberBuilder.lampPointsForRect`: one fixture per 28 studs along a ceiling
  slab's long axis, applied to corridor AND room ceilings. A long hallway is
  now a chain of pools instead of one lit patch (49 lamps on the sample seed).

Measured over 30 seeds: 15.0 rooms avg (was 12-16), 0 generation retries, room
sides 32-92 studs, longest straight corridor per chamber 32 studs worst case,
~52 median, up to 204.

Verified: `./tools/run-unit-tests.sh` PASS — 132 tests, 0 failures (2 new in
`ChamberPlanner_generation_test`: room-pair separation >= 2 * padding, and
every seed has a corridor run >= 2 * padding). `selene src/` 0 errors (6
pre-existing template warnings), `rojo build` OK. Edit-mode Studio screenshots
(seed 2007, 15 rooms / 353 parts): top-down shows rooms as islands joined by
hallways; eye-level down the 56-stud corridor shows the lamp chain receding.
GDD `design/gdd/procedural-chamber.md` updated (§4 formulas incl. a corridor
length section, §7 knobs, §8 criteria 8-9 automated + 15 manual).

Still to do: live playtest for feel — traversal time per chamber is up ~25%
with `ChamberCount = 3`, and the monster's patrol knobs were tuned at 240
studs. Both are tuning calls, no code pending.

## 2026-08-18 — Monster patrol + perception (this session)

The monster no longer wakes omniscient. New alert state machine, all
uncommitted:

- `MonsterGame/MonsterAlertMode.luau` — Patrol | Investigate | Chase enum.
- `MonsterGame/MonsterSenses.luau` — pure: `canSense` (grid LOS AND (forward
  cone within `SightRangeStuds` OR within `ProximitySenseRadiusStuds`)) and
  `step` (the transitions). Unit-tested in
  `tests/unit/monstergame/MonsterSenses_logic_test.luau` (12 cases).
- `ChamberMonsterServer.luau` — think loop rewritten around the modes.
  Patrol walks a circuit of rooms holding *unpressed* relays (nearest
  unswept first; all relay rooms + exit once every relay is down), pausing
  `PatrolPauseSeconds` to turn in place at each arrival and at the point
  where it gives up a search. Chase = old behaviour but only on a sensed
  player. Investigate walks to the last known position for
  `LoseSightGraceSeconds`. Mutation attacks fire in Chase only; contact
  damage and door-opening stay live in every mode. Public API unchanged
  (placeDormant / release / stop), plus a new `getAlertMode()`.
- `GameConfig.Monster` — 8 new knobs (Sight*, ProximitySense*,
  LoseSightGrace*, Patrol*).
- `design/gdd/monster-in-chamber.md` — §§1–5, 7, 8 rewritten for the new
  rules; acceptance criteria renumbered (automated 1–5, manual 6–11).

The "it has seen you" tell (same session, uncommitted):

- `Attribute.MonsterAlert` — per character, a `MonsterAlertMode` value,
  absent when the monster is unaware. Published by `ChamberMonsterServer`
  (`publishAlert`/`publishAlerts`, written only on change) for EVERY sensed
  player, not just the chase target; the players it could see when sight was
  lost stay marked "Investigate" while it searches. Same replication model as
  `Attribute.FlashlightOn` — no new remotes.
- `MonsterGame/Client/AlertEyeClient.luau` — draws the eye per character from
  that attribute: BillboardGui over the head, AlwaysOnTop, built from frames
  (stadium sclera with ClipsDescendants, RelativeXX iris/pupil so the lid
  clips instead of shrinking them). Chase = open, red, pulsing; Investigate =
  narrowed, amber, dimmed; one `searchBlend` drives colour, narrowing, dim,
  and pulse damping. Started from `MonsterGameClient.start()`.
- Knobs in `GameConfig.AlertEye`.

NOT VERIFIED IN STUDIO — no Studio was connected this session, so the eye has
never actually been rendered. First thing to do next session: `rojo serve`,
Play, then from the server console
`game.Players.<name>.Character:SetAttribute("MonsterAlert", "Chase")` (and
`"Investigate"`, and `nil`) to check the three states without waiting for a
real chase.

Also not yet done: in-Studio feel pass (cone width, patrol pace, whether the
give-up scan reads).

## 2026-08-18 — Sprint + stamina (this session)

Two movement changes landed on top of the chamber loop:

1. **Hit knockback** (committed `75d80eb`, pushed): every monster hit with a
   known source point flings the player away from it —
   `MonsterGame/computeFlingVelocity.luau` (pure) +
   `PlayerStateServer._fling`, knobs in `GameConfig.Player.Fling*`.
2. **Sprint + stamina** (uncommitted): walk 10 / sprint 20 studs, 100 stamina
   draining 16/s (6.25s of sprint) and regenerating 25/s after a 1s pause;
   running dry locks sprint out until 30% has refilled. Files:
   `MonsterGame/StaminaRules.luau` (pure state machine),
   `MonsterGame/Client/StaminaClient.luau` (ContextActionService: Shift +
   gamepad L2, per-frame step, speed via `LocalWalkJumpManager` walk
   ValueManager — never `Humanoid.WalkSpeed`), stamina meter + touch-only hold
   button in `UISurvivalHud`, wiring in `MonsterGameClient.start()`, knobs in
   `GameConfig.Stamina`.

Balance consequence: the monster's 13 studs/s now sits between walk (10) and
sprint (20) on purpose — walkers lose ground, sprinters escape, stamina is the
chase resource. `GameConfig.Monster` comments updated to say so.

Not yet done: in-Studio feel pass (drain rate, 30% unlock, meter placement),
a `design/gdd/` doc for the mechanic, and mobile sprint in the lobby (the
touch button lives in the SurvivalHud, which only shows in threat phases).

## Current task

Chamber v1 shipped (2026-08-18): the game pivoted to lobby → procedural
chamber. After ready-up, the server generates a fresh RE2-style maze chamber
(BSP rooms + corridors + loops, ~10–16 rooms, 240×240 studs), teleports
players to its entrance; players open doors via ProximityPrompt, press 5
relay buttons scattered across distinct rooms, the exit door unlocks, and
walking through it returns everyone to the lobby. Every run is a different
layout (seeded, deterministic). See `design/gdd/procedural-chamber.md` and
`docs/architecture/adr-003-procedural-chamber.md`.

## Progress checklist

- [x] GDD `design/gdd/procedural-chamber.md` + ADR-003 written
- [x] ChamberPlanner (pure, seeded BSP planner) — TDD, 9 new tests, 31/31 PASS
- [x] ChamberBuilder (greybox world: merged walls, ceilings, halls with
      clerestory, sliding doors, relays, exit + alcove trigger, lamps)
- [x] ChamberServer (door prompts, one-time relay presses, exit unlock,
      cleared beat) — state rides the snapshot, no new remotes
- [x] GameLoopServer Chamber phase behind `GameConfig.Run.UseChamberPrototype`
      (true; set false to restore the arena vote/survive loop)
- [x] CharacterSpawner chamber spawns; client banners (FIND RELAYS,
      RELAYS n/5, EXIT UNLOCKED, CHAMBER CLEARED) via UIAnnouncement
- [x] selene clean (6 pre-existing warnings); rojo build OK
- [x] LIVE PLAYTEST PASSED: ready-up → chamber → doors → 5/5 relays →
      exit unlocked → walked out → chamber destroyed → back in lobby
- [x] Way-finding highlights (through-wall, screenshot-verified): unpressed
      relays glow red (whole unit Model, glow removed on press); on unlock
      the exit assembly (door+frame+light Model) glows green. NOTE: Roblox
      Highlight never renders on fully transparent parts — adorn real
      geometry.
- [x] Chamber chain 1→2→3 (GameConfig.Chamber.ChamberCount = 3, same config,
      fresh seed per chamber; banners CHAMBER n/3 / CLEARED / ALL CHAMBERS
      CLEARED). Verified end-to-end via automated client walkthrough in play
      mode (prompt InputHoldBegin/End + character PivotTo from the Client
      datamodel — works on real Instances despite the MCP module-cache split).
- [x] FULL GAME WIRED (design/gdd/monster-in-chamber.md, ADR-004):
      per chamber: dormant monster in exit room → in-chamber mutation vote
      (c1 Laser/Rocket, c2 Bomb/loser, c3 auto-attach) → assembly reveal →
      "THE MONSTER WAKES IN 5" → hunt. ChamberNav (pure BFS path + Bresenham
      LOS, 9 tests, suite 40/40) drives the anchored MonsterRig; doors
      auto-open near it; contact hits via PlayerStateServer
      (HitCause.Monster); chamber-native laser/dash/bomb attacks reuse
      MutationTelegraph visuals. Win → "YOU SURVIVED YOUR IDEA"; all
      captured → "THE MONSTER YOU BUILT WON"; result frames the monster,
      players return to lobby, full reset.
- [x] Live fail-path verified (user playtest): vote → wake → hunt → hits
      (3→1→captured) → fail Result → BACK TO LOBBY → clean reset (integrity
      3, mutations cleared, Waiting).
- [x] Monster speed + smoothness pass: WalkSpeed 11→13 (Rocket ×1.2, total
      15.6 < player 16); ChamberNav.smoothPath (string-pulling) + supercover
      LOS (4 new tests, suite 44/44); movement moved to a per-frame
      Heartbeat glide with heading lerp (TurnSpeedDegreesPerSecond=540).
      Measured live: 13.1 studs/s avg, straight segments (was ~6.7
      effective on the staircase). Fail Result screen verified visually.
- [ ] Win-path live playthrough (clear all 3 chambers with the monster) —
      chain itself was verified pre-monster; needs one full winning run
- [ ] Tuning pass: monster cooldowns/pressure after playtests; corridor length
- [x] Committed: 14b3e2a (prototype + lobby + chamber v1), f4377c7 (chain +
      monster + smoothing + horror lighting)

## Key decisions

- ADR-001: server-authoritative snapshots, procedural greybox world.
- ADR-002: procedural lobby; readyCount >= max(1, min(MinPlayers, players)).
- ADR-003: BSP planner/builder split; pure seeded `ChamberPlanner.generate`
  (unit-tested: determinism, flood-fill connectivity, relay spread, exit
  farthest-room rule); chamber progress rides the snapshot (no new remotes);
  arena loop kept behind `UseChamberPrototype = false`.

## How to play

`rojo serve` → connect in Studio → Play. Lobby console (READY UP) → 3s
countdown → teleport into a freshly generated chamber. Open doors with E,
press all 5 red relay buttons (they turn green, "RELAYS n/5" banners),
exit door light turns green and slides open — walk through to return to
the lobby. Every run generates a new maze.

## Gotchas / notes

- MCP `execute_luau` in play mode has its OWN module cache — module state
  reads (`GameLoopServer.getPhase()` etc.) are from fresh copies and
  meaningless. Verify via real Instances in Workspace instead.
- Tuning knobs in `GameConfig.Chamber` (footprint, leaf sizes, loops,
  relay count...). Corridors currently shortish — raise LeafMin/lower
  ExtraLoopConnections for longer-corridor dread if wanted.
- Audio pass 1 done: 9 free Pro Sound Effects assets registered in
  `SharedConstants/Sounds.luau`, keyed by the new `SharedConstants/SoundName.luau`.
  Wired into ChamberBuilder (door/relay), ChamberMonsterServer (chase/growl
  stingers + breath loop), PlayerStateServer (hit/capture), FlashlightClient
  (click), GameLoopServer (ambience bed). Still missing: relays-complete
  chime and exhausted-breathing — no good free asset found yet.
- Audio bug found + fixed: `SoundManager.playOneShot` destroyed the clone on
  the SERVER's `Sound.Ended`. Clients start playing ~0.5s later (asset fetch +
  replication), so short server one-shots were deleted before they could be
  heard. Server-side destroys now wait `SERVER_ONE_SHOT_GRACE_SECONDS` (2s).
- `SoundManager:PreloadAllAsync()` runs from the client entry point and KEEPS
  its `workspace.Sounds.Preloaded` folder — destroying it lets the engine
  evict the audio, which made the preload a no-op (measured: 0.45s cold vs
  0.000s warm).
- Mix: SFXGroup 0.2 -> 0.45, ChamberAmbience entry 0.8 -> 0.35.
- Lobby lighting pass still deferred.

## 2026-08-18 — Mutation pool expansion (batch 1 of 3)

Six new mutations designed (`design/gdd/monster-mutations.md`), delivered in
three batches with a checkpoint each. Decisions taken up front: ballots are
3 random uninstalled options with a guaranteed Attack+Passive mix; Relay Hunger
will be capped (1 at a time, max 2/chamber, never after all relays are pressed);
Third Eye will be a grid-pathing, indestructible floater.

**Batch 1 DONE — Overclocked Legs + Static Hide.**

Groundwork that all six needed:
- `MutationKind.luau` (Attack/Passive) + `kind` on every `MutationInfo` entry.
- `MutationRules.luau` — `getAttackIds`/`getPassiveIds`; every attack scheduler
  now filters installed mutations through it (passives must never be scheduled).
- `pickVoteOptions.luau` — pure ballot builder, kind-balanced, seeded by the
  run's RNG. `GameLoopServer.CHAMBER_MUTATION_POOL` (5 entries) replaces the
  hardcoded chamber-1 pair and `getUninstalledMutations`.
- `UIMutationVote` lays out N cards (was two hardcoded at 0.46 width).
- `runSurvivalAsync` takes `newestAttackId: MutationId?` and rides the timer out
  when nothing installed can attack.

Overclocked Legs (Passive, ★3): chase at 25 studs (above the 20 sprint), heat
budget of 8s, then a 3s standing vent — no movement, no turning, no attacks,
steam + dark piston glow + growl. Prowling regains 2s of budget per second.
Speed sources take `max`, never a product, so Rocket Legs does not compound.
Cycle in `OverclockRules.luau`, driven from the `ChamberMonsterServer` think
loop (step 2b); `MonsterRig.setVenting`.

Static Hide (Passive, ★2): client-only. Inside 25 studs every flashlight loses
range/brightness with proximity and flickers (9Hz), strobing at 18Hz with
blackout blips for whoever is being chased (`Attribute.MonsterAlert`). Curve in
`StaticHideRules.luau`, applied per rig in `FlashlightClient.updateRig`;
`MonsterGameClient` toggles it from `snapshot.installedMutations`. No remotes.

Verified: `selene src/` 0 errors (6 pre-existing template warnings),
`rojo build` OK, `./tools/run-unit-tests.sh` PASS — 106 tests, 0 failures
(24 new across `MutationRules`/`PickVoteOptions`/`OverclockRules`/
`StaticHideRules` logic tests). Studio playtest of feel NOT yet done.

Next: Studio verify batch 1 (vent readability, strobe look), then batch 2
(Tar Glands + Iron Lung — hazard volumes + a sprint-lock remote, since stamina
is client-simulated).

**Batch 2 DONE — Tar Glands + Iron Lung.** (2026-08-18)

Tar Glands (Attack, ★2): fires from the chase (`Monster.TarIntervalSeconds` 7s,
needs LOS within `TarRangeStuds` 40). Sacs swell 0.5s, then 1–2 patches land
where players are standing (never following them, Bomb-Belly-style placement,
`PatchMinSeparationStuds` apart). Zero Integrity damage — a patch refuses sprint
while you are in it and for 2s after. Patches are server-owned Parts in the
`ArenaObjectName.TarPatchFolder` Workspace folder (`TarPatchServer`), and each
client tests its own character against that folder (`TarRules` +
`StaminaClient`) — no remote. HUD bar goes tar-grey while locked (a full bar
that still refuses needed an explanation).

Iron Lung (Attack, ★2): fires on the Patrol/Investigate → Chase transition on a
12s cooldown (`Monster.ScreamCooldownSeconds`), so chase yo-yo cannot spam it.
Two halves: breath — `RemoteEvents.MonsterScream` (new) carries origin/radius/
drain, each client halves its own remaining bar and holds regen off
(`IronLungRules` + `StaminaClient.applyScreamDrain`) + a banner; exits — every
open door within 45 studs slams in 0.35s via the new
`ChamberBuilder.slamDoor`, EXCEPT any door with a player within 6 studs.

Two structural changes worth remembering:
- `ChamberBuilder.openDoor` now DISABLES its prompt instead of destroying it.
  Destroying it meant a slammed door could never be reopened (and killed
  ChamberServer's Triggered connection). `slideDoorTo` gained an optional
  duration override and abs() on the remaining travel so it can run in reverse.
- `GameLoopServer.getRunnableAttackIds()` filters the dormant arena rotation to
  attacks that actually have a runner in `Attacks/`. Tar Glands and Iron Lung
  are chamber-only (implemented in ChamberMonsterServer), so flipping
  `UseChamberPrototype = false` can no longer crash on a nil runner.

Audio TODO: no dedicated scream or vent-hiss asset; both reuse existing stingers
(chase / growl). Swap when free assets are sourced.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 133 tests, 0 failures (15 new: `TarRules`, `IronLungRules`). NOTE: one
earlier run reported 2 failures in `ChamberPlanner_generation_test`
(`RoomPaddingCells` nil) — that was a race with a concurrent GameConfig save
from the chamber-tuning work in flight, not a real break; the re-run is green.
Studio playtest of feel for batches 1–2 still NOT done.

Next: batch 3 (Relay Hunger + Third Eye) — the un-press guardrails (1 at a
time, max 2/chamber, never after all relays are pressed) and a second
grid-pathing rig.

**Batch 3 DONE — Relay Hunger + Third Eye.** (2026-08-18) Pool is now 9.

Relay Hunger (Passive, ★3): only while prowling, standing within 10 studs of a
PRESSED relay for 8s unwatched flips it back to red. Any player with grid LOS to
the monster interrupts and resets the hold to FULL (no partial credit); switching
relays banks nothing. Relay light goes amber while it works = "still savable".
Guardrails: max 2 drains/chamber (reset per chamber), never once all relays are
pressed (exit open = locked in), drained relays are re-pressable. Ownership
split: brain fires `ChamberMonsterServer.relayDrained` (Signal), ChamberServer
does the un-press + tally + snapshot, client announces on a relaysPressed
DECREASE (no new remote).

Third Eye (Passive, ★3): new `ThirdEyeRig` — a floating eye that detaches from
the body at wake, patrols the farthest room the body isn't heading for, and
reports: anything it senses makes the BODY chase (its own eyes win when it has
someone). Grid-pathed on the same walkable grid + same grid LOS, so walls/closed
doors hide you from it identically. Wider cone (150°) but shorter range (40 vs
55) and slow (8 studs/s, below the 10 walk) so it can be flanked-proof yet
out-ranged and out-walked. Indestructible. Iris amber → red on sight. Moves on
its own Heartbeat pass so it keeps watching while the body attacks or vents.

Reusable bit: `MonsterSenses.canSense` now takes an optional
`SenseConfigType` (5th param, defaults to GameConfig.Monster) — that's how the
eye reuses the tested cone/range/LOS geometry with its own numbers.

Two more one-way→reversible fixes (same class as batch 2's door prompt):
`markRelayPressed` disables its prompt + highlight instead of destroying them.
Noted in procedural-chamber.md's dependencies: "pressed" and "open" are no
longer one-way states.

Bug I made and fixed mid-build: `local _, pos = if cond then f() else nil, nil`
parses as `(if…) , nil` so the second return was always dropped — silently. Now
a plain if statement. Worth remembering: never use an if-expression to capture a
multi-return.

Verified: `selene src/` 0 errors, `rojo build` OK, `./tools/run-unit-tests.sh`
PASS — 147 tests, 0 failures (14 new: `RelayHungerRules` + 3 Third-Eye sense
cases appended to `MonsterSenses_logic_test`). Two of my new tests failed first
on wrong assumptions (a re-targeting tick resets the hold rather than counting
down) — the rules were right, the assertions were fixed.

STILL NOT DONE: Studio playtest of feel for all three batches. Highest-value
checks: does the 3s vent read as an opportunity; is the 18Hz strobe dread or
annoyance; does losing a relay feel unfair (the amber warning is the mitigation);
can players tell the Third Eye is what spotted them.
---

## Session End: 20260818_235449
### Commits
9136447 Make doors a slow, jam-prone commitment
d882040 Give the monster patrol, sight, and an eye tell
47d8d82 Dim the chamber to lamp pools and give every player a flashlight
18df7af Add sprint with a stamina cost
75d80eb Fling the player away from every monster hit
### Uncommitted Changes
design/gdd/monster-in-chamber.md
design/gdd/procedural-chamber.md
production/session-logs/session-log.md
src/ReplicatedFirst/Source/start.server.luau
src/ReplicatedStorage/Source/MonsterGame/ArenaObjectName.luau
src/ReplicatedStorage/Source/MonsterGame/ChamberPlanner.luau
src/ReplicatedStorage/Source/MonsterGame/Client/FlashlightClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/MonsterGameClient.luau
src/ReplicatedStorage/Source/MonsterGame/Client/StaminaClient.luau
src/ReplicatedStorage/Source/MonsterGame/GameConfig.luau
src/ReplicatedStorage/Source/MonsterGame/GameString.luau
src/ReplicatedStorage/Source/MonsterGame/GameTypes.luau
src/ReplicatedStorage/Source/MonsterGame/MonsterSenses.luau
src/ReplicatedStorage/Source/MonsterGame/MutationId.luau
src/ReplicatedStorage/Source/MonsterGame/MutationInfo.luau
src/ReplicatedStorage/Source/Network/RemoteName/RemoteEventName.luau
src/ReplicatedStorage/Source/SharedConstants/Sounds.luau
src/ReplicatedStorage/Source/SoundManager.luau
src/ReplicatedStorage/Source/UI/UILayers/UIMutationVote.luau
src/ReplicatedStorage/Source/UI/UILayers/UISurvivalHud.luau
src/ServerStorage/Source/MonsterGame/ChamberBuilder.luau
src/ServerStorage/Source/MonsterGame/ChamberMonsterServer.luau
src/ServerStorage/Source/MonsterGame/ChamberServer.luau
src/ServerStorage/Source/MonsterGame/GameLoopServer.luau
src/ServerStorage/Source/MonsterGame/MonsterRig.luau
src/ServerStorage/Source/MonsterGame/PlayerStateServer.luau
tests/unit/monstergame/ChamberPlanner_generation_test.luau
tests/unit/monstergame/MonsterSenses_logic_test.luau
---

