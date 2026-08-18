# ADR-002: Underground Lobby & Ready-Up Start

Date: 2026-08-18
Status: Accepted
Design source: user request (lobby + start button + min-player gate), 2026-08-18 session

## Context

The prototype auto-started a run the moment any character loaded, and players
spawned directly on the arena pads. The game needs a pre-run gathering space
(themed: horror / chemical factory / dark underground) where players opt in to
starting, with a visible ready count (e.g. `READY 1/2`) and a minimum player
gate before everyone is teleported into the Test Lab.

## Decision

### Procedural lobby, same pattern as the arena

`LobbyBuilder` (ServerStorage) constructs the lobby at runtime, exactly like
`ArenaBuilder`, 220 studs south of the arena. Geometry in code keeps the world
version-controlled and present in every `rojo build` output — the headless test
gate and any fresh place file would silently lose Studio-placed geometry. The
room is a fully enclosed shell (floor/walls/ceiling): the ceiling blocks
sunlight so local flickering lamps and vat glow carry the underground mood, and
the sealed floor keeps players above `PlayerStateServer`'s fall-capture
threshold (which runs in every phase, including Waiting).

### Diegetic start button, server-owned ready state

The start control is a `ProximityPrompt` on a console button in the lobby (works
natively on PC/mobile/console), not a UI layer. Pressing toggles ready.
`LobbyServer` (ServerStorage) owns the ready set and drives a `BillboardGui`
above the console — the ready count is world-space text updated by the server,
so no new remotes or client UI were needed.

### Pure start rule with unit tests

`LobbyRules` (ReplicatedStorage, pure functions) decides when the run may
start: `readyCount >= max(1, min(MinPlayers, playersInServer))`. Clamping to
the server population means a full server needs `GameConfig.Lobby.MinPlayers`
(2) while a solo Studio tester can still start alone; the floor of 1 means an
empty server can never auto-start. Covered by TestEZ tests written first
(`tests/unit/monstergame/LobbyRules_logic_test.luau`).

### Game loop integration

`GameLoopServer`'s Waiting phase now parks in the lobby:
`Waiting → LobbyServer.waitForStartAsync() → teleport all characters to arena
pads → run → Result → (Back To Lobby button) → reset → teleport all back to
lobby → Waiting`. The start countdown (3s, on the billboard) re-validates the
ready rule every second so a leaver cancels it. Everyone present is teleported
when the gate passes, ready or not — nobody is left behind in a party game.
`CharacterSpawner` picks the spawn area by phase via `GameLoopServer.getPhase()`:
Waiting → lobby pads, anything else → arena pads (late joiners land mid-run,
matching previous behavior). The existing `RequestPlayAgain` remote is reused;
its Result-screen button is relabeled "BACK TO THE LOBBY".

## Alternatives considered

- **Studio-MCP-placed geometry**: rejected as the source of truth (lost on
  fresh builds, invisible to the headless gate); the MCP remains the tool for
  visual iteration on top of the coded lobby.
- **On-screen Start UI layer**: rejected — less diegetic, and would need a new
  remote + client layer where a prompt + billboard need neither.
- **Fixed minimum of 4**: rejected — blocks solo/duo playtesting; the
  population-clamped minimum keeps the 1–4 player range playable.

## Consequences

- The first run no longer starts automatically; a solo tester must press the
  console button once.
- Global `Lighting` is untouched; the lobby's darkness comes from its ceiling.
  A future lighting pass (fog, ClockTime) must re-check arena telegraph
  readability.
- Lobby tuning lives in `GameConfig.Lobby`; lobby strings in `GameString`.
