--!strict

--[[
	Client orchestrator for BUILD A MONSTER... THEN RUN!

	Consumes game state snapshots from the server and drives:
	  - which UI layer is visible per phase (vote / HUD / result / banners)
	  - scripted camera moments (assembly reveal, result framing)
	  - Captured spectating (follow an active player, switch on demand)
	  - cause-of-hit feedback

	All game logic lives on the server; this module only presents it.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Network = require(ReplicatedStorage.Source.Network)
local UIHandler = require(ReplicatedStorage.Source.UI.UIHandler)
local UILayerId = require(ReplicatedStorage.Source.SharedConstants.UILayerId)
local GamePhase = require(ReplicatedStorage.Source.MonsterGame.GamePhase)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local IronLungRules = require(ReplicatedStorage.Source.MonsterGame.IronLungRules)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationInfo = require(ReplicatedStorage.Source.MonsterGame.MutationInfo)
local RelayStabiliseRules = require(ReplicatedStorage.Source.MonsterGame.RelayStabiliseRules)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local AttackVisualsClient = require(ReplicatedStorage.Source.MonsterGame.Client.AttackVisualsClient)
local StaminaClient = require(ReplicatedStorage.Source.MonsterGame.Client.StaminaClient)
local FlashlightClient = require(ReplicatedStorage.Source.MonsterGame.Client.FlashlightClient)
local AlertEyeClient = require(ReplicatedStorage.Source.MonsterGame.Client.AlertEyeClient)
local RelayCallClient = require(ReplicatedStorage.Source.MonsterGame.Client.RelayCallClient)
local LockerClient = require(ReplicatedStorage.Source.MonsterGame.Client.LockerClient)
local RelayStabiliseClient = require(ReplicatedStorage.Source.MonsterGame.Client.RelayStabiliseClient)
local CameraDirector = require(ReplicatedStorage.Source.MonsterGame.Client.CameraDirector)
local UIAnnouncement = require(ReplicatedStorage.Source.UI.UILayers.UIAnnouncement)
local UIMutationVote = require(ReplicatedStorage.Source.UI.UILayers.UIMutationVote)
local UISurvivalHud = require(ReplicatedStorage.Source.UI.UILayers.UISurvivalHud)
local UIRunResult = require(ReplicatedStorage.Source.UI.UILayers.UIRunResult)

local localPlayer = Players.LocalPlayer :: Player

local SCREAM_BANNER_SECONDS = 2.5 -- Iron Lung: long enough to connect cause and effect

local MonsterGameClient = {}
MonsterGameClient._currentPhase = GamePhase.Waiting :: GamePhase.EnumType
MonsterGameClient._isSpectating = false
MonsterGameClient._spectateTargetUserId = nil :: number?
MonsterGameClient._latestSnapshot = nil :: GameTypes.GameSnapshotType?
MonsterGameClient._lastChamberState = nil :: GameTypes.ChamberStateType?

local function getCauseDisplayName(cause: string): string
	if cause == HitCause.Monster then
		return GameString.TheMonster
	end
	local info = MutationInfo[cause :: any]
	if info then
		return info.displayName
	end
	return GameString.TheLabMadeItWorse
end

local function buildContributorCallout(snapshot: GameTypes.GameSnapshotType): string
	local mutationId = snapshot.winningMutationId
	if not mutationId then
		return ""
	end
	local mutationName = MutationInfo[mutationId].displayName
	local names = snapshot.winnerContributorNames or {}

	if #names == 0 then
		return string.format(GameString.MadeItWorseFormat, GameString.TheLabMadeItWorse, mutationName)
	elseif #names == 1 then
		return string.format(GameString.MadeItWorseFormat, names[1], mutationName)
	else
		return string.format(GameString.MadeItWorsePlusFormat, names[1], #names - 1, mutationName)
	end
end

local function getMyState(snapshot: GameTypes.GameSnapshotType): GameTypes.PlayerStateType?
	for _, playerState in snapshot.playerStates do
		if playerState.userId == localPlayer.UserId then
			return playerState
		end
	end
	return nil
end

local function getActiveOtherPlayers(snapshot: GameTypes.GameSnapshotType): { Player }
	local activePlayers: { Player } = {}
	for _, playerState in snapshot.playerStates do
		if not playerState.isCaptured and playerState.userId ~= localPlayer.UserId then
			local player = Players:GetPlayerByUserId(playerState.userId)
			if player then
				table.insert(activePlayers, player)
			end
		end
	end
	return activePlayers
end

local function stopSpectating()
	if MonsterGameClient._isSpectating then
		MonsterGameClient._isSpectating = false
		MonsterGameClient._spectateTargetUserId = nil
		UISurvivalHud.setCapturedInfo(nil)
		UISurvivalHud.setSpectatingName(nil)
		CameraDirector.restore()
	end
end

local function updateSpectating(snapshot: GameTypes.GameSnapshotType)
	local myState = getMyState(snapshot)
	local isThreatPhase = snapshot.phase == GamePhase.Survival or snapshot.phase == GamePhase.Chamber
	local shouldSpectate = isThreatPhase and myState ~= nil and myState.isCaptured

	-- Jarred players are anchored: no sprinting, no stamina drain
	StaminaClient.setSprintAllowed(myState == nil or not myState.isCaptured)

	if not shouldSpectate then
		stopSpectating()
		return
	end

	local capturedBy = (myState :: GameTypes.PlayerStateType).capturedByCause
	local capturedText = if capturedBy ~= nil and capturedBy ~= HitCause.Fall
		then string.format(GameString.CapturedByFormat, getCauseDisplayName(capturedBy))
		else GameString.CapturedByTheLab
	UISurvivalHud.setCapturedInfo(capturedText)
	MonsterGameClient._isSpectating = true

	-- Keep following a valid active player
	local activeOthers = getActiveOtherPlayers(snapshot)
	if #activeOthers == 0 then
		UISurvivalHud.setSpectatingName(nil)
		return
	end

	local currentTarget: Player? = nil
	for _, player in activeOthers do
		if player.UserId == MonsterGameClient._spectateTargetUserId then
			currentTarget = player
			break
		end
	end
	if not currentTarget then
		currentTarget = activeOthers[1]
		MonsterGameClient._spectateTargetUserId = (currentTarget :: Player).UserId
	end

	CameraDirector.spectate(currentTarget :: Player)
	UISurvivalHud.setSpectatingName((currentTarget :: Player).DisplayName)
end

local function cycleSpectateTarget(snapshot: GameTypes.GameSnapshotType?)
	if not snapshot or not MonsterGameClient._isSpectating then
		return
	end
	local activeOthers = getActiveOtherPlayers(snapshot)
	if #activeOthers == 0 then
		return
	end

	local currentIndex = 0
	for index, player in activeOthers do
		if player.UserId == MonsterGameClient._spectateTargetUserId then
			currentIndex = index
			break
		end
	end
	local nextTarget = activeOthers[(currentIndex % #activeOthers) + 1]
	MonsterGameClient._spectateTargetUserId = nextTarget.UserId
	CameraDirector.spectate(nextTarget)
	UISurvivalHud.setSpectatingName(nextTarget.DisplayName)
end

local function onPhaseChanged(snapshot: GameTypes.GameSnapshotType)
	local phase = snapshot.phase

	-- Default layer state per phase; each branch opts back in
	UIHandler.hide(UILayerId.MutationVote)
	UIHandler.hide(UILayerId.RunResult)
	UIHandler.hide(UILayerId.SurvivalHud)

	if phase == GamePhase.Waiting then
		UIAnnouncement.hideBanner()
		stopSpectating()
		CameraDirector.restore()
	elseif phase == GamePhase.Chamber then
		stopSpectating()
		CameraDirector.restore()
		UIHandler.show(UILayerId.SurvivalHud)
		UISurvivalHud.updateSnapshot(snapshot)
		MonsterGameClient._lastChamberState = snapshot.chamber
		local chamber = snapshot.chamber
		if chamber and chamber.wakeAtServerTime then
			-- Re-entering Chamber after the assembly reveal: the wake countdown.
			local remaining = math.max(1, math.ceil(chamber.wakeAtServerTime - Workspace:GetServerTimeNow()))
			UIAnnouncement.showBanner(string.format(GameString.MonsterWakesFormat, remaining), "", remaining)
		elseif chamber and not chamber.monsterAwake then
			local title = string.format(GameString.ChamberEnterFormat, chamber.chamberIndex, chamber.chamberTotal)
			UIAnnouncement.showBanner(title, GameString.FindTheRelays, 4)
		else
			-- Mid-hunt late join, or no chamber state yet: straight to the objective.
			UIAnnouncement.showBanner(GameString.FindTheRelays, "", 4)
		end
	elseif phase == GamePhase.Intro then
		stopSpectating()
		CameraDirector.restore()
		UIAnnouncement.showBanner(GameString.ChooseWhatWillChaseYou, "", GameConfig.Run.IntroSeconds)
	elseif phase == GamePhase.Vote then
		UIAnnouncement.hideBanner()
		UIHandler.show(UILayerId.MutationVote)
		UIMutationVote.beginVote(snapshot)
	elseif phase == GamePhase.Assembly then
		local mutationId = snapshot.winningMutationId
		local subtitle = if mutationId then MutationInfo[mutationId].counterplayText else ""
		UIAnnouncement.showBanner(buildContributorCallout(snapshot), subtitle, GameConfig.Run.AssemblySeconds)
		CameraDirector.focusOnMonsterAsync(GameConfig.Run.AssemblySeconds - 0.3)
	elseif phase == GamePhase.Survival then
		UIAnnouncement.hideBanner()
		UIHandler.show(UILayerId.SurvivalHud)
		UISurvivalHud.updateSnapshot(snapshot)
	elseif phase == GamePhase.Debrief then
		stopSpectating()
		CameraDirector.restore()
		local subtitle = if snapshot.lastSurvivorName
			then string.format(GameString.LastSurvivorFormat, snapshot.lastSurvivorName)
			else ""
		UIAnnouncement.showBanner(GameString.YouSurvivedYourIdea, subtitle, GameConfig.Run.DebriefSeconds)
	elseif phase == GamePhase.Result then
		UIAnnouncement.hideBanner()
		stopSpectating()
		UIHandler.show(UILayerId.RunResult)
		UIRunResult.displayResult(snapshot)
		CameraDirector.showResultView()
	end
end

-- Chamber progress rides the snapshot: announce relay presses, the exit
-- unlock, and the cleared moment as their values change.
local function updateChamberAnnouncements(snapshot: GameTypes.GameSnapshotType)
	local chamber = snapshot.chamber
	if not chamber then
		return
	end
	local previous = MonsterGameClient._lastChamberState
	MonsterGameClient._lastChamberState = chamber

	if previous and chamber.chamberIndex ~= previous.chamberIndex then
		local title = string.format(GameString.ChamberEnterFormat, chamber.chamberIndex, chamber.chamberTotal)
		UIAnnouncement.showBanner(title, GameString.FindTheRelays, 4)
	elseif chamber.monsterAwake and (not previous or not previous.monsterAwake) then
		UIAnnouncement.showBanner(GameString.MonsterAwake, "", 2.5)
	elseif chamber.wakeAtServerTime and (not previous or not previous.wakeAtServerTime) then
		local remaining = math.max(1, math.ceil(chamber.wakeAtServerTime - Workspace:GetServerTimeNow()))
		UIAnnouncement.showBanner(string.format(GameString.MonsterWakesFormat, remaining), "", remaining)
	elseif chamber.cleared and (not previous or not previous.cleared) then
		local title = if chamber.chamberIndex >= chamber.chamberTotal
			then GameString.AllChambersCleared
			else string.format(GameString.ChamberClearedFormat, chamber.chamberIndex, chamber.chamberTotal)
		UIAnnouncement.showBanner(title, "", 3)
	elseif chamber.exitUnlocked and (not previous or not previous.exitUnlocked) then
		UIAnnouncement.showBanner(GameString.ExitUnlocked, "", 4)
	elseif previous and chamber.relaysPressed > previous.relaysPressed then
		local progress = string.format(GameString.RelayProgressFormat, chamber.relaysPressed, chamber.relayTotal)
		UIAnnouncement.showBanner(progress, "", 2.5)
	elseif previous and chamber.relaysPressed < previous.relaysPressed then
		-- Relay Hunger drained one back to red: this has to be loud, or players
		-- walk to an exit that never opens.
		UIAnnouncement.showBanner(
			GameString.RelayDrainedBanner,
			string.format(GameString.RelayDrainedSubtitleFormat, chamber.relaysPressed, chamber.relayTotal),
			3
		)
	end
end

-- Passive mutations the client renders by itself. Static Hide's light
-- corruption lives entirely in FlashlightClient, so all the snapshot has to do
-- is say whether it is bolted on yet.
local function updatePassiveMutations(snapshot: GameTypes.GameSnapshotType)
	local isStaticHideInstalled = false
	for _, installed in snapshot.installedMutations do
		if installed.mutationId == MutationId.StaticHide then
			isStaticHideInstalled = true
			break
		end
	end
	FlashlightClient.setStaticHideActive(isStaticHideInstalled)
end

local function onSnapshot(snapshot: GameTypes.GameSnapshotType)
	local previousPhase = MonsterGameClient._currentPhase
	MonsterGameClient._currentPhase = snapshot.phase
	MonsterGameClient._latestSnapshot = snapshot

	updatePassiveMutations(snapshot)

	if snapshot.phase ~= previousPhase then
		onPhaseChanged(snapshot)
	end

	-- Continuous updates within a phase
	if snapshot.phase == GamePhase.Chamber then
		updateChamberAnnouncements(snapshot)
		UISurvivalHud.updateSnapshot(snapshot)
		updateSpectating(snapshot)
	elseif snapshot.phase == GamePhase.Vote then
		UIMutationVote.updateVotes(snapshot)
	elseif snapshot.phase == GamePhase.Survival then
		UISurvivalHud.updateSnapshot(snapshot)
		updateSpectating(snapshot)
	elseif snapshot.phase == GamePhase.Result then
		UIRunResult.displayResult(snapshot)
	end
end

-- Iron Lung's scream. The doors are the server's business; the breath is ours:
-- each client drains its own bar if its character was inside the radius.
local function onMonsterScream(payload: { [string]: any })
	local originPosition = payload.originPosition :: Vector3?
	local radiusStuds = payload.radiusStuds :: number?
	local drainFraction = payload.drainFraction :: number?
	if not originPosition or not radiusStuds or not drainFraction then
		return
	end

	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	if not IronLungRules.isWithinScream(root.Position, originPosition, radiusStuds) then
		return
	end

	StaminaClient.applyScreamDrain(drainFraction)
	UIAnnouncement.showBanner(
		GameString.IronLungScreamBanner,
		GameString.IronLungScreamSubtitle,
		SCREAM_BANNER_SECONDS
	)
end

local function onMutationHit(payload: { [string]: any })
	if payload.userId ~= localPlayer.UserId then
		return
	end

	local cause = payload.cause :: string
	local text = if cause == HitCause.Fall
		then GameString.FellOutOfTheLab
		else string.format(GameString.HitByFormat, getCauseDisplayName(cause))
	UISurvivalHud.showHitFeedback(text)
end

function MonsterGameClient.start()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	UIAnnouncement.setup(playerGui)
	UIMutationVote.setup(playerGui)
	UISurvivalHud.setup(playerGui)
	UIRunResult.setup(playerGui)

	AttackVisualsClient.start()
	StaminaClient.start()
	FlashlightClient.start()
	AlertEyeClient.start()
	RelayCallClient.start()
	LockerClient.start()
	RelayStabiliseClient.start()

	UISurvivalHud.nextSurvivorRequested:Connect(function()
		cycleSpectateTarget(MonsterGameClient._latestSnapshot)
	end)

	-- Sprint meter: the stamina simulation drives the HUD, the HUD's touch
	-- button feeds sprint input back in
	StaminaClient.changed:Connect(
		function(fraction: any, isSprinting: any, isExhausted: any, isSprintLocked: any)
			UISurvivalHud.setStamina(
				fraction :: number,
				isSprinting :: boolean,
				isExhausted :: boolean,
				isSprintLocked == true
			)
		end
	)
	UISurvivalHud.sprintHoldChanged:Connect(function(isHeld: any)
		StaminaClient.setTouchSprintHeld(isHeld :: boolean)
	end)

	-- Relays: RelayCallClient draws the world-space broadcast for every relay
	-- anyone is working; the HUD only ever shows the local player's own dial
	-- and charge bar. Both come off the one session signal, so the needle and
	-- the bar can never disagree about whether a session is live.
	RelayStabiliseClient.sessionChanged:Connect(function(state: any, wasCompleted: any)
		if state then
			UISurvivalHud.setRelayStabilise(state.needle, RelayStabiliseRules.isCentred(state))
			UISurvivalHud.setRelayCall(state.progress)
		else
			UISurvivalHud.setRelayStabilise(nil)
			UISurvivalHud.setRelayCall(nil, wasCompleted :: boolean?)
		end
	end)
	UISurvivalHud.relayNudgeChanged:Connect(function(axis: any)
		RelayStabiliseClient.setTouchNudge(axis :: number)
	end)

	-- Flashlight: keyboard/gamepad input lives in FlashlightClient; the HUD
	-- supplies the touch toggle and mirrors whatever state comes back.
	FlashlightClient.changed:Connect(function(isOn: any)
		UISurvivalHud.setFlashlight(isOn :: boolean)
	end)
	UISurvivalHud.flashlightToggleRequested:Connect(function()
		FlashlightClient.toggle()
	end)
	UISurvivalHud.setFlashlight(FlashlightClient.isOn())

	Network.connectEvent(Network.RemoteEvents.MonsterGameSnapshot, function(snapshot: { [string]: any })
		onSnapshot(snapshot :: GameTypes.GameSnapshotType)
	end, Network.t.table)

	Network.connectEvent(Network.RemoteEvents.MutationHit, onMutationHit, Network.t.table)
	Network.connectEvent(Network.RemoteEvents.MonsterScream, onMonsterScream, Network.t.table)
end

return MonsterGameClient
