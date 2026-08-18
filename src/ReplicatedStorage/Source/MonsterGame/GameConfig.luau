--!strict

--[[
	Every tuning knob for the BUILD A MONSTER... THEN RUN! prototype in one place.
	All timings are seconds, all distances are studs, all angles are degrees.

	Values follow the design brief's starting points. Adjust only to preserve
	readability and pacing — Danger must never turn a hit into a one-shot.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)

local GameConfig = {
	Run = {
		UseChamberPrototype = true, -- true: lobby -> procedural chamber (ADR-003); false: original arena vote/survive loop
		IntroSeconds = 2.5, -- "CHOOSE WHAT WILL CHASE YOU" beat before the first vote
		VoteSeconds = 6,
		SoloVoteLockSeconds = 1.25, -- solo player's vote locks in early instead of waiting
		AssemblySeconds = 3, -- part attach + contributor callout + harmless preview
		DebriefSeconds = 4,
		Survival1Seconds = 30,
		Survival2Seconds = 45,
		FirstTelegraphDelaySeconds = 1.5, -- first telegraph must begin within ~4s of the round
		AttackGapSeconds = 2.25, -- recovery window between urgent attacks
		ResultCameraSeconds = 1.2, -- camera travel time into the result framing
	},

	Player = {
		MaxIntegrity = 3,
		HitProtectionSeconds = 1.25, -- protection window after any valid hit
		FallYThreshold = -12, -- below this world Y the player has fallen out of the lab

		-- Knockback on a landed hit: the player is launched away from the hit's
		-- source point (monster body, bomb marker, laser eye, dash lane).
		-- Falling out of the lab has no source point and never flings.
		FlingSpeedStuds = 62, -- horizontal launch speed; safe 30-100
		FlingUpSpeedStuds = 42, -- upward launch speed; safe 20-70
		FlingServerOwnershipSeconds = 0.75, -- server holds physics ownership this long so the client cannot damp the launch; safe 0.4-1.5
		FlingDefaultSpeedMultiplier = 1, -- used by any cause missing from the table below
		FlingSpeedMultiplierByCause = {
			[HitCause.Monster] = 1, -- body contact: solid shove out of its reach
			[HitCause.RocketLegs] = 1.45, -- dash: hardest hit in the game
			[HitCause.BombBelly] = 1.25, -- blast: high pop
			[HitCause.LaserEye] = 0.8, -- beam: light nudge off the sweep line
		} :: { [HitCause.EnumType]: number },
	},

	Stamina = {
		-- Sprint economy. Walking is deliberately slower than the monster
		-- (Monster.WalkSpeedStuds = 13) so sprinting is the only way to break
		-- away, and stamina is what you spend to do it. Rules live in
		-- MonsterGame/StaminaRules.luau.
		MaxStamina = 100,
		WalkSpeedStuds = 10, -- default move speed; below the monster on purpose
		SprintSpeedStuds = 20, -- hold-to-sprint speed; above the Rocket Legs monster (15.6)
		DrainPerSecond = 16, -- 6.25s of sprint from a full bar; safe 10-25
		RegenPerSecond = 25, -- 4s from empty back to full; safe 14-35
		RegenDelaySeconds = 1, -- pause after sprinting before stamina returns; safe 0.5-2
		SprintUnlockFraction = 0.3, -- after running dry, sprint returns at this fraction of max; safe 0.15-0.5
	},

	Lobby = {
		MinPlayers = 2, -- ready players required on a full server; capped at players present
		StartCountdownSeconds = 3, -- billboard countdown once the ready check passes
		SizeStuds = 48,
		WallHeightStuds = 16,
		CenterZOffsetStuds = 220, -- lobby center sits this far south of the arena center
	},

	Chamber = {
		-- Procedural RE2-style chamber (design/gdd/procedural-chamber.md, ADR-003).
		ChamberCount = 3, -- chambers chained per run (fresh layout each); safe 1–5
		EntryBeatSeconds = 1.5, -- beat after teleporting in, before the vote opens; safe 1–3
		FootprintStuds = 240, -- square chamber footprint; safe 160–400
		CellStuds = 4, -- grid resolution; all geometry snaps to this
		LeafMinCells = 12, -- BSP leaf lower bound (48 studs); safe 10–16
		LeafMaxCells = 20, -- BSP leaf upper bound (80 studs); safe 16–30
		MinRoomCells = 8, -- smallest room dimension (32 studs)
		CorridorCells = 2, -- corridor width in cells (8 studs); safe 2–3
		ExtraLoopConnections = 3, -- extra corridors beyond the spanning tree; safe 0–5
		HallCount = 2, -- largest rooms promoted to tall open halls; safe 0–3
		WallHeightStuds = 14, -- room/corridor interior height; safe 10–20
		HallHeightStuds = 24, -- hall interior height; safe 16–32
		RelayCount = 5, -- relays to press before the exit unlocks; safe 3–8 (< room count)
		DoorOpenSeconds = 0.4, -- interior door slide time; safe 0.2–0.8
		MaxRetries = 8, -- seed+1 regeneration attempts before asserting
		CenterZOffsetStuds = -320, -- chamber center sits this far north of the arena center
	},

	Lighting = {
		-- Global horror mood (applied once at server start by HorrorLighting).
		-- The place uses an Atmosphere instance, so distance falloff is tuned
		-- via Density/Decay — classic FogStart/FogEnd are ignored by Roblox
		-- when an Atmosphere exists. LightingStyle "Realistic" + Technology
		-- "Future" are pinned in default.project.json (not scriptable).
		-- Signal colors (relays, exit light, telegraphs) are neon and unaffected.
		ClockTime = 0, -- midnight: no sunlight, lamps carry every room
		AmbientRGB = { 9, 9, 13 }, -- interior ambient floor; safe 6–30 per channel
		OutdoorAmbientRGB = { 5, 5, 8 },
		AtmosphereDensity = 0.45, -- distance murk; safe 0.3–0.6 (higher = shorter sightlines)
		AtmosphereColorRGB = { 31, 31, 41 }, -- haze tint
		AtmosphereDecayRGB = { 13, 13, 20 }, -- far-distance falloff color (near-black)
		AtmosphereHaze = 1.8, -- safe 0–3
		EnvironmentDiffuseScale = 0.1, -- ambient bounce off surfaces; safe 0–0.3 (higher = flatter, brighter rooms)
		-- Ceiling lamps are downward SpotLights (street-light cones), not
		-- room-filling PointLights: a bright pool underneath, dark between.
		LampBrightness = 0.4, -- chamber lamp intensity; safe 0.25–0.8
		LampAngleDegrees = 56, -- cone width in degrees; narrower = tighter pool; safe 35–90
		LampFloorReachStuds = 12, -- cone reach past the floor (range = lamp height + this); safe 6–20
		MonsterGlowRGB = { 255, 60, 60 }, -- dim red aura: you see its light before it
		MonsterGlowRange = 26, -- safe 16–40
		MonsterGlowBrightness = 1.2, -- safe 0.6–2.5
	},

	Flashlight = {
		-- Every survivor carries one (FlashlightClient + FlashlightServer).
		-- The chamber's lamps only light narrow pools; this is how players read
		-- the dark between them. Toggle: F / gamepad Y / HUD button on touch.
		StartsOn = true, -- a fresh character spawns with it lit
		BeamColorRGB = { 255, 244, 214 }, -- bulb white, a touch warm
		BeamBrightness = 2.4, -- safe 1–4
		BeamRangeStuds = 60, -- how far the beam carries; safe 40–90
		BeamAngleDegrees = 40, -- cone width: narrow reads as a torch, wide as a lantern; safe 25–70
		BeamCastsShadows = true, -- walls block the beam (costs a shadow-casting light per player); false = the beam leaks through geometry
		SpillBrightness = 0.3, -- unfocused glow around the holder so their own feet are not black; safe 0–0.6
		SpillRangeStuds = 14, -- safe 8–20
		OffsetStuds = 1.2, -- how far ahead of the head the emitter sits, keeping the holder out of their own beam; safe 0.8–2
	},

	Monster = {
		-- Chamber hunt (design/gdd/monster-in-chamber.md, ADR-004).
		WakeCountdownSeconds = 5, -- dread beat between assembly and the hunt; safe 3–10
		WalkSpeedStuds = 13, -- base chase speed; between Stamina.WalkSpeedStuds and SprintSpeedStuds so walkers lose ground and sprinters escape; safe 8-14
		TurnSpeedDegreesPerSecond = 540, -- heading lerp rate (visual smoothness); safe 240–720
		RepathSeconds = 0.5, -- BFS repath interval; safe 0.25–1
		ContactRadiusStuds = 5, -- body-contact hit reach; safe 4–7
		DoorOpenRadiusStuds = 8, -- closed doors slide open inside this radius; safe 6–12
		LaserSightRangeStuds = 44, -- line-of-sight gate for the laser; safe 24–60
		LaserCooldownSeconds = 7, -- safe 5–12
		RocketSpeedMultiplier = 1.2, -- with Rocket Legs installed (13 x 1.2 = 15.6, still under a 20 sprint); safe 1.1-1.45
		DashMinRangeStuds = 20, -- minimum clear line before dashing; safe 12–40
		DashCooldownSeconds = 8, -- safe 6–14
		BombIntervalSeconds = 6, -- bomb drop cadence while hunting; safe 4–12
	},

	Arena = {
		SizeStuds = 64,
		WallHeightStuds = 14,
		FloorThicknessStuds = 2,
		PerchInsetStuds = 6, -- monster perches sit this far inside each wall
	},

	LaserEye = {
		DangerStars = 1,
		SweepAngleDegrees = 90,
		TelegraphSeconds = 1.4,
		FirstExposureExtraSeconds = 0.6, -- slightly longer telegraph on first exposure
		SweepSeconds = 1.2,
		RangeStuds = 100,
		BeamHitToleranceDegrees = 5,
	},

	RocketLegs = {
		DangerStars = 2,
		LaneWidthStuds = 10,
		TelegraphSeconds = 1.3,
		DashSeconds = 0.7,
		RecoverySeconds = 1.6, -- visible wall-stun moment after the dash
		HitRadiusStuds = 7, -- how close the dashing monster must pass to score a hit
	},

	BombBelly = {
		DangerStars = 2,
		MarkerRadiusStuds = 8,
		FuseSeconds = 1.6,
		SoloMarkerCount = 1,
		GroupMarkerCount = 2, -- up to two markers with multiple active players
		MarkerMinSeparationStuds = 14, -- markers must not overlap into unreadability
	},
}

return GameConfig
