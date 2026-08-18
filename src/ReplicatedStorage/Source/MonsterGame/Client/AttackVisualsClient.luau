--!strict

--[[
	Renders every attack telegraph and attack visual locally, driven by
	MutationTelegraph events from the server. The server only does hit math;
	rendering client-side keeps beams, lanes, and fuse rings buttery smooth.

	Telegraph shape language (never color alone):
	  Laser Eye   -> floor wedge whose segments appear in sweep direction,
	                 then a tall beam sweeps across it
	  Rocket Legs -> rectangular lane with diamonds appearing toward the
	                 destination, start and destination rings
	  Bomb Belly  -> floor circles with a shrinking fuse ring and a falling
	                 bomb, then an expanding blast sphere

	All timing is anchored to the server timestamp in the payload so every
	client detonates in sync with the server's hit checks.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Network = require(ReplicatedStorage.Source.Network)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local GameTypes = require(ReplicatedStorage.Source.MonsterGame.GameTypes)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)

local TELEGRAPH_COLOR = Color3.fromRGB(255, 120, 60)
local LASER_BEAM_COLOR = Color3.fromRGB(255, 60, 60)
local LANE_COLOR = Color3.fromRGB(255, 170, 60)
local BOMB_ZONE_COLOR = Color3.fromRGB(255, 110, 90)
local FUSE_RING_COLOR = Color3.fromRGB(255, 230, 120)
local BLAST_COLOR = Color3.fromRGB(255, 200, 120)

local WEDGE_SEGMENT_COUNT = 7
local LANE_CHEVRON_COUNT = 5

local AttackVisualsClient = {}
AttackVisualsClient._folder = nil :: Folder?

local function getVisualsFolder(): Folder
	local folder = AttackVisualsClient._folder
	if folder and folder.Parent then
		return folder
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = ArenaObjectName.ClientVisualsFolder
	newFolder.Parent = Workspace
	AttackVisualsClient._folder = newFolder
	return newFolder
end

type VisualPartProps = {
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	transparency: number,
	shape: Enum.PartType?,
}

local function createVisualPart(props: VisualPartProps): Part
	local part = Instance.new("Part")
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color
	part.Material = Enum.Material.Neon
	part.Transparency = props.transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = getVisualsFolder()
	return part
end

local function angleToDirection(angle: number): Vector3
	return Vector3.new(math.sin(angle), 0, math.cos(angle))
end

-- Seconds already elapsed since the server stamped the payload
local function getElapsed(startedAtServerTime: number): number
	return math.max(0, Workspace:GetServerTimeNow() - startedAtServerTime)
end

local function renderLaser(payload: GameTypes.LaserTelegraphType)
	local origin = payload.origin
	local range = payload.rangeStuds
	local elapsed = getElapsed(payload.startedAtServerTime)
	local telegraphRemaining = math.max(0.1, payload.telegraphSeconds - elapsed)

	-- Wedge segments appear one by one in the sweep direction
	local segments: { Part } = {}
	local segmentAngles: { number } = {}
	local appearSeconds = math.min(0.4, telegraphRemaining * 0.5)
	for index = 1, WEDGE_SEGMENT_COUNT do
		local alpha = (index - 1) / (WEDGE_SEGMENT_COUNT - 1)
		local angle = payload.startAngle + (payload.endAngle - payload.startAngle) * alpha
		local direction = angleToDirection(angle)
		local segment = createVisualPart({
			size = Vector3.new(2.4, 0.1, range),
			cframe = CFrame.lookAt(origin, origin + direction) * CFrame.new(0, 0.12, -range / 2),
			color = TELEGRAPH_COLOR,
			transparency = 1,
		})
		table.insert(segments, segment)
		table.insert(segmentAngles, angle)

		task.delay(appearSeconds * alpha, function()
			TweenService:Create(segment, TweenInfo.new(0.15), { Transparency = 0.4 }):Play()
		end)
	end

	-- Fire: a tall beam sweeps across the wedge; passed segments dim out
	task.delay(telegraphRemaining, function()
		local beam = createVisualPart({
			size = Vector3.new(1.6, 9, range),
			cframe = CFrame.lookAt(origin, origin + angleToDirection(payload.startAngle))
				* CFrame.new(0, 4.5, -range / 2),
			color = LASER_BEAM_COLOR,
			transparency = 0.05,
		})

		local sweepStartClock = os.clock()
		local sweepConnection: RBXScriptConnection? = nil
		sweepConnection = RunService.RenderStepped:Connect(function()
			local alpha = math.clamp((os.clock() - sweepStartClock) / payload.sweepSeconds, 0, 1)
			local angle = payload.startAngle + (payload.endAngle - payload.startAngle) * alpha
			beam.CFrame = CFrame.lookAt(origin, origin + angleToDirection(angle)) * CFrame.new(0, 4.5, -range / 2)

			-- Dim segments the beam has already passed (the safe side grows)
			for index, segment in segments do
				local segmentAlpha = (segmentAngles[index] - payload.startAngle)
					/ (payload.endAngle - payload.startAngle)
				if segmentAlpha <= alpha then
					segment.Transparency = 0.85
				end
			end

			if alpha >= 1 then
				if sweepConnection then
					sweepConnection:Disconnect()
				end
				TweenService:Create(beam, TweenInfo.new(0.2), { Transparency = 1 }):Play()
				task.delay(0.25, function()
					beam:Destroy()
					for _, segment in segments do
						segment:Destroy()
					end
				end)
			end
		end)
	end)
end

local function renderDash(payload: GameTypes.DashTelegraphType)
	local startPosition = payload.startPosition
	local endPosition = payload.endPosition
	local laneVector = endPosition - startPosition
	local laneLength = laneVector.Magnitude
	local elapsed = getElapsed(payload.startedAtServerTime)
	local telegraphRemaining = math.max(0.1, payload.telegraphSeconds - elapsed)

	local laneCFrame = CFrame.lookAt(startPosition, endPosition)

	local lane = createVisualPart({
		size = Vector3.new(payload.laneWidthStuds, 0.1, laneLength),
		cframe = laneCFrame * CFrame.new(0, 0.1, -laneLength / 2),
		color = LANE_COLOR,
		transparency = 0.55,
	})

	-- Clear start and destination markers
	local startRing = createVisualPart({
		size = Vector3.new(0.3, payload.laneWidthStuds, payload.laneWidthStuds),
		cframe = CFrame.new(startPosition + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = LANE_COLOR,
		transparency = 0.3,
		shape = Enum.PartType.Cylinder,
	})
	local endRing = createVisualPart({
		size = Vector3.new(0.3, payload.laneWidthStuds, payload.laneWidthStuds),
		cframe = CFrame.new(endPosition + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = LASER_BEAM_COLOR,
		transparency = 0.3,
		shape = Enum.PartType.Cylinder,
	})

	-- Diamonds appear in travel direction: unmistakable "it dashes THAT way"
	local chevrons: { Part } = {}
	local appearSeconds = math.min(0.5, telegraphRemaining * 0.6)
	for index = 1, LANE_CHEVRON_COUNT do
		local alpha = index / (LANE_CHEVRON_COUNT + 1)
		local chevron = createVisualPart({
			size = Vector3.new(2.6, 0.12, 2.6),
			cframe = laneCFrame * CFrame.new(0, 0.18, -laneLength * alpha) * CFrame.Angles(0, math.rad(45), 0),
			color = LASER_BEAM_COLOR,
			transparency = 1,
		})
		table.insert(chevrons, chevron)
		task.delay(appearSeconds * alpha, function()
			TweenService:Create(chevron, TweenInfo.new(0.12), { Transparency = 0.15 }):Play()
		end)
	end

	-- Dash moment: the lane flashes bright, then everything fades
	task.delay(telegraphRemaining, function()
		lane.Transparency = 0.2
		task.delay(payload.dashSeconds + 0.2, function()
			for _, part in { lane, startRing, endRing } do
				TweenService:Create(part, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			end
			for _, chevron in chevrons do
				TweenService:Create(chevron, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			end
			task.delay(0.35, function()
				lane:Destroy()
				startRing:Destroy()
				endRing:Destroy()
				for _, chevron in chevrons do
					chevron:Destroy()
				end
			end)
		end)
	end)
end

local function renderBomb(payload: GameTypes.BombTelegraphType)
	local radius = payload.markerRadiusStuds
	local elapsed = getElapsed(payload.startedAtServerTime)
	local fuseRemaining = math.max(0.1, payload.fuseSeconds - elapsed)

	for _, markerPosition in payload.markerPositions do
		local zone = createVisualPart({
			size = Vector3.new(0.2, radius * 2, radius * 2),
			cframe = CFrame.new(markerPosition + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			color = BOMB_ZONE_COLOR,
			transparency = 0.45,
		})
		zone.Shape = Enum.PartType.Cylinder

		-- Shrinking fuse ring: readable countdown that isn't just color
		local fuseRing = createVisualPart({
			size = Vector3.new(0.24, radius * 2, radius * 2),
			cframe = CFrame.new(markerPosition + Vector3.new(0, 0.22, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			color = FUSE_RING_COLOR,
			transparency = 0.15,
			shape = Enum.PartType.Cylinder,
		})
		TweenService:Create(fuseRing, TweenInfo.new(fuseRemaining, Enum.EasingStyle.Linear), {
			Size = Vector3.new(0.24, 1, 1),
		}):Play()

		-- The bomb visibly falls from above the marker
		local bomb = createVisualPart({
			size = Vector3.new(2.4, 2.4, 2.4),
			cframe = CFrame.new(markerPosition + Vector3.new(0, 30, 0)),
			color = LASER_BEAM_COLOR,
			transparency = 0,
			shape = Enum.PartType.Ball,
		})
		TweenService:Create(bomb, TweenInfo.new(fuseRemaining, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(markerPosition + Vector3.new(0, 1.2, 0)),
		}):Play()

		-- Detonation: expanding blast sphere, then cleanup
		task.delay(fuseRemaining, function()
			bomb:Destroy()
			fuseRing:Destroy()

			local blast = createVisualPart({
				size = Vector3.new(3, 3, 3),
				cframe = CFrame.new(markerPosition + Vector3.new(0, 2, 0)),
				color = BLAST_COLOR,
				transparency = 0.1,
				shape = Enum.PartType.Ball,
			})
			TweenService:Create(blast, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(radius * 2, radius * 2, radius * 2),
				Transparency = 1,
			}):Play()
			TweenService:Create(zone, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			task.delay(0.35, function()
				blast:Destroy()
				zone:Destroy()
			end)
		end)
	end
end

function AttackVisualsClient.start()
	Network.connectEvent(Network.RemoteEvents.MutationTelegraph, function(payload: { [string]: any })
		if payload.mutationId == MutationId.LaserEye then
			renderLaser(payload :: GameTypes.LaserTelegraphType)
		elseif payload.mutationId == MutationId.RocketLegs then
			renderDash(payload :: GameTypes.DashTelegraphType)
		elseif payload.mutationId == MutationId.BombBelly then
			renderBomb(payload :: GameTypes.BombTelegraphType)
		end
	end, Network.t.table)
end

return AttackVisualsClient
