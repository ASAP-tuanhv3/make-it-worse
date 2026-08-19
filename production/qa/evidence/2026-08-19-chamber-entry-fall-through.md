# Manual Verification — Chamber Entry Fall-Through (2+ players)

**Bug:** with 2 or more players, entering a chamber from the lobby sometimes drops a player underground.
**Fix:** `src/ServerStorage/Source/MonsterGame/SpawnTeleport.luau` (+ `CharacterSpawner`, `GameLoopServer`, `PlayerStateServer`)
**Date tested:** (fill in)
**Tester:** (fill in)
**Gate level:** BLOCKING (Integration — multi-system; per `.claude/docs/coding-standards.md` an integration test OR a documented playtest is required)

## Why this cannot be automated

The root cause is a network replication race: the chamber is built and the
characters are pivoted into it in the same server frame, so with
`StreamingEnabled` a client can arrive before the `ChamberFloor` slab has
replicated to it, simulate a fall through the void, and — being the network
owner of its own character — have the server accept the fallen position.

Neither available harness can reproduce that:

- **Studio Play Solo** replicates locally with zero latency. A probe that built
  601 parts and pivoted the player into them in the same frame landed cleanly
  on the first frame (`kids=601` immediately). Inconclusive, not a pass.
- **`run-in-roblox`** (the headless unit gate) has no connected clients at all.

`tests/unit/monstergame/SpawnTeleport_contract_test.luau` therefore covers only
the wiring around the fix (entry points resolve, tuning knobs stay in range, an
empty server does not burn spawn pads). Proving the fix needs two real clients.

## Setup

1. `rojo serve`, connect from Studio.
2. **Test > Clients and Servers: 2 players**, then **Start**. Two clients over a
   real (loopback) connection is the minimum; a published-place test with two
   machines is stronger, since real latency is what widens the window.
3. In the lobby, both players press the START console prompt to ready up.

## Checks

### 1. Chamber entry — the reported bug

Repeat the full run **at least 5 times** (each run chains 3 chambers, so this is
~15 entries). The bug was intermittent, so a single clean entry proves nothing.

- [ ] On every chamber entry, both players land on a green `ChamberSpawnPad`
- [ ] Neither player ever passes below the chamber floor
- [ ] Neither player takes a fall hit on entry (Integrity stays at 3 — the fall
      penalty is what made this bug punishing, so any Integrity loss on entry
      is a failure)
- [ ] Entry does not feel delayed. The stream wait is bounded by
      `GameConfig.Player.SpawnStreamTimeoutSeconds` (3s) but should normally
      resolve in well under a second

Watch the Server output for `[SpawnTeleport]`-adjacent errors; there should be
none. `RequestStreamAroundAsync` failures are swallowed by design (a bad
connection must not stall the run), so also confirm nobody is left behind.

### 2. Chamber-to-chamber transitions

Same 3-chamber run, entries 2 and 3 (these tear down the previous chamber first,
which is the harsher case — the client can lose the old floor before it has the
new one).

- [ ] Both players land on pads on chambers 2 and 3
- [ ] No fall-through during the teardown/rebuild moment

### 3. Respawn during a chamber

Kill one player (let the monster capture them, or run
`game.Players.<Name>.Character.Humanoid.Health = 0` on the server).

- [ ] The respawned character appears **at a chamber pad**, not at the default
      Baseplate spawn — it must not be visible standing at origin first
      (the stream request is issued before `LoadCharacter`, so there should be
      no intermediate position at all)
- [ ] The respawned player does not fall through

### 4. Fall recovery lands in the chamber, not the arena

This is the secondary fix. Force a fall while a chamber is live — on the server:

```lua
local p = game.Players:GetPlayers()[1]
p.Character.HumanoidRootPart.CFrame = CFrame.new(0, -60, -320)
```

- [ ] The player is returned to a **chamber** spawn pad (previously they were
      dumped at an arena spawn and stranded there for the rest of the chamber,
      out of reach of the relays and the exit)
- [ ] They lose exactly 1 Integrity (the designed fall penalty, unchanged)

### 5. No regression in the other transitions

- [ ] Lobby entry at the start of a run puts both players on lobby pads
- [ ] Returning to the lobby after a run (win or loss) puts both on lobby pads
- [ ] A locker occupant is not disturbed: hide in a locker, and confirm the
      character stays anchored inside it and is not yanked or dropped
      (`SpawnTeleport.place` skips grounded/anchored assemblies for exactly this)
- [ ] A captured player in a Lab Jar stays in the jar

## Result

- [ ] PASS — all checks above, over at least 5 full runs
- Runs completed: (fill in)
- Fall-throughs observed: (fill in — must be 0)
- Notes: (fill in)

## If it still reproduces

Raise `GameConfig.Player.SpawnServerOwnershipSeconds` (safe 0.5–3) first — that
is the backstop that keeps the server simulating the character while the client
catches up. If a fall still happens with ownership held for 3s, the cause is not
the streaming race and this diagnosis needs reopening.
