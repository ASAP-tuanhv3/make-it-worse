--!strict

--[[
	Runtime rules for one procedural chamber run (ADR-003):
	  - generates the plan and builds the world (prepareAsync)
	  - opens interior doors on ProximityPrompt
	  - puts players into hiding lockers on ProximityPrompt (the hide's fate is
	    decided at that instant — design/gdd/chamber-lockers.md)
	  - owns relay stabilise sessions: the prompt grabs a relay and calls the
	    monster, the client plays the minigame, and this module re-checks the
	    claim before anything turns green
	  - counts one-time relay presses; the exit unlocks on the last one
	  - completes when a player's character touches the exit trigger while
	    the exit is unlocked
	  - fires stateChanged on every meaningful change so GameLoopServer can
	    rebroadcast the snapshot (relay count / exit / cleared announcements
	    ride the snapshot — no new remotes)

	GameLoopServer drives the lifecycle: prepare -> teleport -> playAsync ->
	cleanup.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ChamberPlanner = require(ReplicatedStorage.Source.MonsterGame.ChamberPlanner)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local Network = require(ReplicatedStorage.Source.Network)
local Signal = require(ReplicatedStorage.Source.Signal)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local ChamberLockerServer = require(ServerStorage.Source.MonsterGame.ChamberLockerServer)
local ChamberMonsterServer = require(ServerStorage.Source.MonsterGame.ChamberMonsterServer)

local CLEARED_BEAT_SECONDS = 3 -- hold the "CHAMBER CLEARED" moment before returning to the lobby
local POLL_SECONDS = 0.25

-- The client simulates the needle, so the server cannot check HOW you played —
-- only that you were there long enough and are still there. The floor is a
-- flawless run of the minigame, scaled down a hair so ordinary frame-time jitter
-- never rejects an honest claim. A cheat is therefore worth exactly as much as
-- perfect play, and no more.
local COMPLETION_TIME_TOLERANCE = 0.95
-- Slack on the prompt's own activation range, so finishing while the character
-- is settling on a step is not read as finishing from across the room.
local COMPLETION_RANGE_SLACK_STUDS = 6

type StabiliseSession = {
	relay: ChamberBuilder.RelayHandle,
	startClock: number,
}

local ChamberServer = {}
ChamberServer.stateChanged = Signal.new() :: Signal.ClassType
ChamberServer._state = nil :: GameTypes.ChamberStateType?
ChamberServer._plan = nil :: ChamberPlanner.ChamberPlan?
ChamberServer._handles = nil :: ChamberBuilder.ChamberHandles?
ChamberServer._connections = {} :: { RBXScriptConnection }
-- Relay Hunger's drain signal is a Signal, not an RBXScriptConnection, so it is
-- held (and disconnected) separately from the instance connections above.
ChamberServer._relayDrainedConnection = nil :: any
--- Live stabilise sessions, one per player: who grabbed which relay, and when.
--- A player can only ever be working one relay, so a new grab replaces the old.
ChamberServer._sessions = {} :: { [Player]: StabiliseSession }

local function fireStateChanged()
	ChamberServer.stateChanged:Fire()
end

--[[
	Ends a player's stabilise session and drops the broadcast if nobody else is
	still working that relay. Idempotent, so every path that can end one
	(finished, cancelled, drained, died, chamber torn down) may call it.
--]]
function ChamberServer._endSession(player: Player)
	local session = ChamberServer._sessions[player]
	if not session then
		return
	end
	ChamberServer._sessions[player] = nil
	ChamberBuilder.endRelayCall(session.relay, player)
end

--[[
	Starts a stabilise session, replacing whatever the player was working on.
	Grabbing a second relay abandons the first, which is the intended cost of
	changing your mind halfway.

	Re-grabbing the relay you are ALREADY on does nothing at all. The prompt
	stays enabled during a session (two players may work one relay), so a player
	can retrigger it under their own feet; restarting here would race the cancel
	their client sends for the old session and leave the server holding nothing
	while the client is still playing.
--]]
function ChamberServer._beginSession(player: Player, relay: ChamberBuilder.RelayHandle)
	local existing = ChamberServer._sessions[player]
	if existing and existing.relay == relay then
		return
	end
	ChamberServer._endSession(player)
	ChamberServer._sessions[player] = { relay = relay, startClock = os.clock() }
	ChamberBuilder.beginRelayCall(relay, player)
end

--- Drops every live session on one relay. Used when the relay stops being
--- something you can be working on at all (pressed, drained, chamber gone).
local function endSessionsOnRelay(relay: ChamberBuilder.RelayHandle)
	for player, session in ChamberServer._sessions do
		if session.relay == relay then
			ChamberServer._endSession(player)
		end
	end
end

--- How far the player's character is from a relay button, or nil if they have
--- no character to measure from.
local function distanceToRelay(player: Player, relay: ChamberBuilder.RelayHandle): number?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	return (root.Position - relay.button.Position).Magnitude
end

--[[
	Ends any session whose owner is no longer actually working the relay: they
	died, were captured out of their character, or walked off.

	The client pins itself in place for the duration, but the server cannot rely
	on a client to hold its own feet still, and it must not leave a relay
	shouting for somebody who is gone. Cheap enough to run on the chamber poll.
--]]
function ChamberServer._sweepSessions()
	for player, session in ChamberServer._sessions do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local distance = distanceToRelay(player, session.relay)
		local isStillOnIt = humanoid ~= nil
			and humanoid.Health > 0
			and distance ~= nil
			and distance <= session.relay.prompt.MaxActivationDistance + COMPLETION_RANGE_SLACK_STUDS
		if not isStillOnIt then
			ChamberServer._endSession(player)
		end
	end
end

--[[
	A client says its stabilise finished. The needle itself was simulated on the
	client — the server never sees it — so this is where the claim is checked
	against the two things the server does know: you were on this relay long
	enough for even flawless play to have finished, and you are still standing
	at it. Anything else is a cancel.

	@return true if the relay was powered
--]]
function ChamberServer._resolveSession(player: Player, button: Instance?, didComplete: boolean): boolean
	local session = ChamberServer._sessions[player]
	if not session then
		return false
	end
	local relay = session.relay
	local state = ChamberServer._state
	local elapsed = os.clock() - session.startClock
	local distance = distanceToRelay(player, relay)

	local isValid = didComplete
		and button == relay.button
		and state ~= nil
		and not state.cleared
		and not relay.isPressed
		and elapsed >= GameConfig.Relay.HoldSeconds * COMPLETION_TIME_TOLERANCE
		and distance ~= nil
		-- Read off the prompt rather than a copy of its range, so the two can
		-- never drift apart.
		and distance <= relay.prompt.MaxActivationDistance + COMPLETION_RANGE_SLACK_STUDS

	ChamberServer._endSession(player)
	if not isValid or not state then
		return false
	end

	ChamberBuilder.markRelayPressed(relay)
	-- Anyone else still on this relay is working a relay that no longer exists
	-- as a target; drop them so the tell does not outlive the red light.
	endSessionsOnRelay(relay)
	state.relaysPressed += 1
	if state.relaysPressed >= state.relayTotal and not state.exitUnlocked then
		state.exitUnlocked = true
		ChamberBuilder.openExitDoor()
	end
	fireStateChanged()
	return true
end

--- Snapshot-safe copy of the current chamber state (nil outside a chamber run).
function ChamberServer.buildChamberState(): GameTypes.ChamberStateType?
	local state = ChamberServer._state
	if not state then
		return nil
	end
	return {
		chamberIndex = state.chamberIndex,
		chamberTotal = state.chamberTotal,
		relaysPressed = state.relaysPressed,
		relayTotal = state.relayTotal,
		exitUnlocked = state.exitUnlocked,
		cleared = state.cleared,
		wakeAtServerTime = state.wakeAtServerTime,
		monsterAwake = state.monsterAwake,
	}
end

--- The active chamber's plan (for the monster's nav grid).
function ChamberServer.getPlan(): ChamberPlanner.ChamberPlan
	return assert(ChamberServer._plan, "ChamberServer.getPlan() without prepare()")
end

--- The active chamber's built handles (doors, exit, spawn pads).
function ChamberServer.getHandles(): ChamberBuilder.ChamberHandles
	return assert(ChamberServer._handles, "ChamberServer.getHandles() without prepare()")
end

--- Mark the wake countdown target so clients can announce it.
function ChamberServer.setWakeCountdown(wakeAtServerTime: number)
	local state = assert(ChamberServer._state, "ChamberServer.setWakeCountdown() without prepare()")
	state.wakeAtServerTime = wakeAtServerTime
	fireStateChanged()
end

--- Mark the monster as hunting (announced as "RUN.").
function ChamberServer.setMonsterAwake()
	local state = assert(ChamberServer._state, "ChamberServer.setMonsterAwake() without prepare()")
	state.wakeAtServerTime = nil
	state.monsterAwake = true
	fireStateChanged()
end

--- Generate a plan for the seed and build chamber `chamberIndex` of
--- `chamberTotal`. Call before teleporting players in; playAsync() runs the
--- actual round.
function ChamberServer.prepare(seed: number, chamberIndex: number, chamberTotal: number)
	assert(not ChamberServer._state, "ChamberServer.prepare() called while a chamber is active")

	local plan = ChamberPlanner.generate(seed)
	local handles = ChamberBuilder.build(plan)
	ChamberServer._plan = plan
	ChamberServer._handles = handles
	ChamberServer._state = {
		chamberIndex = chamberIndex,
		chamberTotal = chamberTotal,
		relaysPressed = 0,
		relayTotal = #handles.relays,
		exitUnlocked = false,
		cleared = false,
		wakeAtServerTime = nil,
		monsterAwake = false,
	}

	for _, door in handles.doors do
		table.insert(
			ChamberServer._connections,
			door.prompt.Triggered:Connect(function()
				ChamberBuilder.openDoor(door)
			end)
		)
	end

	-- Lockers. Whether a hide works is settled the moment the door shuts,
	-- against what the monster can see and where it is already searching, so
	-- the decision is made here and never revisited on the way in.
	ChamberLockerServer.bind(handles.lockers)
	for index, locker in handles.lockers do
		table.insert(
			ChamberServer._connections,
			locker.prompt.Triggered:Connect(function(player: Player)
				local state = ChamberServer._state
				if not state or state.cleared then
					return
				end
				local alertMode, huntedPosition, isHuntedPositionReached = ChamberMonsterServer.getHuntState()
				ChamberLockerServer.enter(index, player, alertMode, huntedPosition, isHuntedPositionReached)
			end)
		)
	end

	for _, relay in handles.relays do
		-- Grabbing the relay IS the cost. It lights up and calls the monster to
		-- this exact spot on the first frame of the session; the stabilise that
		-- follows is the consequence, not a delay before one. Letting go loses
		-- every bit of progress and does not call the monster back off.
		table.insert(
			ChamberServer._connections,
			relay.prompt.Triggered:Connect(function(player: Player)
				local state = ChamberServer._state
				if not state or relay.isPressed or state.cleared then
					return
				end
				ChamberServer._beginSession(player, relay)

				-- One call per relay, so a session abandoned at 90% cannot be
				-- farmed into an endless alarm. Only a call that actually
				-- landed burns it: if the monster was already chasing someone
				-- it never heard this one, and the relay stays armed.
				if GameConfig.Relay.SummonOncePerRelay and relay.hasSummoned then
					return
				end
				if ChamberMonsterServer.summonTo(relay.button.Position, player) then
					relay.hasSummoned = true
				end
			end)
		)
	end

	-- The client played the minigame; this is where its claim is checked. Wired
	-- per chamber alongside everything else it can touch, so it cannot outlive
	-- the relays it powers.
	table.insert(
		ChamberServer._connections,
		Network.connectEvent(Network.RemoteEvents.RelayStabiliseEnded, function(
			player: Player,
			button: Instance,
			didComplete: boolean
		)
			ChamberServer._resolveSession(player, button, didComplete)
		end, Network.t.tuple(
			Network.t.instanceOf("Player"),
			Network.t.instanceIsA("BasePart"),
			Network.t.boolean
		))
	)

	-- A player who dies, is captured, or leaves mid-stabilise is not powering
	-- anything, and the relay must stop shouting on their behalf.
	table.insert(
		ChamberServer._connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			ChamberServer._endSession(player)
		end)
	)

	-- Relay Hunger: the monster decides when a relay has been drained; the tally
	-- and the un-press live here, so progress can never desync from the lights.
	ChamberServer._relayDrainedConnection = ChamberMonsterServer.relayDrained:Connect(function(relay: any)
		local state = ChamberServer._state
		if not state or state.cleared or state.exitUnlocked then
			return
		end
		if not ChamberBuilder.unpressRelay(relay) then
			return
		end
		-- Anyone mid-stabilise on this relay was working a relay that was green
		-- a moment ago; their session is void. They have to grab it again.
		endSessionsOnRelay(relay)
		-- The relay is red again, so powering it costs another call. Capped by
		-- RelayHunger.MaxDrainsPerChamber, so this cannot loop forever.
		relay.hasSummoned = false
		state.relaysPressed = math.max(0, state.relaysPressed - 1)
		fireStateChanged()
	end)

	table.insert(
		ChamberServer._connections,
		handles.exitTrigger.Touched:Connect(function(hit: BasePart)
			local state = ChamberServer._state
			if not state or not state.exitUnlocked or state.cleared then
				return
			end
			local character = hit.Parent
			if character and Players:GetPlayerFromCharacter(character) then
				state.cleared = true
				fireStateChanged()
			end
		end)
	)
