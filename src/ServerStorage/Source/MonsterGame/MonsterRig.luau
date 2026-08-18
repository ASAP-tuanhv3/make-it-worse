--!strict

--[[
	Builds and animates the Core Monster: a big-bodied, readable-faced,
	spooky-goofy greybox creature. Mutation parts are oversized so the
	silhouette visibly changes from gameplay distance:

	  - Laser Eye  -> giant third eye on the HEAD
	  - Rocket Legs -> two huge boosters on the LEGS
	  - Bomb Belly -> warning-striped bomb hatch on the TORSO
	  - Tar Glands -> two swelling sacs low on the TORSO flanks
	  - Iron Lung -> split ribcage with a lit throat sac on the CHEST/NECK
	  - Overclocked Legs -> piston shins plus two venting stacks on the BACK
	  - Static Hide -> light-drinking spine plates over the TORSO and HEAD
	  - Relay Hunger -> a feeding claw and lit intake maw on the TORSO
	  - Third Eye -> an empty socket and stalk on the HEAD; the eye itself is a
	    separate rig (ThirdEyeRig) that detaches when the hunt begins

	The monster is a welded assembly around an anchored, invisible root part.
	All movement is server-side CFrame tweens between authored positions —
	it never chases with pathfinding, per the design brief.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local ArenaObjectName = require(ReplicatedStorage.Source.MonsterGame.ArenaObjectName)
local weldParts = require(ReplicatedStorage.Source.Utility.weldParts)

local BODY_COLOR = Color3.fromRGB(146, 98, 210)
local BELLY_COLOR = Color3.fromRGB(196, 160, 240)
local EYE_WHITE_COLOR = Color3.fromRGB(250, 250, 240)
local PUPIL_COLOR = Color3.fromRGB(25, 25, 35)
local MOUTH_COLOR = Color3.fromRGB(40, 20, 50)
local TOOTH_COLOR = Color3.fromRGB(255, 255, 250)
local HORN_COLOR = Color3.fromRGB(90, 220, 170)
local LASER_EYE_COLOR = Color3.fromRGB(255, 60, 60)
local LASER_CHARGE_COLOR = Color3.fromRGB(255, 210, 210)
local ROCKET_COLOR = Color3.fromRGB(255, 140, 40)
local ROCKET_NOZZLE_COLOR = Color3.fromRGB(60, 60, 70)
local FLAME_COLOR = Color3.fromRGB(255, 190, 60)
local HATCH_COLOR = Color3.fromRGB(70, 70, 80)
local HATCH_STRIPE_COLOR = Color3.fromRGB(255, 210, 60)
local BOMB_COLOR = Color3.fromRGB(255, 90, 90)
local TAR_SAC_COLOR = Color3.fromRGB(34, 32, 40)
local TAR_SAC_SWOLLEN_COLOR = Color3.fromRGB(70, 66, 84)
local RIB_COLOR = Color3.fromRGB(226, 220, 206)
local THROAT_SAC_COLOR = Color3.fromRGB(120, 48, 40)
local THROAT_SAC_FLARE_COLOR = Color3.fromRGB(255, 150, 90)
local PISTON_COLOR = Color3.fromRGB(80, 86, 96)
local PISTON_GLOW_COLOR = Color3.fromRGB(120, 240, 200)
local VENT_STACK_COLOR = Color3.fromRGB(58, 62, 70)
local VENT_STEAM_COLOR = Color3.fromRGB(226, 255, 246)
local STATIC_PLATE_COLOR = Color3.fromRGB(24, 25, 30)
local STATIC_SPINE_COLOR = Color3.fromRGB(38, 40, 48)
local CLAW_COLOR = Color3.fromRGB(206, 198, 180)
local INTAKE_COLOR = Color3.fromRGB(255, 176, 48)
local SOCKET_COLOR = Color3.fromRGB(48, 30, 62)
local STALK_COLOR = Color3.fromRGB(96, 62, 130)

local MonsterRig = {}
MonsterRig._model = nil :: Model?
MonsterRig._root = nil :: Part?
MonsterRig._head = nil :: Part?
MonsterRig._body = nil :: Part?
MonsterRig._legs = {} :: { Part }
MonsterRig._laserIris = nil :: Part?
MonsterRig._laserLight = nil :: PointLight?
MonsterRig._rocketFlames = {} :: { Part }
MonsterRig._hatchDoor = nil :: Part?
MonsterRig._hatchBomb = nil :: Part?
MonsterRig._tarSacs = {} :: { Part }
MonsterRig._throatSac = nil :: Part?
MonsterRig._throatLight = nil :: PointLight?
MonsterRig._ventSteam = {} :: { Part }
MonsterRig._pistonGlows = {} :: { Part }
MonsterRig._mutationParts = {} :: { [string]: { Instance } }
MonsterRig._installedIds = {} :: { MutationId.EnumType }

type MonsterPartProps = {
	name: string,
	size: Vector3,
	offset: CFrame, -- relative to the root (root pivot sits at ground level)
	color: Color3?,
	material: Enum.Material?,
	transparency: number?,
	shape: Enum.PartType?,
}

-- Creates a part positioned relative to the root and welds it into the assembly
local function createMonsterPart(props: MonsterPartProps): Part
	local root = MonsterRig._root
	local model = MonsterRig._model
	assert(root and model, "MonsterRig.build() has not been called")

	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.Color = props.color or BODY_COLOR
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Transparency = props.transparency or 0
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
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

function MonsterRig.build(homeCFrame: CFrame)
	assert(not MonsterRig._model, "MonsterRig.build() has already been called")

	local model = Instance.new("Model")
	model.Name = ArenaObjectName.MonsterModel

	local root = Instance.new("Part")
	root.Name = ArenaObjectName.MonsterRoot
	root.Size = Vector3.new(2, 1, 2)
	root.Transparency = 1
	root.CanCollide = false
	root.CanTouch = false
	root.Anchored = true
	root.CFrame = homeCFrame
	root.Parent = model
	model.PrimaryPart = root

	MonsterRig._model = model
	MonsterRig._root = root

	-- Big central body with a lighter belly area (bomb hatch attaches here)
	MonsterRig._body = createMonsterPart({
		name = "Body",
		size = Vector3.new(7, 6, 5),
		offset = CFrame.new(0, 5, 0),
	})

	-- Dim red aura: in the darkened chambers its glow rounds corners and
	-- bleeds under doors before the monster itself is visible.
	local auraConfig = GameConfig.Lighting
	local aura = Instance.new("PointLight")
	aura.Color = Color3.fromRGB(auraConfig.MonsterGlowRGB[1], auraConfig.MonsterGlowRGB[2], auraConfig.MonsterGlowRGB[3])
	aura.Brightness = auraConfig.MonsterGlowBrightness
	aura.Range = auraConfig.MonsterGlowRange
	aura.Shadows = false
	aura.Parent = MonsterRig._body
	createMonsterPart({
		name = "Belly",
		size = Vector3.new(4.4, 3.6, 0.6),
		offset = CFrame.new(0, 4.3, -2.5),
		color = BELLY_COLOR,
	})

	-- Readable head with big goofy face
	MonsterRig._head = createMonsterPart({
		name = "Head",
		size = Vector3.new(4.6, 4, 4.6),
		offset = CFrame.new(0, 9.6, 0),
	})
	for _, eyeX in { -1.2, 1.2 } do
		createMonsterPart({
			name = "EyeWhite",
			size = Vector3.new(1.4, 1.4, 1.4),
			offset = CFrame.new(eyeX, 10.2, -2.2),
			color = EYE_WHITE_COLOR,
			shape = Enum.PartType.Ball,
		})
		createMonsterPart({
			name = "Pupil",
			size = Vector3.new(0.6, 0.6, 0.6),
			offset = CFrame.new(eyeX, 10.2, -2.8),
			color = PUPIL_COLOR,
			shape = Enum.PartType.Ball,
		})
	end
	createMonsterPart({
		name = "Mouth",
		size = Vector3.new(2.8, 1, 0.4),
		offset = CFrame.new(0, 8.7, -2.35),
		color = MOUTH_COLOR,
	})
	for _, toothX in { -0.9, 0.9 } do
		createMonsterPart({
			name = "Tooth",
			size = Vector3.new(0.5, 0.6, 0.3),
			offset = CFrame.new(toothX, 8.45, -2.4),
			color = TOOTH_COLOR,
		})
	end
	for _, hornX in { -1.6, 1.6 } do
		createMonsterPart({
			name = "Horn",
			size = Vector3.new(0.8, 1.6, 0.8),
			offset = CFrame.new(hornX, 11.9, 0) * CFrame.Angles(0, 0, math.rad(hornX > 0 and -15 or 15)),
			color = HORN_COLOR,
			material = Enum.Material.Neon,
		})
	end

	-- Short default limbs (exaggerated proportions: tiny limbs, huge body)
	for _, armX in { -4, 4 } do
		createMonsterPart({
			name = "Arm",
			size = Vector3.new(1.4, 3.4, 1.4),
			offset = CFrame.new(armX, 5.2, 0) * CFrame.Angles(0, 0, math.rad(armX > 0 and 12 or -12)),
		})
	end
	MonsterRig._legs = {}
	for _, legX in { -1.8, 1.8 } do
		table.insert(
			MonsterRig._legs,
			createMonsterPart({
				name = "Leg",
				size = Vector3.new(1.8, 2.2, 1.8),
				offset = CFrame.new(legX, 1.1, 0),
			})
		)
	end

	model.Parent = Workspace
end

function MonsterRig.getModel(): Model
	local model = MonsterRig._model
	assert(model, "MonsterRig.build() has not been called")
	return model
end

function MonsterRig.getRootPart(): Part
	local root = MonsterRig._root
	assert(root, "MonsterRig.build() has not been called")
	return root
end

function MonsterRig.getPosition(): Vector3
	return MonsterRig.getRootPart().Position
end

-- World position the laser beam visually originates from
function MonsterRig.getEyeOrigin(): Vector3
	return (MonsterRig.getRootPart().CFrame * CFrame.new(0, 12.4, -2)).Position
end

function MonsterRig.getInstalledMutationIds(): { MutationId.EnumType }
	return MonsterRig._installedIds
end

function MonsterRig.attachMutation(mutationId: MutationId.EnumType)
	assert(MonsterRig._mutationParts[mutationId] == nil, "Mutation already attached: " .. mutationId)

	local newParts: { Instance } = {}

	if mutationId == MutationId.LaserEye then
		local socket = createMonsterPart({
			name = "LaserEyeSocket",
			size = Vector3.new(3.6, 3.6, 3.6),
			offset = CFrame.new(0, 12.4, -1),
			color = PUPIL_COLOR,
			shape = Enum.PartType.Ball,
		})
		local eyeball = createMonsterPart({
			name = "LaserEyeBall",
			size = Vector3.new(3, 3, 3),
			offset = CFrame.new(0, 12.4, -1.6),
			color = EYE_WHITE_COLOR,
			shape = Enum.PartType.Ball,
		})
		local iris = createMonsterPart({
			name = "LaserEyeIris",
			size = Vector3.new(1.6, 1.6, 1.6),
			offset = CFrame.new(0, 12.4, -2.6),
			color = LASER_EYE_COLOR,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
		})
		local light = Instance.new("PointLight")
		light.Color = LASER_EYE_COLOR
		light.Range = 0
		light.Brightness = 4
		light.Parent = iris
		MonsterRig._laserIris = iris
		MonsterRig._laserLight = light
		newParts = { socket, eyeball, iris }
	elseif mutationId == MutationId.RocketLegs then
		MonsterRig._rocketFlames = {}
		for _, boosterX in { -3, 3 } do
			local booster = createMonsterPart({
				name = "RocketBooster",
				size = Vector3.new(2.4, 4.6, 2.4),
				offset = CFrame.new(boosterX, 2.3, 0.6),
				color = ROCKET_COLOR,
			})
			local nozzle = createMonsterPart({
				name = "RocketNozzle",
				size = Vector3.new(1.8, 1, 1.8),
				offset = CFrame.new(boosterX, 0.4, 0.6),
				color = ROCKET_NOZZLE_COLOR,
			})
			local fin = createMonsterPart({
				name = "RocketFin",
				size = Vector3.new(0.4, 2.2, 1.8),
				offset = CFrame.new(boosterX + (boosterX > 0 and 1.3 or -1.3), 3, 0.6),
				color = ROCKET_NOZZLE_COLOR,
			})
			local flame = createMonsterPart({
				name = "RocketFlame",
				size = Vector3.new(1.4, 2.6, 1.4),
				offset = CFrame.new(boosterX, -0.9, 0.6),
				color = FLAME_COLOR,
				material = Enum.Material.Neon,
				transparency = 1,
			})
			table.insert(MonsterRig._rocketFlames, flame)
			table.insert(newParts, booster)
			table.insert(newParts, nozzle)
			table.insert(newParts, fin)
			table.insert(newParts, flame)
		end
	elseif mutationId == MutationId.BombBelly then
		local hatchFrame = createMonsterPart({
			name = "BombHatchFrame",
			size = Vector3.new(5, 5, 1.6),
			offset = CFrame.new(0, 4.4, -2.9),
			color = HATCH_COLOR,
		})
		for stripeIndex, stripeY in { 5.9, 2.9 } do
			local stripe = createMonsterPart({
				name = string.format("BombHatchStripe%d", stripeIndex),
				size = Vector3.new(5.2, 0.6, 0.4),
				offset = CFrame.new(0, stripeY, -3.6),
				color = HATCH_STRIPE_COLOR,
			})
			table.insert(newParts, stripe)
		end
		local bomb = createMonsterPart({
			name = "BombInside",
			size = Vector3.new(2.6, 2.6, 2.6),
			offset = CFrame.new(0, 4.4, -3.2),
			color = BOMB_COLOR,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			transparency = 1, -- revealed when the hatch opens
		})
		local hatchDoor = createMonsterPart({
			name = "BombHatchDoor",
			size = Vector3.new(4.2, 4.2, 0.5),
			offset = CFrame.new(0, 4.4, -3.8),
			color = HATCH_COLOR,
			material = Enum.Material.Metal,
		})
		MonsterRig._hatchDoor = hatchDoor
		MonsterRig._hatchBomb = bomb
		table.insert(newParts, hatchFrame)
		table.insert(newParts, bomb)
		table.insert(newParts, hatchDoor)
	elseif mutationId == MutationId.TarGlands then
		-- Low, heavy sacs: the silhouette says "this thing carries something
		-- it can put on the floor", and they visibly swell before a spit.
		MonsterRig._tarSacs = {}
		for _, sideX in { -3.4, 3.4 } do
			local sac = createMonsterPart({
				name = "TarSac",
				size = Vector3.new(3.2, 3.2, 3.2),
				offset = CFrame.new(sideX, 3.2, -0.6),
				color = TAR_SAC_COLOR,
				material = Enum.Material.Glass,
				shape = Enum.PartType.Ball,
			})
			local nozzle = createMonsterPart({
				name = "TarNozzle",
				size = Vector3.new(1, 1.6, 1),
				offset = CFrame.new(sideX, 1.4, -1.4),
				color = TAR_SAC_COLOR,
				material = Enum.Material.Metal,
			})
			table.insert(MonsterRig._tarSacs, sac)
			table.insert(newParts, sac)
			table.insert(newParts, nozzle)
		end
	elseif mutationId == MutationId.IronLung then
		-- A ribcage cracked open around a throat sac that lights when it
		-- screams: the tell is on the chest, where a fleeing player still sees
		-- it over their shoulder.
		local throatSac = createMonsterPart({
			name = "IronLungThroatSac",
			size = Vector3.new(3.4, 3.4, 3.4),
			offset = CFrame.new(0, 8.6, -2.2),
			color = THROAT_SAC_COLOR,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
		})
		local throatLight = Instance.new("PointLight")
		throatLight.Color = THROAT_SAC_FLARE_COLOR
		throatLight.Range = 0
		throatLight.Brightness = 3
		throatLight.Parent = throatSac
		MonsterRig._throatSac = throatSac
		MonsterRig._throatLight = throatLight
		table.insert(newParts, throatSac)

		for ribIndex, ribY in { 7.2, 5.6, 4 } do
			for _, sideX in { -1, 1 } do
				local rib = createMonsterPart({
					name = string.format("IronLungRib%d", ribIndex),
					size = Vector3.new(3.4, 0.7, 1),
					offset = CFrame.new(sideX * (1.8 + ribIndex * 0.25), ribY, -2.4),
					color = RIB_COLOR,
					material = Enum.Material.Slate,
				})
				table.insert(newParts, rib)
			end
		end
	elseif mutationId == MutationId.OverclockedLegs then
		-- Piston shins read as "this thing sprints"; the two stacks behind the
		-- shoulders are where the vent tell fires from, so the silhouette
		-- explains both halves of the mutation from across a room.
		MonsterRig._ventSteam = {}
		MonsterRig._pistonGlows = {}
		for _, sideX in { -2.6, 2.6 } do
			local piston = createMonsterPart({
				name = "OverclockPiston",
				size = Vector3.new(1.8, 5.2, 1.8),
				offset = CFrame.new(sideX, 2.6, 0.9),
				color = PISTON_COLOR,
				material = Enum.Material.Metal,
			})
			local glow = createMonsterPart({
				name = "OverclockPistonGlow",
				size = Vector3.new(2, 0.8, 2),
				offset = CFrame.new(sideX, 3.4, 0.9),
				color = PISTON_GLOW_COLOR,
				material = Enum.Material.Neon,
			})
			local stack = createMonsterPart({
				name = "OverclockVentStack",
				size = Vector3.new(1.5, 4.4, 1.5),
				offset = CFrame.new(sideX * 0.62, 9.4, 2.6),
				color = VENT_STACK_COLOR,
				material = Enum.Material.Metal,
			})
			local steam = createMonsterPart({
				name = "OverclockVentSteam",
				size = Vector3.new(
					GameConfig.OverclockedLegs.VentSteamStuds,
					GameConfig.OverclockedLegs.VentSteamStuds,
					GameConfig.OverclockedLegs.VentSteamStuds
				),
				offset = CFrame.new(sideX * 0.62, 12.4, 2.6),
				color = VENT_STEAM_COLOR,
				material = Enum.Material.Neon,
				shape = Enum.PartType.Ball,
				transparency = 1, -- shown only while venting
			})
			table.insert(MonsterRig._pistonGlows, glow)
			table.insert(MonsterRig._ventSteam, steam)
			table.insert(newParts, piston)
			table.insert(newParts, glow)
			table.insert(newParts, stack)
			table.insert(newParts, steam)
		end
	elseif mutationId == MutationId.StaticHide then
		-- Matte, near-black plates: the point is that light lands on them and
		-- nothing comes back, so the monster reads as a hole in your beam.
		local chestPlate = createMonsterPart({
			name = "StaticHideChestPlate",
			size = Vector3.new(6.6, 5.4, 0.8),
			offset = CFrame.new(0, 5.2, -2.6),
			color = STATIC_PLATE_COLOR,
			material = Enum.Material.Slate,
		})
		local hood = createMonsterPart({
			name = "StaticHideHood",
			size = Vector3.new(5.2, 1.2, 4.4),
			offset = CFrame.new(0, 13.6, 0.4),
			color = STATIC_PLATE_COLOR,
			material = Enum.Material.Slate,
		})
		table.insert(newParts, chestPlate)
		table.insert(newParts, hood)
		for spineIndex, spineY in { 11.4, 9.2, 7 } do
			local spine = createMonsterPart({
				name = string.format("StaticHideSpine%d", spineIndex),
				size = Vector3.new(3.6 - spineIndex * 0.4, 0.7, 2.2),
				offset = CFrame.new(0, spineY, 2.4),
				color = STATIC_SPINE_COLOR,
				material = Enum.Material.Slate,
			})
			table.insert(newParts, spine)
		end
	elseif mutationId == MutationId.RelayHunger then
		-- A long claw and a lit intake: the silhouette has to say "this thing
		-- eats the things you press", or losing a relay reads as a bug.
		local arm = createMonsterPart({
			name = "RelayHungerArm",
			size = Vector3.new(1.2, 1.2, 5.4),
			offset = CFrame.new(3.9, 6.4, -2.4),
			color = HATCH_COLOR,
			material = Enum.Material.Metal,
		})
		table.insert(newParts, arm)
		for _, clawZ in { -4.6, -5.2 } do
			for _, clawY in { 5.6, 7.2 } do
				local claw = createMonsterPart({
					name = "RelayHungerClaw",
					size = Vector3.new(0.5, 1.8, 0.5),
					offset = CFrame.new(3.9, clawY, clawZ) * CFrame.Angles(math.rad(28), 0, 0),
					color = CLAW_COLOR,
					material = Enum.Material.Metal,
				})
				table.insert(newParts, claw)
			end
		end
		local intake = createMonsterPart({
			name = "RelayHungerIntake",
			size = Vector3.new(2.4, 2.4, 0.6),
			offset = CFrame.new(-2.2, 6.4, -2.7),
			color = INTAKE_COLOR,
			material = Enum.Material.Neon,
		})
		table.insert(newParts, intake)
	elseif mutationId == MutationId.ThirdEye then
		-- The socket is EMPTY on purpose: the eye that belongs in it is a
		-- separate rig that flies off on its own (ThirdEyeRig), and the hole is
		-- what tells players it is out there somewhere.
		local socket = createMonsterPart({
			name = "ThirdEyeSocket",
			size = Vector3.new(3.4, 3.4, 3.4),
			offset = CFrame.new(0, 12.6, -0.6),
			color = SOCKET_COLOR,
			shape = Enum.PartType.Ball,
		})
		table.insert(newParts, socket)
		for stalkIndex, stalkX in { -1, 0, 1 } do
			local stalk = createMonsterPart({
				name = string.format("ThirdEyeStalk%d", stalkIndex),
				size = Vector3.new(0.35, 2.4, 0.35),
				offset = CFrame.new(stalkX * 0.9, 14, -0.6) * CFrame.Angles(0, 0, math.rad(stalkX * 14)),
				color = STALK_COLOR,
				material = Enum.Material.Neon,
			})
			table.insert(newParts, stalk)
		end
	end

	MonsterRig._mutationParts[mutationId] = newParts
	table.insert(MonsterRig._installedIds, mutationId)
end

-- Harmless micro-preview of the newly attached part, to build anticipation
function MonsterRig.playPreviewAsync(mutationId: MutationId.EnumType)
	if mutationId == MutationId.LaserEye then
		MonsterRig.setEyeCharge(true)
		task.wait(0.9)
		MonsterRig.setEyeCharge(false)
	elseif mutationId == MutationId.RocketLegs then
		MonsterRig.setRocketFlames(true)
		MonsterRig.setCrouch(true)
		task.wait(0.7)
		MonsterRig.setCrouch(false)
		MonsterRig.setRocketFlames(false)
	elseif mutationId == MutationId.BombBelly then
		MonsterRig.setHatchOpen(true)
		task.wait(0.9)
		MonsterRig.setHatchOpen(false)
	elseif mutationId == MutationId.TarGlands then
		MonsterRig.setTarGlandsSwollen(true)
		task.wait(0.8)
		MonsterRig.setTarGlandsSwollen(false)
	elseif mutationId == MutationId.IronLung then
		MonsterRig.setLungFlare(true)
		task.wait(0.8)
		MonsterRig.setLungFlare(false)
	elseif mutationId == MutationId.OverclockedLegs then
		MonsterRig.setVenting(true)
		task.wait(0.9)
		MonsterRig.setVenting(false)
	elseif
		mutationId == MutationId.StaticHide
		or mutationId == MutationId.RelayHunger
		or mutationId == MutationId.ThirdEye
	then
		-- Nothing to fire: the new parts are the whole tell, and the Third Eye
		-- only detaches once the hunt starts. A crouch-and-rise beat still gives
		-- the assembly callout something to land on.
		MonsterRig.setCrouch(true)
		task.wait(0.6)
		MonsterRig.setCrouch(false)
	end
end

function MonsterRig.setEyeCharge(isCharging: boolean)
	local iris = MonsterRig._laserIris
	local light = MonsterRig._laserLight
	if not iris or not light then
		return
	end

	iris.Color = if isCharging then LASER_CHARGE_COLOR else LASER_EYE_COLOR
	light.Range = if isCharging then 24 else 0
end

function MonsterRig.setRocketFlames(isEnabled: boolean)
	for _, flame in MonsterRig._rocketFlames do
		flame.Transparency = if isEnabled then 0.1 else 1
	end
end

--- Tar Glands' tell: the sacs swell and lighten just before a spit lands.
function MonsterRig.setTarGlandsSwollen(isSwollen: boolean)
	for _, sac in MonsterRig._tarSacs do
		sac.Color = if isSwollen then TAR_SAC_SWOLLEN_COLOR else TAR_SAC_COLOR
		sac.Size = if isSwollen then Vector3.new(4, 4, 4) else Vector3.new(3.2, 3.2, 3.2)
	end
end

--- Iron Lung's tell: the throat sac lights the chest while the scream carries.
function MonsterRig.setLungFlare(isFlaring: boolean)
	local sac = MonsterRig._throatSac
	local light = MonsterRig._throatLight
	if not sac or not light then
		return
	end

	sac.Color = if isFlaring then THROAT_SAC_FLARE_COLOR else THROAT_SAC_COLOR
	light.Range = if isFlaring then 30 else 0
end

--- Overclocked Legs' vent tell: steam at both stacks while it stands and cools.
function MonsterRig.setVenting(isVenting: boolean)
	for _, steam in MonsterRig._ventSteam do
		steam.Transparency = if isVenting then 0.25 else 1
	end
	for _, glow in MonsterRig._pistonGlows do
		-- Dark while venting, lit while it still has sprint left in it.
		glow.Color = if isVenting then PISTON_COLOR else PISTON_GLOW_COLOR
	end
end

function MonsterRig.setHatchOpen(isOpen: boolean)
	local hatchDoor = MonsterRig._hatchDoor
	local bomb = MonsterRig._hatchBomb
	if not hatchDoor or not bomb then
		return
	end

	hatchDoor.Transparency = if isOpen then 0.85 else 0
	bomb.Transparency = if isOpen then 0 else 1
end

function MonsterRig.setCrouch(isCrouched: boolean)
	local root = MonsterRig.getRootPart()
	local offset = if isCrouched then -0.9 else 0.9
	local tween = TweenService:Create(
		root,
		TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = root.CFrame * CFrame.new(0, offset, 0) }
	)
	tween:Play()
end

function MonsterRig.moveToAsync(targetCFrame: CFrame, seconds: number)
	local root = MonsterRig.getRootPart()
	local tween = TweenService:Create(
		root,
		TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
		{ CFrame = targetCFrame }
	)
	tween:Play()
	tween.Completed:Wait()
end

-- Rotates in place to face a world position (kept upright)
function MonsterRig.faceAsync(worldPosition: Vector3, seconds: number)
	local root = MonsterRig.getRootPart()
	local flatTarget = Vector3.new(worldPosition.X, root.Position.Y, worldPosition.Z)
	if (flatTarget - root.Position).Magnitude < 0.01 then
		return
	end
	MonsterRig.moveToAsync(CFrame.lookAt(root.Position, flatTarget), seconds)
end

-- Visible recovery/wall-stun wobble after a dash
function MonsterRig.wobbleAsync(seconds: number)
	local root = MonsterRig.getRootPart()
	local baseCFrame = root.CFrame
	local wobbleCount = 3
	local segmentSeconds = seconds / (wobbleCount * 2)

	for index = 1, wobbleCount do
		local angle = math.rad(10) * (1 - (index - 1) / wobbleCount)
		local side = if index % 2 == 0 then 1 else -1
		local tweenOut = TweenService:Create(
			root,
			TweenInfo.new(segmentSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = baseCFrame * CFrame.Angles(0, 0, angle * side) }
		)
		tweenOut:Play()
		tweenOut.Completed:Wait()
		local tweenBack = TweenService:Create(
			root,
			TweenInfo.new(segmentSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = baseCFrame }
		)
		tweenBack:Play()
		tweenBack.Completed:Wait()
	end
end

-- Removes all installed mutation parts and returns the monster home.
-- Called when a new run starts so the monster is fully reset.
function MonsterRig.reset(homeCFrame: CFrame)
	for _, parts in MonsterRig._mutationParts do
		for _, part in parts do
			part:Destroy()
		end
	end
	MonsterRig._mutationParts = {}
	MonsterRig._installedIds = {}
	MonsterRig._laserIris = nil
	MonsterRig._laserLight = nil
	MonsterRig._rocketFlames = {}
	MonsterRig._hatchDoor = nil
	MonsterRig._hatchBomb = nil
	MonsterRig._tarSacs = {}
	MonsterRig._throatSac = nil
	MonsterRig._throatLight = nil
	MonsterRig._ventSteam = {}
	MonsterRig._pistonGlows = {}

	MonsterRig.getRootPart().CFrame = homeCFrame
end

return MonsterRig
