--!strict

--[[
	Tar Glands' floor patches (design/gdd/monster-mutations.md).

	The server owns the patches: it spawns them where players were standing when
	the glands fired, fades them out after PatchLifetimeSeconds, and clears the
	lot when a chamber ends. They are ordinary replicated Parts in a named
	Workspace folder (ArenaObjectName.TarPatchFolder), which is the whole
	replication design: each client reads the folder and tests its own character
	against it (TarRules, StaminaClient), so the sprint lock costs no remotes and
	stays consistent with stamina being simulated client-side.

	Patches never damage and never move. They are non-collidable and sit flat on
	the floor, so they read as a hazard you choose to walk around rather than an
	obstacle that stops you.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local TAR_COLOR = Color3.fromRGB(14, 13, 18)
local TAR_SHEEN_COLOR = Color3.fromRGB(52, 48, 62)
local PATCH_THICKNESS = 0.3
local PATCH_GROW_SECONDS = 0.35
local SHEEN_INSET_STUDS = 2.5 -- how far inside the rim the wet-looking ring sits

local TarPatchServer = {}
TarPatchServer._folder = nil :: Folder?

local function getFolder(): Folder
	local existing = TarPatchServer._folder
	if existing and existing.Parent then
		return existing
	end

	local folder = Instance.new("Folder")
	folder.Name = ArenaObjectName.TarPatchFolder
	folder.Parent = Workspace
	TarPatchServer._folder = folder
	return folder
end

--[[
	Spawns one patch centered on `position` (which should already be at floor
	level). It grows in over PATCH_GROW_SECONDS so the spit reads as landing,
	holds for PatchLifetimeSeconds, then fades and is destroyed.
]]
function TarPatchServer.spawn(position: Vector3)
	local config = GameConfig.TarGlands
	local diameter = config.PatchRadiusStuds * 2

	local patch = Instance.new("Part")
	patch.Name = ArenaObjectName.TarPatch
	patch.Shape = Enum.PartType.Cylinder
	-- A cylinder's height runs along X, so it has to be rolled onto its face.
	patch.Size = Vector3.new(PATCH_THICKNESS, diameter, diameter)
	patch.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	patch.Color = TAR_COLOR
	patch.Material = Enum.Material.Glass
	patch.Reflectance = 0.25 -- wet, so a flashlight finds it before your feet do
	patch.Anchored = true
	patch.CanCollide = false
	patch.CanTouch = false
	patch.CanQuery = false
	patch.CastShadow = false
	patch.Parent = getFolder()

	-- A lighter rim makes the edge legible from inside the pool, which is where
	-- a player needs to see it: it tells them which way is out.
	local sheen = Instance.new("Part")
	sheen.Name = "TarSheen"
	sheen.Shape = Enum.PartType.Cylinder
	sheen.Size = Vector3.new(PATCH_THICKNESS * 0.5, diameter - SHEEN_INSET_STUDS, diameter - SHEEN_INSET_STUDS)
	sheen.CFrame = patch.CFrame + Vector3.new(0, 0.05, 0)
	sheen.Color = TAR_SHEEN_COLOR
	sheen.Material = Enum.Material.Glass
	sheen.Transparency = 0.55
	sheen.Anchored = true
	sheen.CanCollide = false
	sheen.CanTouch = false
	sheen.CanQuery = false
	sheen.CastShadow = false
	sheen.Parent = patch

	-- Grow in from a dot: the position is already final, so the sprint lock is
	-- live from the first frame even while the visual is still spreading.
	local grownSize = patch.Size
	local grownSheenSize = sheen.Size
	patch.Size = Vector3.new(PATCH_THICKNESS, 1, 1)
	sheen.Size = Vector3.new(PATCH_THICKNESS * 0.5, 1, 1)
	local growInfo = TweenInfo.new(PATCH_GROW_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(patch, growInfo, { Size = grownSize }):Play()
	TweenService:Create(sheen, growInfo, { Size = grownSheenSize }):Play()

	task.delay(config.PatchLifetimeSeconds, function()
		if not patch.Parent then
			return
		end
		local fadeInfo = TweenInfo.new(config.PatchFadeSeconds, Enum.EasingStyle.Linear)
		TweenService:Create(patch, fadeInfo, { Transparency = 1 }):Play()
		TweenService:Create(sheen, fadeInfo, { Transparency = 1 }):Play()
		task.delay(config.PatchFadeSeconds, function()
			patch:Destroy()
		end)
	end)
end

--- Every live patch as (position, radius) pairs. Server-side callers only —
--- clients read the folder directly.
function TarPatchServer.getPatchPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	local folder = TarPatchServer._folder
	if not folder or not folder.Parent then
		return positions
	end
	for _, patch in folder:GetChildren() do
		if patch:IsA("BasePart") then
			table.insert(positions, patch.Position)
		end
	end
	return positions
end

--- Removes every patch at once (chamber teardown / hunt over).
function TarPatchServer.clear()
	local folder = TarPatchServer._folder
	if folder then
		folder:Destroy()
		TarPatchServer._folder = nil
	end
end

return TarPatchServer
