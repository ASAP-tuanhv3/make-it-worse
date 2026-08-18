--!strict

--[[
	Rocket Legs attack (DASH, Danger 2):
	  Anticipation -> the monster faces the destination, crouches, rockets ignite
	  Telegraph    -> clients render a 10-stud lane with directional chevrons (~1.3s)
	  Execute      -> the monster dashes through the lane in ~0.7s
	  Recovery     -> visible wall-stun wobble at the destination perch

	The dash always travels from the monster's nearest perch to the opposite
	perch, so the lane crosses the arena center and never blocks every escape
	route. Counterplay: move perpendicular to the lane. One dash can remove
	at most 1 Integrity per player.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Network = require(ReplicatedStorage.Source.Network)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local ArenaBuilder = require(ServerStorage.Source.MonsterGame.ArenaBuilder)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)

local RocketLegsAttack = {}

local function getFlatPosition(position: Vector3): Vector3
	return Vector3.new(position.X, 0, position.Z)
end

function RocketLegsAttack.runAsync(_isFirstExposure: boolean)
	local config = GameConfig.RocketLegs
	local perchCFrames = ArenaBuilder.getPerchCFrames()
	local monsterPosition = getFlatPosition(MonsterRig.getPosition())

	-- Dash from the nearest perch to the opposite perch, straight through the arena
	local nearestIndex = 1
	local nearestDistance = math.huge
	for index, perchCFrame in perchCFrames do
		local distance = (getFlatPosition(perchCFrame.Position) - monsterPosition).Magnitude
		if distance < nearestDistance then
			nearestDistance = distance
			nearestIndex = index
		end
	end
	local oppositeIndex = ((nearestIndex - 1 + 2) % #perchCFrames) + 1

	local startPosition = monsterPosition
	local endPosition = getFlatPosition(perchCFrames[oppositeIndex].Position)
	local dashDirection = (endPosition - startPosition).Unit

	-- Anticipation: face the destination, crouch, ignite the rockets
	MonsterRig.faceAsync(endPosition, 0.35)
	MonsterRig.setCrouch(true)
	MonsterRig.setRocketFlames(true)

	local telegraph: GameTypes.DashTelegraphType = {
		mutationId = MutationId.RocketLegs,
		startPosition = startPosition,
		endPosition = endPosition,
		laneWidthStuds = config.LaneWidthStuds,
		telegraphSeconds = config.TelegraphSeconds,
		dashSeconds = config.DashSeconds,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	}
	Network.fireAllClients(Network.RemoteEvents.MutationTelegraph, telegraph)

	task.wait(config.TelegraphSeconds)
	MonsterRig.setCrouch(false)

	-- Execute: dash the rig while sweeping a hit radius along the lane
	local rootPart = MonsterRig.getRootPart()
	local dashTargetCFrame = CFrame.lookAt(endPosition, endPosition + dashDirection)
	local dashTween = TweenService:Create(
		rootPart,
		TweenInfo.new(config.DashSeconds, Enum.EasingStyle.Linear),
		{ CFrame = dashTargetCFrame }
	)
	dashTween:Play()

	local hitPlayers: { [Player]: boolean } = {}
	local startClock = os.clock()
	while true do
		RunService.Heartbeat:Wait()
		local alpha = math.clamp((os.clock() - startClock) / config.DashSeconds, 0, 1)
		local monsterCenter = startPosition:Lerp(endPosition, alpha)

		for _, player in PlayerStateServer.getActivePlayers() do
			if hitPlayers[player] then
				continue
			end
			local character = player.Character
			local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
			if not playerRoot or not playerRoot:IsA("BasePart") then
				continue
			end

			local flatDistance = (getFlatPosition(playerRoot.Position) - monsterCenter).Magnitude
			if flatDistance <= config.HitRadiusStuds then
				if PlayerStateServer.applyHit(player, HitCause.RocketLegs, monsterCenter) then
					hitPlayers[player] = true
				end
			end
		end

		if alpha >= 1 then
			break
		end
	end

	MonsterRig.setRocketFlames(false)

	-- Recovery: visible wall-stun moment at the destination
	MonsterRig.wobbleAsync(config.RecoverySeconds)
	MonsterRig.faceAsync(Vector3.zero, 0.3)
end

return RocketLegsAttack
