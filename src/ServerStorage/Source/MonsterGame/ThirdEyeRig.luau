--!strict

--[[
	The Third Eye: a detached, floating eyeball that hunts on its own
	(design/gdd/monster-mutations.md).

	A small anchored assembly the server glides along ChamberNav paths at
	HoverHeightStuds, exactly like the body but on its own route — it patrols a
	*different* unpressed relay room, so the mutation's real cost is that the
	room you thought was clear is being watched by something the monster does not
	have to be standing in.

	This module is only the body: build, glide, face, and the iris tell (amber
	while it is searching, red the moment it has someone). Perception, pathing
	and room choice live in ChamberMonsterServer, which owns the think loop.

	Indestructible on purpose: players cannot shoot it down, so the counterplay
	is knowing where it is, not removing it.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local weldParts = require(ReplicatedStorage.Source.Utility.weldParts)

local SCLERA_COLOR = Color3.fromRGB(244, 240, 236)
local PUPIL_COLOR = Color3.fromRGB(12, 10, 12)
local TENDRIL_COLOR = Color3.fromRGB(96, 62, 130)

local ThirdEyeRig = {}
ThirdEyeRig._model = nil :: Model?
ThirdEyeRig._root = nil :: Part?
ThirdEyeRig._iris = nil :: Part?
ThirdEyeRig._light = nil :: PointLight?
ThirdEyeRig._bobClock = 0

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function createPart(props: {
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
}): Part
	local root = assert(ThirdEyeRig._root, "ThirdEyeRig.build() has not been called")
	local model = assert(ThirdEyeRig._model, "ThirdEyeRig.build() has not been called")

	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.Color = props.color
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Anchored = true
	if props.shape then
		part.Shape = props.shape
	end
	part.CFrame = root.CFrame * props.offset
	part.Parent = model

	weldParts(part, root)
	part.Anchored = false

	return part
end

--- True once build() has run and the rig has not been destroyed.
function ThirdEyeRig.isBuilt(): boolean
	local model = ThirdEyeRig._model
	return model ~= nil and model.Parent ~= nil
end

--[[
	Builds the eye hovering at `position` (a floor position — HoverHeightStuds is
	added here), facing `lookDirection`. Rebuilding destroys any previous rig.
]]
function ThirdEyeRig.build(position: Vector3, lookDirection: Vector3)
	ThirdEyeRig.destroy()

	local config = GameConfig.ThirdEye
	local model = Instance.new("Model")
	model.Name = ArenaObjectName.ThirdEyeModel

	local root = Instance.new("Part")
	root.Name = ArenaObjectName.ThirdEyeRoot
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CFrame = CFrame.new(position + Vector3.new(0, config.HoverHeightStuds, 0))
	root.Parent = model
	model.PrimaryPart = root

	ThirdEyeRig._model = model
	ThirdEyeRig._root = root
	ThirdEyeRig._bobClock = 0

	createPart({
		name = "ThirdEyeSclera",
		size = Vector3.new(3, 3, 3),
		offset = CFrame.new(0, 0, 0),
		color = SCLERA_COLOR,
		shape = Enum.PartType.Ball,
	})
	local iris = createPart({
		name = "ThirdEyeIris",
		size = Vector3.new(1.5, 1.5, 1.5),
		offset = CFrame.new(0, 0, -1.2),
		color = toColor3(config.IrisIdleRGB),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
	})
	createPart({
		name = "ThirdEyePupil",
		size = Vector3.new(0.7, 0.7, 0.7),
		offset = CFrame.new(0, 0, -1.9),
		color = PUPIL_COLOR,
		shape = Enum.PartType.Ball,
	})
	-- Trailing tendrils: the silhouette has to read as "torn off that thing"
	-- rather than as a floating prop.
	for _, tendrilX in { -0.9, 0, 0.9 } do
		createPart({
			name = "ThirdEyeTendril",
			size = Vector3.new(0.3, 2.2, 0.3),
			offset = CFrame.new(tendrilX, -1.9, 0.4),
			color = TENDRIL_COLOR,
		})
	end

	local light = Instance.new("PointLight")
	light.Color = toColor3(config.IrisIdleRGB)
	light.Brightness = 1.4
	light.Range = 18
	light.Shadows = false
	light.Parent = iris

	ThirdEyeRig._iris = iris
	ThirdEyeRig._light = light

	ThirdEyeRig.setAlerted(false)
	model.Parent = Workspace

	-- Face the way it was pointed, so its first sight cone is not arbitrary.
	-- Yaw convention matches ChamberMonsterServer: CFrame.Angles(0, yaw, 0) looks
	-- along (-sin yaw, 0, -cos yaw).
	local flatLook = Vector3.new(lookDirection.X, 0, lookDirection.Z)
	if flatLook.Magnitude > 1e-4 then
		local yaw = math.atan2(-flatLook.Unit.X, -flatLook.Unit.Z)
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
end

--- The eye's current world position (nil until built).
function ThirdEyeRig.getPosition(): Vector3?
	local root = ThirdEyeRig._root
	if not root or not root.Parent then
		return nil
	end
	return root.Position
end

--- The direction it is looking (its facing gates its sight cone).
function ThirdEyeRig.getLookDirection(): Vector3
	local root = ThirdEyeRig._root
	if not root or not root.Parent then
		return Vector3.new(0, 0, -1)
	end
	return root.CFrame.LookVector
end

--[[
	Moves the eye toward `targetPosition` (a floor position) at SpeedStuds,
	turning toward its travel direction at TurnSpeedDegreesPerSecond and floating
	on a slow bob. Call once per frame while the hunt runs.

	@return the flat distance that was left to the target before this step, so the
	        caller can pick its own arrival tolerance (waypoint vs room)
]]
function ThirdEyeRig.stepTowards(targetPosition: Vector3, deltaSeconds: number): number
	local root = ThirdEyeRig._root
	if not root or not root.Parent then
		return math.huge
	end

	local config = GameConfig.ThirdEye
	ThirdEyeRig._bobClock += deltaSeconds

	local bobOffset = if config.BobSeconds > 0
		then math.sin(ThirdEyeRig._bobClock * (math.pi * 2) / config.BobSeconds) * config.BobStuds
		else 0
	local desiredY = targetPosition.Y + config.HoverHeightStuds + bobOffset

	local position = root.Position
	local toTarget = Vector3.new(targetPosition.X - position.X, 0, targetPosition.Z - position.Z)
	local flatDistance = toTarget.Magnitude

	local nextPosition: Vector3
	if flatDistance <= 1e-3 then
		nextPosition = Vector3.new(position.X, desiredY, position.Z)
	else
		local step = math.min(flatDistance, config.SpeedStuds * deltaSeconds)
		local direction = toTarget.Unit
		nextPosition = Vector3.new(
			position.X + direction.X * step,
			desiredY,
			position.Z + direction.Z * step
		)
	end

	-- Turn toward travel, so what it can see follows where it is going.
	local look = root.CFrame.LookVector
	local currentYaw = math.atan2(-look.X, -look.Z)
	local desiredYaw = currentYaw
	if flatDistance > 1e-3 then
		desiredYaw = math.atan2(-toTarget.Unit.X, -toTarget.Unit.Z)
	end
	local maxTurn = math.rad(config.TurnSpeedDegreesPerSecond) * deltaSeconds
	local yawDelta = math.atan2(math.sin(desiredYaw - currentYaw), math.cos(desiredYaw - currentYaw))
	local yaw = currentYaw + math.clamp(yawDelta, -maxTurn, maxTurn)
	root.CFrame = CFrame.new(nextPosition) * CFrame.Angles(0, yaw, 0)

	return flatDistance
end

--- Iris tell: amber while searching, red the instant it has someone.
function ThirdEyeRig.setAlerted(isAlerted: boolean)
	local iris = ThirdEyeRig._iris
	local light = ThirdEyeRig._light
	if not iris or not light then
		return
	end

	local config = GameConfig.ThirdEye
	local color = if isAlerted then toColor3(config.IrisAlertRGB) else toColor3(config.IrisIdleRGB)
	iris.Color = color
	light.Color = color
	light.Brightness = if isAlerted then 2.6 else 1.4
end

--- Removes the eye entirely (hunt over / chamber teardown).
function ThirdEyeRig.destroy()
	local model = ThirdEyeRig._model
	if model then
		model:Destroy()
	end
	ThirdEyeRig._model = nil
	ThirdEyeRig._root = nil
	ThirdEyeRig._iris = nil
	ThirdEyeRig._light = nil
	ThirdEyeRig._bobClock = 0
end

return ThirdEyeRig
