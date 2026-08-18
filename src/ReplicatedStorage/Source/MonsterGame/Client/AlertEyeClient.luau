--!strict

--[[
	The "it has seen you" tell.

	An eye floats over the head of every player the monster can currently
	perceive, so being spotted is a moment you can read — on yourself and on
	your teammates ("it can see you, GO"). Two states, one shape:

	  - Chase       — wide open, alarm red, pulsing: it sees you right now.
	  - Investigate — narrowed, amber, dimmed: it lost you and is walking to
	                  where you were. Still on you, but no longer certain.

	Replication model matches the flashlight: the server owns the truth as one
	replicated attribute per character (Attribute.MonsterAlert, written by
	ChamberMonsterServer) and every client draws its own eyes from it. No
	remotes, and no way for a client to fake being unseen.

	The eye is drawn from plain frames (stadium sclera, round iris, round
	pupil, dark outline) rather than an image asset, so it needs no upload and
	stays crisp at any distance. It is AlwaysOnTop on purpose: seeing that the
	monster has your teammate through a wall is the point of the tell.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Connections = require(ReplicatedStorage.Source.Connections)
local Attribute = require(ReplicatedStorage.Source.SharedConstants.Attribute)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MonsterAlertMode = require(ReplicatedStorage.Source.MonsterGame.MonsterAlertMode)

local localPlayer = Players.LocalPlayer :: Player

local BILLBOARD_NAME = "MonsterAlertEye"
local HIDDEN_EPSILON = 0.01 -- below this the eye is off, not merely invisible
-- Iris and pupil are sized against the sclera's WIDTH, which never changes, so
-- narrowing the sclera's height clips them like a lid instead of shrinking
-- them. Both are fractions of the eye's width.
local IRIS_SCALE = 0.5
local PUPIL_SCALE = 0.26

type Eye = {
	head: BasePart,
	billboard: BillboardGui,
	sclera: Frame,
	outline: UIStroke,
	iris: Frame,
	pupil: Frame,
	connections: Connections.ClassType,
	mode: MonsterAlertMode.EnumType?, -- nil: the monster is unaware of this player
	visibility: number, -- 0 hidden .. 1 shown (fade in/out)
	searchBlend: number, -- 0 chasing .. 1 searching (color, narrowing, dimming)
	pulseSeconds: number, -- accumulated chase-pulse phase
}

local AlertEyeClient = {}
AlertEyeClient._eyeByPlayer = {} :: { [Player]: Eye }
AlertEyeClient._connections = Connections.new()

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- Moves `current` toward `target`, covering the full 0..1 range in `seconds`.
local function approach(current: number, target: number, seconds: number, deltaSeconds: number): number
	if seconds <= 0 then
		return target
	end
	local step = deltaSeconds / seconds
	if math.abs(target - current) <= step then
		return target
	end
	return current + (if target > current then step else -step)
end

local function toMode(value: any): MonsterAlertMode.EnumType?
	if value == MonsterAlertMode.Chase then
		return MonsterAlertMode.Chase
	elseif value == MonsterAlertMode.Investigate then
		return MonsterAlertMode.Investigate
	end
	-- Patrol is a state of the monster, not of a player: it is published as an
	-- absent attribute, so anything else means "unaware".
	return nil
end

local function destroyEye(player: Player)
	local eye = AlertEyeClient._eyeByPlayer[player]
	if not eye then
		return
	end
	AlertEyeClient._eyeByPlayer[player] = nil
	eye.connections:disconnect()
	eye.billboard:Destroy()
end

local function makeCircle(name: string, color: Color3, scale: number, parent: GuiObject): Frame
	local circle = Instance.new("Frame")
	circle.Name = name
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(scale, scale)
	circle.SizeConstraint = Enum.SizeConstraint.RelativeXX -- round, and unaffected by the lid
	circle.BackgroundColor3 = color
	circle.BorderSizePixel = 0
	circle.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle

	return circle
end

--- Builds the (client-local) eye for one character. It starts fully hidden;
--- the attribute decides when it shows.
local function buildEye(player: Player, character: Model, playerGui: PlayerGui)
	destroyEye(player)

	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end

	local config = GameConfig.AlertEye

	local billboard = Instance.new("BillboardGui")
	billboard.Name = BILLBOARD_NAME
	billboard.Adornee = head
	billboard.AlwaysOnTop = true -- through walls: that is the information
	billboard.MaxDistance = config.MaxDistanceStuds
	billboard.StudsOffsetWorldSpace = Vector3.new(0, config.HeightStuds, 0)
	billboard.Size = UDim2.fromScale(config.WidthStuds, config.WidthStuds * config.HeightScale)
	billboard.ResetOnSpawn = false
	billboard.Enabled = false
	billboard.Parent = playerGui

	-- Sclera: a stadium (fully rounded rect), which reads as an eye at
	-- billboard scale without needing an image.
	local sclera = Instance.new("Frame")
	sclera.Name = "Sclera"
	sclera.AnchorPoint = Vector2.new(0.5, 0.5)
	sclera.Position = UDim2.fromScale(0.5, 0.5)
	sclera.Size = UDim2.fromScale(1, 1)
	sclera.BackgroundColor3 = toColor3(config.ScleraRGB)
	sclera.BorderSizePixel = 0
	sclera.ClipsDescendants = true -- the lid cuts the iris off; that is the squint
	sclera.Parent = billboard

	local scleraCorner = Instance.new("UICorner")
	scleraCorner.CornerRadius = UDim.new(1, 0)
	scleraCorner.Parent = sclera

	local outline = Instance.new("UIStroke")
	outline.Color = toColor3(config.OutlineRGB)
	outline.Thickness = 2
	outline.Parent = sclera

	local iris = makeCircle("Iris", toColor3(config.ChaseIrisRGB), IRIS_SCALE, sclera)
	local pupil = makeCircle("Pupil", toColor3(config.PupilRGB), PUPIL_SCALE, sclera)

	local eye: Eye = {
		head = head,
		billboard = billboard,
		sclera = sclera,
		outline = outline,
		iris = iris,
		pupil = pupil,
		connections = Connections.new(),
		mode = nil,
		visibility = 0,
		searchBlend = 0,
		pulseSeconds = 0,
	}
	AlertEyeClient._eyeByPlayer[player] = eye

	local function applyAttribute()
		eye.mode = toMode(character:GetAttribute(Attribute.MonsterAlert))
	end

	eye.connections:add(character:GetAttributeChangedSignal(Attribute.MonsterAlert):Connect(applyAttribute))
	eye.connections:add(head.Destroying:Connect(function()
		destroyEye(player)
	end))
	applyAttribute()
end

-- One frame of the eye: fade toward shown/hidden, blend toward chasing or
-- searching, and pulse while it is actively seen.
local function updateEye(player: Player, eye: Eye, deltaSeconds: number)
	if not eye.head.Parent then
		destroyEye(player)
		return
	end

	local config = GameConfig.AlertEye
	local mode = eye.mode

	eye.visibility = approach(eye.visibility, if mode then 1 else 0, config.FadeSeconds, deltaSeconds)
	eye.searchBlend = approach(
		eye.searchBlend,
		if mode == MonsterAlertMode.Investigate then 1 else 0,
		config.FadeSeconds,
		deltaSeconds
	)

	if eye.visibility <= HIDDEN_EPSILON then
		eye.billboard.Enabled = false
		eye.pulseSeconds = 0
		return
	end
	eye.billboard.Enabled = true

	-- Chase pulses; a search sits still, so the pulse fades out with the blend.
	local pulse = 1
	if config.PulseSeconds > 0 then
		eye.pulseSeconds = (eye.pulseSeconds + deltaSeconds) % config.PulseSeconds
		local wave = 0.5 - 0.5 * math.cos(2 * math.pi * eye.pulseSeconds / config.PulseSeconds)
		pulse = 1 + (config.PulseScale - 1) * wave * (1 - eye.searchBlend)
	end

	local width = config.WidthStuds * pulse
	eye.billboard.Size = UDim2.fromScale(width, width * config.HeightScale)

	-- Narrowing: the eye half-closes while it is only searching for you.
	local openness = 1 + (config.SearchOpenFraction - 1) * eye.searchBlend
	eye.sclera.Size = UDim2.fromScale(1, openness)
	eye.iris.BackgroundColor3 = toColor3(config.ChaseIrisRGB):Lerp(toColor3(config.SearchIrisRGB), eye.searchBlend)

	local alpha = eye.visibility * (1 - config.SearchAlpha * eye.searchBlend)
	local transparency = 1 - alpha
	eye.sclera.BackgroundTransparency = transparency
	eye.iris.BackgroundTransparency = transparency
	eye.pupil.BackgroundTransparency = transparency
	eye.outline.Transparency = transparency
end

local function watchPlayer(player: Player, playerGui: PlayerGui)
	AlertEyeClient._connections:add(player.CharacterAdded:Connect(function(character: Model)
		buildEye(player, character, playerGui)
	end))
	AlertEyeClient._connections:add(player.CharacterRemoving:Connect(function()
		destroyEye(player)
	end))
	local character = player.Character
	if character then
		buildEye(player, character, playerGui)
	end
end

function AlertEyeClient.start()
	local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

	for _, player in Players:GetPlayers() do
		watchPlayer(player, playerGui)
	end
	AlertEyeClient._connections:add(Players.PlayerAdded:Connect(function(player: Player)
		watchPlayer(player, playerGui)
	end))
	AlertEyeClient._connections:add(Players.PlayerRemoving:Connect(destroyEye))

	AlertEyeClient._connections:add(RunService.RenderStepped:Connect(function(deltaSeconds: number)
		for player, eye in AlertEyeClient._eyeByPlayer do
			updateEye(player, eye, deltaSeconds)
		end
	end))
end

function AlertEyeClient.stop()
	AlertEyeClient._connections:disconnect()
	for player in AlertEyeClient._eyeByPlayer do
		destroyEye(player)
	end
end

return AlertEyeClient