end

--- Runs the chamber round: yields until a player escapes through the exit
--- (true), the server empties, or shouldAbort returns true (both false).
--- Holds a short cleared beat so the "CHAMBER CLEARED" announcement lands
--- before the transition.
function ChamberServer.playAsync(shouldAbort: (() -> boolean)?): boolean
	local state = assert(ChamberServer._state, "ChamberServer.playAsync() without prepare()")

	while not state.cleared and #Players:GetPlayers() > 0 do
		if shouldAbort and shouldAbort() then
			return false
		end
		ChamberServer._sweepSessions()
		task.wait(POLL_SECONDS)
	end

	if state.cleared then
		task.wait(CLEARED_BEAT_SECONDS)
		return true
	end
	return false
end

--- Tear down the chamber world and all runtime state.
function ChamberServer.cleanup()
	for _, connection in ChamberServer._connections do
		connection:Disconnect()
	end
	table.clear(ChamberServer._connections)
	local relayDrainedConnection = ChamberServer._relayDrainedConnection
	if relayDrainedConnection then
		relayDrainedConnection:Disconnect()
		ChamberServer._relayDrainedConnection = nil
	end
	-- The relays are about to stop existing; no session can outlive them.
	table.clear(ChamberServer._sessions)
	-- Before the world goes: an occupant is anchored inside a locker, and
	-- destroying the folder around them would strand the character.
	ChamberLockerServer.evictAll()
	ChamberServer._plan = nil
	ChamberServer._handles = nil
	ChamberServer._state = nil
	ChamberBuilder.destroy()
end

return ChamberServer
