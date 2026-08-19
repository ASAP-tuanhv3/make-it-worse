--!strict

--[[
	The run state machine for BUILD A MONSTER... THEN RUN!

	  Waiting -> Intro -> Vote 1 -> Assembly 1 -> Survival 1 (30s)
	          -> Debrief -> Vote 2 -> Assembly 2 -> Survival 2 (45s)
	          -> Result -> (Play Again) -> full reset -> Intro ...

	The server owns all state and broadcasts a full snapshot to every client on
	each change (plus a periodic keep-alive rebroadcast that also covers late
	joiners). Attack pacing rules enforced here:
	  - the newest mutation attacks first (getNextAttackId)
	  - never the same attack twice in a row with two installed
	  - one primary attack telegraphing/executing at a time (attacks run
	    sequentially and yield to completion)
	  - a recovery gap between urgent attacks
	  - a fair attack never starts if the round would end mid-attack
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Network = require(ReplicatedStorage.Source.Network)
local Signal = require(ReplicatedStorage.Source.Signal)
local SoundManager = require(ReplicatedStorage.Source.SoundManager)
local SoundName = require(ReplicatedStorage.Source.SharedConstants.SoundName)
local GamePhase = require(ReplicatedStorage.Source.MonsterGame.GamePhase)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local MutationRules = require(ReplicatedStorage.Source.MonsterGame.MutationRules)
local pickVoteOptions = require(ReplicatedStorage.Source.MonsterGame.pickVoteOptions)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local getNextAttackId = require(ReplicatedStorage.Source.MonsterGame.getNextAttackId)
local ArenaBuilder = require(ServerStorage.Source.MonsterGame.ArenaBuilder)
local ChamberBuilder = require(ServerStorage.Source.MonsterGame.ChamberBuilder)
local ChamberLockerServer = require(ServerStorage.Source.MonsterGame.ChamberLockerServer)
local ChamberMonsterServer = require(ServerStorage.Source.MonsterGame.ChamberMonsterServer)
local ChamberServer = require(ServerStorage.Source.MonsterGame.ChamberServer)
local FlashlightServer = require(ServerStorage.Source.MonsterGame.FlashlightServer)
local HorrorLighting = require(ServerStorage.Source.MonsterGame.HorrorLighting)
local LobbyBuilder = require(ServerStorage.Source.MonsterGame.LobbyBuilder)
local LobbyServer = require(ServerStorage.Source.MonsterGame.LobbyServer)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)
local VoteServer = require(ServerStorage.Source.MonsterGame.VoteServer)
local LaserEyeAttack = require(ServerStorage.Source.MonsterGame.Attacks.LaserEyeAttack)
local RocketLegsAttack = require(ServerStorage.Source.MonsterGame.Attacks.RocketLegsAttack)
local BombBellyAttack = require(ServerStorage.Source.MonsterGame.Attacks.BombBellyAttack)

-- Conservative full-cycle duration per attack, used to avoid starting an
-- attack the round timer would cut off mid-telegraph (unfair to players)
-- Everything a chamber run may offer, in no particular order: each ballot is
-- drawn from here (pickVoteOptions), so a run installs CHAMBER_VOTE_OPTION_COUNT
-- of these at most and no two runs build the same monster.
local CHAMBER_MUTATION_POOL: { MutationId.EnumType } = {
	MutationId.LaserEye,
	MutationId.RocketLegs,
	MutationId.BombBelly,
	MutationId.TarGlands,
	MutationId.IronLung,
	MutationId.OverclockedLegs,
	MutationId.StaticHide,
	MutationId.RelayHunger,
	MutationId.ThirdEye,
}
local CHAMBER_VOTE_OPTION_COUNT = 3

local ATTACK_SECONDS_ESTIMATE: { [MutationId.EnumType]: number } = {
	[MutationId.LaserEye] = 6.0, -- includes an optional perch hop
	[MutationId.RocketLegs] = 4.8,
	[MutationId.BombBelly] = 2.8,
}

local SNAPSHOT_REBROADCAST_SECONDS = 2
local PERCH_HOP_SECONDS = 1.1
local PERCH_HOP_CHANCE = 0.7

type AttackRunner = { runAsync: (isFirstExposure: boolean) -> () }

local attackRunnerById: { [MutationId.EnumType]: AttackRunner } = {
	[MutationId.LaserEye] = LaserEyeAttack,
	[MutationId.RocketLegs] = RocketLegsAttack,
	[MutationId.BombBelly] = BombBellyAttack,
}

local rng = Random.new()

local GameLoopServer = {}
GameLoopServer._playAgainRequested = Signal.new() :: Signal.ClassType
GameLoopServer._phase = GamePhase.Waiting :: GamePhase.EnumType
GameLoopServer._phaseEndsAtServerTime = 0
GameLoopServer._roundIndex = 0
GameLoopServer._installedMutations = {} :: { GameTypes.InstalledMutationType }
GameLoopServer._winningMutationId = nil :: MutationId.EnumType?
GameLoopServer._winnerContributorNames = nil :: { string }?
GameLoopServer._runCleared = nil :: boolean?
GameLoopServer._lastSurvivorName = nil :: string?
GameLoopServer._runDurationSeconds = nil :: number?
GameLoopServer._runStartClock = 0

local function buildSnapshot(): GameTypes.GameSnapshotType
	local totalDangerStars: number? = nil
	if GameLoopServer._phase == GamePhase.Result then
		totalDangerStars = 0
		for _, installed in GameLoopServer._installedMutations do
			totalDangerStars = (totalDangerStars :: number) + MutationInfo[installed.mutationId].dangerStars
		end
	end

	return {
		phase = GameLoopServer._phase,
		phaseEndsAtServerTime = GameLoopServer._phaseEndsAtServerTime,
		roundIndex = GameLoopServer._roundIndex,
		installedMutations = GameLoopServer._installedMutations,
		playerStates = PlayerStateServer.buildPlayerStates(),
		voteOptions = if GameLoopServer._phase == GamePhase.Vote then VoteServer.buildVoteOptions() else nil,
		winningMutationId = GameLoopServer._winningMutationId,
		winnerContributorNames = GameLoopServer._winnerContributorNames,
		runCleared = GameLoopServer._runCleared,
		lastSurvivorName = GameLoopServer._lastSurvivorName,
		runDurationSeconds = GameLoopServer._runDurationSeconds,
		totalDangerStars = totalDangerStars,
		chamber = if GameLoopServer._phase == GamePhase.Chamber then ChamberServer.buildChamberState() else nil,
	}
end

local function broadcastSnapshot()
	Network.fireAllClients(Network.RemoteEvents.MonsterGameSnapshot, buildSnapshot())
end

local function setPhase(phase: GamePhase.EnumType, durationSeconds: number)
	GameLoopServer._phase = phase
	GameLoopServer._phaseEndsAtServerTime = if durationSeconds > 0
		then Workspace:GetServerTimeNow() + durationSeconds
		else 0
	broadcastSnapshot()
end

local function getInstalledIds(): { MutationId.EnumType }
	local ids: { MutationId.EnumType } = {}
	for _, installed in GameLoopServer._installedMutations do
		table.insert(ids, installed.mutationId)
	end
	return ids
end

-- The arena rotation can only fire mutations that have a runner in Attacks/.
-- Passives never do, and chamber-only attacks (Tar Glands, Iron Lung — they
-- live in ChamberMonsterServer) do not either, so both are filtered out here
-- rather than crashing on a nil runner if this dormant loop is switched back on.
local function getRunnableAttackIds(): { MutationId.EnumType }
	local runnable: { MutationId.EnumType } = {}
	for _, mutationId in MutationRules.getAttackIds(getInstalledIds()) do
		if attackRunnerById[mutationId] ~= nil then
			table.insert(runnable, mutationId)
		end
	end
	return runnable
end

local function anyPlayersPresent(): boolean
	return #Players:GetPlayers() > 0
end

-- Pivots every loaded character to the given area's next spawn pad
local function teleportAllCharacters(getNextSpawnCFrame: () -> CFrame)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			character:PivotTo(getNextSpawnCFrame())
		end
	end
end

local function contributorNamesFromUserIds(userIds: { number }): { string }
	local names: { string } = {}
	for _, userId in userIds do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(names, player.DisplayName)
		end
	end
	return names
end

-- Runs one vote: broadcasts tallies live, locks early for a decisive solo
-- player, resolves ties and empty votes via the lab's rule.
local function runVoteAsync(options: { MutationId.EnumType }): (MutationId.EnumType, { string })
	VoteServer.beginVote(options)
	setPhase(GamePhase.Vote, GameConfig.Run.VoteSeconds)

	local votesChangedConnection = VoteServer.votesChanged:Connect(broadcastSnapshot)

	local voteEndsAt = os.clock() + GameConfig.Run.VoteSeconds
	local soloLockAt: number? = nil
	while os.clock() < voteEndsAt do
		if #Players:GetPlayers() == 1 and VoteServer.hasAnyVote() then
			soloLockAt = soloLockAt or os.clock() + GameConfig.Run.SoloVoteLockSeconds
			if os.clock() >= soloLockAt :: number then
				break
			end
		else
			soloLockAt = nil
		end
		task.wait(0.1)
	end

	votesChangedConnection:Disconnect()

	local result = VoteServer.endVote()
	return result.winnerMutationId, contributorNamesFromUserIds(result.winnerVoterUserIds)
end

-- Attaches the winning part, shows attribution, and plays the harmless preview
local function runAssemblyAsync(mutationId: MutationId.EnumType, contributorNames: { string })
	GameLoopServer._winningMutationId = mutationId
	GameLoopServer._winnerContributorNames = contributorNames

	MonsterRig.attachMutation(mutationId)
	table.insert(GameLoopServer._installedMutations, {
		mutationId = mutationId,
		contributorNames = contributorNames,
	})

	setPhase(GamePhase.Assembly, GameConfig.Run.AssemblySeconds)

	local assemblyEndsAt = os.clock() + GameConfig.Run.AssemblySeconds
	MonsterRig.playPreviewAsync(mutationId)
	local remaining = assemblyEndsAt - os.clock()
	if remaining > 0 then
		task.wait(remaining)
	end

	GameLoopServer._winningMutationId = nil
	GameLoopServer._winnerContributorNames = nil
end

-- Occasionally reposition before a laser sweep so the safe side varies
local function maybeRepositionAsync(attackId: MutationId.EnumType)
	if attackId ~= MutationId.LaserEye then
		return
	end
	if rng:NextNumber() > PERCH_HOP_CHANCE then
		return
	end

	local perchCFrames = ArenaBuilder.getPerchCFrames()
	local currentPosition = MonsterRig.getPosition()
	local candidates: { CFrame } = {}
	for _, perchCFrame in perchCFrames do
		if (perchCFrame.Position - currentPosition).Magnitude > 6 then
			table.insert(candidates, perchCFrame)
		end
	end
	if #candidates > 0 then
		MonsterRig.moveToAsync(candidates[rng:NextInteger(1, #candidates)], PERCH_HOP_SECONDS)
	end
end

-- Runs one survival round. Returns true when the group cleared it.
-- `newestAttackId` is the mutation that just attached when it can actually
-- attack (passives never open a round with a telegraph).
local function runSurvivalAsync(newestAttackId: MutationId.EnumType?, durationSeconds: number): boolean
	GameLoopServer._lastSurvivorName = nil
	setPhase(GamePhase.Survival, durationSeconds)

	local roundEndsAt = os.clock() + durationSeconds
	local runFailed = false
	local allCapturedConnection = PlayerStateServer.allPlayersCaptured:Connect(function()
		runFailed = true
	end)

	local firstExposureDoneById: { [MutationId.EnumType]: boolean } = {}
	local lastAttackId: MutationId.EnumType? = nil

	-- The newest mutation's first telegraph begins within ~4s of the round start
	task.wait(GameConfig.Run.FirstTelegraphDelaySeconds)

	while not runFailed and os.clock() < roundEndsAt and anyPlayersPresent() do
		-- Passives are installed but never scheduled, and some attack mutations
		-- are chamber-only (they have no arena runner in Attacks/), so the
		-- rotation is whatever is both an attack AND runnable here.
		local attackIds = getRunnableAttackIds()
		if #attackIds == 0 then
			-- Nothing installed can fire yet: ride the timer out.
			while os.clock() < roundEndsAt and not runFailed and anyPlayersPresent() do
				task.wait(0.1)
			end
			break
		end

		local attackId = getNextAttackId(attackIds, lastAttackId)
		if lastAttackId == nil and newestAttackId ~= nil then
			attackId = newestAttackId -- newest attack goes first after being attached
		end

		-- Never start an attack the timer would cut off mid-telegraph
		if os.clock() + ATTACK_SECONDS_ESTIMATE[attackId] > roundEndsAt then
			while os.clock() < roundEndsAt and not runFailed and anyPlayersPresent() do
				task.wait(0.1)
			end
			break
		end

		maybeRepositionAsync(attackId)
		local isFirstExposure = not firstExposureDoneById[attackId]
		firstExposureDoneById[attackId] = true
		attackRunnerById[attackId].runAsync(isFirstExposure)
		lastAttackId = attackId

		-- Recovery window between urgent attacks
		local gapEndsAt = os.clock() + GameConfig.Run.AttackGapSeconds
		while os.clock() < gapEndsAt and os.clock() < roundEndsAt and not runFailed do
			task.wait(0.1)
		end
	end

	allCapturedConnection:Disconnect()

	local cleared = not runFailed and PlayerStateServer.getActiveCount() > 0
	if cleared then
		local activePlayers = PlayerStateServer.getActivePlayers()
		if #activePlayers == 1 and PlayerStateServer.getCapturedCount() > 0 then
			GameLoopServer._lastSurvivorName = activePlayers[1].DisplayName
		end
	end
	return cleared
end

local function runDebriefAsync()
	setPhase(GamePhase.Debrief, GameConfig.Run.DebriefSeconds)
	PlayerStateServer.releaseAndRestoreAll()
	task.wait(GameConfig.Run.DebriefSeconds)
end

local function showResult(cleared: boolean)
	GameLoopServer._runCleared = cleared
	GameLoopServer._runDurationSeconds = math.floor(os.clock() - GameLoopServer._runStartClock)

	-- Bring the complete monster home so the result camera frames it
	task.spawn(function()
		MonsterRig.moveToAsync(ArenaBuilder.getContainmentCFrame(), GameConfig.Run.ResultCameraSeconds)
	end)

	setPhase(GamePhase.Result, 0)
end

local function resetForNewRun()
	MonsterRig.reset(ArenaBuilder.getContainmentCFrame())
	PlayerStateServer.releaseAndRestoreAll()
	GameLoopServer._roundIndex = 0
	GameLoopServer._installedMutations = {}
	GameLoopServer._winningMutationId = nil
	GameLoopServer._winnerContributorNames = nil
	GameLoopServer._runCleared = nil
	GameLoopServer._lastSurvivorName = nil
	GameLoopServer._runDurationSeconds = nil
end

-- This chamber's ballot: CHAMBER_VOTE_OPTION_COUNT uninstalled mutations with
-- at least one Attack and one Passive among them (pickVoteOptions). Two or
-- more -> a vote; exactly one left in the pool -> it auto-attaches.
local function buildChamberBallot(): { MutationId.EnumType }
	return pickVoteOptions(CHAMBER_MUTATION_POOL, getInstalledIds(), CHAMBER_VOTE_OPTION_COUNT, rng)
end

-- The full chamber run (ADR-003 + ADR-004): per chamber, the monster waits
-- dormant while the group votes a mutation onto it (the last one
-- auto-attaches), then a wake countdown releases the hunt. Clearing every
-- chamber wins; all players captured fails. Returns false only when the
-- server emptied mid-run (no result should be shown).
local function runChamberArcAsync(): boolean
	GameLoopServer._runStartClock = os.clock()
	local chamberTotal = GameConfig.Chamber.ChamberCount

	local runFailed = false
	local allCapturedConnection = PlayerStateServer.allPlayersCaptured:Connect(function()
		runFailed = true
	end)
	local runCleared = true

	-- One bed for the whole arc: started here rather than per chamber so it
	-- rides across transitions instead of restarting on each one. Every exit
	-- path below stops it.
	SoundManager:PlayMainSound(SoundName.ChamberAmbience)

	for chamberIndex = 1, chamberTotal do
		GameLoopServer._roundIndex = chamberIndex
		ChamberServer.prepare(rng:NextInteger(1, 2 ^ 30), chamberIndex, chamberTotal)
		ChamberMonsterServer.placeDormant(ChamberServer.getPlan(), ChamberServer.getHandles())
		if chamberIndex == 1 then
			setPhase(GamePhase.Chamber, 0)
		else
			broadcastSnapshot() -- same phase; pushes the new chamber's state
		end
		teleportAllCharacters(ChamberBuilder.getNextSpawnCFrame)
		task.wait(GameConfig.Chamber.EntryBeatSeconds)

		-- Vote a new part onto the dormant monster. A fresh ballot is drawn per
		-- chamber; when the pool has run down to one, it auto-attaches.
		local ballot = buildChamberBallot()
		if #ballot >= 2 then
			local winner, contributors = runVoteAsync(ballot)
			runAssemblyAsync(winner, contributors)
		elseif #ballot == 1 then
			runAssemblyAsync(ballot[1], {}) -- "THE LAB MADE IT WORSE"
		end

		-- Wake countdown, then the hunt.
		ChamberServer.setWakeCountdown(Workspace:GetServerTimeNow() + GameConfig.Monster.WakeCountdownSeconds)
		setPhase(GamePhase.Chamber, GameConfig.Monster.WakeCountdownSeconds)
		task.wait(GameConfig.Monster.WakeCountdownSeconds)
		ChamberServer.setMonsterAwake()
		ChamberMonsterServer.release()

		local cleared = ChamberServer.playAsync(function()
			return runFailed
		end)
		ChamberMonsterServer.stop()
		ChamberServer.cleanup()

		if runFailed then
			runCleared = false
			break
		end
		if not cleared or not anyPlayersPresent() then
			allCapturedConnection:Disconnect()
			SoundManager:StopMainSound()
			return false -- server emptied mid-run
		end
		PlayerStateServer.releaseAndRestoreAll()
	end

	allCapturedConnection:Disconnect()
	SoundManager:StopMainSound()
	PlayerStateServer.releaseAndRestoreAll()
	teleportAllCharacters(LobbyBuilder.getNextSpawnCFrame)
	showResult(runCleared)
	return true
end

-- One complete run. Returns false if the server emptied mid-run.
local function runOnceAsync(): boolean
	GameLoopServer._runStartClock = os.clock()

	setPhase(GamePhase.Intro, GameConfig.Run.IntroSeconds)
	task.wait(GameConfig.Run.IntroSeconds)
	if not anyPlayersPresent() then
		return false
	end

	-- Round 1: Laser Eye vs Rocket Legs
	GameLoopServer._roundIndex = 1
	local round1Options: { MutationId.EnumType } = { MutationId.LaserEye, MutationId.RocketLegs }
	local winner1, contributors1 = runVoteAsync(round1Options)
	runAssemblyAsync(winner1, contributors1)
	local cleared1 = runSurvivalAsync(
		if attackRunnerById[winner1] ~= nil then winner1 else nil,
		GameConfig.Run.Survival1Seconds
	)
	if not anyPlayersPresent() then
		return false
	end
	if not cleared1 then
		showResult(false)
		return true
	end
	runDebriefAsync()

	-- Round 2: Bomb Belly vs whichever mutation was not selected in round 1
	GameLoopServer._roundIndex = 2
	local unchosen: MutationId.EnumType = if winner1 == MutationId.LaserEye
		then MutationId.RocketLegs
		else MutationId.LaserEye
	local round2Options: { MutationId.EnumType } = { MutationId.BombBelly, unchosen }
	local winner2, contributors2 = runVoteAsync(round2Options)
	runAssemblyAsync(winner2, contributors2)
	local cleared2 = runSurvivalAsync(
		if attackRunnerById[winner2] ~= nil then winner2 else nil,
		GameConfig.Run.Survival2Seconds
	)
	if not anyPlayersPresent() then
		return false
	end

	showResult(cleared2)
	return true
end

--- Current phase, exposed so CharacterSpawner can pick lobby vs arena spawns.
function GameLoopServer.getPhase(): GamePhase.EnumType
	return GameLoopServer._phase
end

function GameLoopServer.start()
	Players.CharacterAutoLoads = false

	HorrorLighting.apply()
	ArenaBuilder.build()
	LobbyBuilder.build()
	MonsterRig.build(ArenaBuilder.getContainmentCFrame())
	PlayerStateServer.start()
	VoteServer.start()
	LobbyServer.start()
	FlashlightServer.start()
	ChamberLockerServer.start()

	PlayerStateServer.stateChanged:Connect(broadcastSnapshot)
	ChamberServer.stateChanged:Connect(broadcastSnapshot)

	Network.connectEvent(Network.RemoteEvents.RequestPlayAgain, function(_player: Player)
		if GameLoopServer._phase == GamePhase.Result then
			GameLoopServer._playAgainRequested:Fire()
		end
	end, Network.t.instanceOf("Player"))

	-- Keep-alive rebroadcast: covers late joiners and any missed snapshot
	task.spawn(function()
		while true do
			task.wait(SNAPSHOT_REBROADCAST_SECONDS)
			broadcastSnapshot()
		end
	end)

	-- Main loop: lobby ready-up, then either the procedural chamber prototype
	-- (ADR-003) or the original arena run; afterwards everyone returns to the
	-- lobby and the loop repeats
	task.spawn(function()
		while true do
			setPhase(GamePhase.Waiting, 0)
			teleportAllCharacters(LobbyBuilder.getNextSpawnCFrame)
			LobbyServer.waitForStartAsync()

			if GameConfig.Run.UseChamberPrototype then
				local runCompleted = runChamberArcAsync()
				if runCompleted and anyPlayersPresent() then
					GameLoopServer._playAgainRequested:Wait()
				end
			else
				teleportAllCharacters(ArenaBuilder.getNextSpawnCFrame)
				local runCompleted = runOnceAsync()
				if runCompleted and anyPlayersPresent() then
					GameLoopServer._playAgainRequested:Wait()
				end
			end

			resetForNewRun()
		end
	end)
end

return GameLoopServer
