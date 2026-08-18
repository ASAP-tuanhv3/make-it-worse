--!strict

--[[
	Laser Eye attack (SWEEP, Danger 1):
	  Anticipation -> the monster faces the arena and the giant eye charges
	  Telegraph    -> clients render a ~90-degree wedge (1.4s; +0.6s first time)
	  Execute      -> a beam sweeps across the wedge over ~1.2s
	  Recovery     -> handled by the game loop's attack gap

	The server computes hits geometrically: a player is hit when the sweeping
	beam angle passes over their position within range. One sweep can remove
	at most 1 Integrity per player. Counterplay: move toward the trailing
	safe side — at least three quarters of the arena is never covered.

	Angle convention (shared with the client renderer):
	  angle = math.atan2(direction.X, direction.Z)
	  direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Network = require(ReplicatedStorage.Source.Network)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local MonsterRig = require(ServerStorage.Source.MonsterGame.MonsterRig)
local PlayerStateServer = require(ServerStorage.Source.MonsterGame.PlayerStateServer)

local rng = Random.new()

local LaserEyeAttack = {}

-- Shortest signed angle from `fromAngle` to `toAngle`
local function angleDelta(toAngle: number, fromAngle: number): number
	return math.atan2(math.sin(toAngle - fromAngle), math.cos(toAngle - fromAngle))
end

-- True when playerAngle lies inside the arc swept from fromAngle to toAngle
local function isAngleInSweptArc(playerAngle: number, fromAngle: number, toAngle: number, tolerance: number): boolean
	local sweep = angleDelta(toAngle, fromAngle)
	local relative = angleDelta(playerAngle, fromAngle)
	if sweep >= 0 then
		return relative >= -tolerance and relative <= sweep + tolerance
	else
		return relative <= tolerance and relative >= sweep - tolerance
	end
end

local function getFlatPosition(part: BasePart): Vector3
	return Vector3.new(part.Position.X, 0, part.Position.Z)
end

function LaserEyeAttack.runAsync(isFirstExposure: boolean)
	local config = GameConfig.LaserEye
	local monsterPosition = MonsterRig.getPosition()
	local origin = Vector3.new(monsterPosition.X, 0, monsterPosition.Z)
	local arenaCenter = Vector3.zero

	-- Sweep sector: centered on the arena from the monster's perch,
	-- sweeping in a random direction so the safe side varies
	local baseDirection = (arenaCenter - origin)
	if baseDirection.Magnitude < 0.01 then
		baseDirection = Vector3.new(0, 0, 1)
	end
	baseDirection = baseDirection.Unit
	local baseAngle = math.atan2(baseDirection.X, baseDirection.Z)
	local halfSweep = math.rad(config.SweepAngleDegrees) / 2
	local sweepSign = if rng:NextNumber() < 0.5 then 1 else -1
	local startAngle = baseAngle - halfSweep * sweepSign
	local endAngle = baseAngle + halfSweep * sweepSign

	local telegraphSeconds = config.TelegraphSeconds
		+ (if isFirstExposure then config.FirstExposureExtraSeconds else 0)

	-- Anticipation: turn to the arena and charge the eye
	MonsterRig.faceAsync(arenaCenter, 0.35)
	MonsterRig.setEyeCharge(true)

	local telegraph: GameTypes.LaserTelegraphType = {
		mutationId = MutationId.LaserEye,
		origin = origin,
		startAngle = startAngle,
		endAngle = endAngle,
		telegraphSeconds = telegraphSeconds,
		sweepSeconds = config.SweepSeconds,
		rangeStuds = config.RangeStuds,
		startedAtServerTime = Workspace:GetServerTimeNow(),
	}
	Network.fireAllClients(Network.RemoteEvents.MutationTelegraph, telegraph)

	task.wait(telegraphSeconds)
	MonsterRig.setEyeCharge(false)

	-- Execute: sweep the beam, hitting each player at most once
	local hitPlayers: { [Player]: boolean } = {}
	local tolerance = math.rad(config.BeamHitToleranceDegrees)
	local startClock = os.clock()
	local previousAngle = startAngle

	while true do
		RunService.Heartbeat:Wait()
		local alpha = math.clamp((os.clock() - startClock) / config.SweepSeconds, 0, 1)
		local currentAngle = startAngle + (endAngle - startAngle) * alpha

		for _, player in PlayerStateServer.getActivePlayers() do
			if hitPlayers[player] then
				continue
			end
			local character = player.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart")
			if not rootPart or not rootPart:IsA("BasePart") then
				continue
			end

			local toPlayer = getFlatPosition(rootPart) - origin
			if toPlayer.Magnitude > config.RangeStuds or toPlayer.Magnitude < 0.01 then
				continue
			end

			local playerAngle = math.atan2(toPlayer.Unit.X, toPlayer.Unit.Z)
			if isAngleInSweptArc(playerAngle, previousAngle, currentAngle, tolerance) then
				if PlayerStateServer.applyHit(player, HitCause.LaserEye, origin) then
					hitPlayers[player] = true
				end
			end
		end

		previousAngle = currentAngle
		if alpha >= 1 then
			break
		end
	end
end

return LaserEyeAttack
