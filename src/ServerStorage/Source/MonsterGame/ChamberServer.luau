--!strict

--[[
	Runtime rules for one procedural chamber run (ADR-003):
	  - generates the plan and builds the world (prepareAsync)
	  - opens interior doors on ProximityPrompt
	  - puts players into hiding lockers on ProximityPrompt (the hide's fate is
	    decided at that instant — design/gdd/chamber-lockers.md)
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
local Signal = require(ReplicatedStorage.Source.Signal)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local ChamberLockerServer = require(ServerStorage.Source.MonsterGame.ChamberLockerServer)
local ChamberMonsterServer = require(ServerStorage.Source.MonsterGame.ChamberMonsterServer)

local CLEARED_BEAT_SECONDS = 3 -- hold the "CHAMBER CLEARED" moment before returning to the lobby
local POLL_SECONDS = 0.25

local ChamberServer = {}
ChamberServer.stateChanged = Signal.new() :: Signal.ClassType
ChamberServer._state = nil :: GameTypes.ChamberStateType?
ChamberServer._plan = nil :: ChamberPlanner.ChamberPlan?
ChamberServer._handles = nil :: ChamberBuilder.ChamberHandles?
ChamberServer._connections = {} :: { RBXScriptConnection }
-- Relay Hunger's drain signal is a Signal, not an RBXScriptConnection, so it is
-- held (and disconnected) separately from the instance connections above.
ChamberServer._relayDrainedConnection = nil :: any

local function fireStateChanged()
	ChamberServer.stateChanged:Fire()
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
		-- The hold IS the cost. Starting it lights the relay up and calls the
		-- monster to this exact spot; the 3.5 seconds are the consequence, not
		-- a delay before one. Letting go loses every bit of progress and does
		-- not call the monster back off.
		table.insert(
			ChamberServer._connections,
			relay.prompt.PromptButtonHoldBegan:Connect(function(player: Player)
				local state = ChamberServer._state
				if not state or relay.isPressed or state.cleared then
					return
				end
				ChamberBuilder.beginRelayCall(relay, player)

				-- One call per relay, so a hold abandoned at 90% cannot be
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
		table.insert(
			ChamberServer._connections,
			relay.prompt.PromptButtonHoldEnded:Connect(function(player: Player)
				ChamberBuilder.endRelayCall(relay, player)
			end)
		)
		table.insert(
			ChamberServer._connections,
			relay.prompt.Triggered:Connect(function()
				local state = ChamberServer._state
				if not state or relay.isPressed or state.cleared then
					return
				end
				ChamberBuilder.markRelayPressed(relay)
				state.relaysPressed += 1
				if state.relaysPressed >= state.relayTotal and not state.exitUnlocked then
					state.exitUnlocked = true
					ChamberBuilder.openExitDoor()
				end
				fireStateChanged()
			end)
		)
	end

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
	-- Before the world goes: an occupant is anchored inside a locker, and
	-- destroying the folder around them would strand the character.
	ChamberLockerServer.evictAll()
	ChamberServer._plan = nil
	ChamberServer._handles = nil
	ChamberServer._state = nil
	ChamberBuilder.destroy()
end

return ChamberServer
