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

		-- Area transitions (lobby <-> chamber <-> arena). Every destination is
		-- built on the server in the same frame the characters are moved into it,
		-- and the place runs with StreamingEnabled. A client owns its own
		-- character's physics, so it can arrive before the floor has replicated
		-- to it and simulate a fall through the void. Both knobs close that
		-- window; see ServerStorage/Source/MonsterGame/SpawnTeleport.
		SpawnStreamTimeoutSeconds = 3, -- longest wait for a client to stream the destination before moving it anyway; safe 1-5
		SpawnServerOwnershipSeconds = 1, -- server keeps simulating the character this long after a move, so a client still missing the floor cannot fall through it; safe 0.5-3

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
		FootprintStuds = 300, -- square chamber footprint; safe 160–400
		CellStuds = 4, -- grid resolution; all geometry snaps to this
		LeafMinCells = 15, -- BSP leaf lower bound (60 studs); safe 10–20
		LeafMaxCells = 24, -- BSP leaf upper bound (96 studs); safe 16–30
		MinRoomCells = 8, -- smallest room dimension (32 studs)
		-- Solid gutter kept between a room and its BSP leaf border. Two rooms in
		-- neighboring leaves are therefore 2x this apart, which is exactly the
		-- length of the corridor that links them: 3 cells = 24 studs of hallway.
		-- Raising it lengthens every corridor and shrinks every room (leaves are
		-- fixed), so keep LeafMinCells - 2 * this above MinRoomCells.
		RoomPaddingCells = 3, -- safe 1–3 at LeafMinCells 15
		CorridorCells = 2, -- corridor width in cells (8 studs); safe 2–3
		ExtraLoopConnections = 3, -- extra corridors beyond the spanning tree; safe 0–5
		HallCount = 2, -- largest rooms promoted to tall open halls; safe 0–3
		WallHeightStuds = 14, -- room/corridor interior height; safe 10–20
		HallHeightStuds = 24, -- hall interior height; safe 16–32
		RelayCount = 5, -- relays to press before the exit unlocks; safe 3–8 (< room count)
		-- Hiding lockers, recessed into room walls (design/gdd/chamber-lockers.md).
		-- Spread away from each other AND from the relays, so a locker is
		-- refuge between objectives rather than cover on top of one. Rooms
		-- only: a corridor is 2 cells wide and the monster's torso is 7 studs.
		-- A chamber short on rooms simply gets fewer.
		LockerCount = 7, -- safe 4–10 (0 disables hiding entirely)
		DoorOpenSeconds = 6, -- full interior door slide time; safe 3–8
		DoorJamChance = 0.2, -- chance a door jams partway on its first open; safe 0–0.5
		DoorJamProgressMin = 0.35, -- earliest jam point as a fraction of the slide
		DoorJamProgressMax = 0.6, -- latest jam point as a fraction of the slide
		MaxRetries = 8, -- seed+1 regeneration attempts before asserting
		CenterZOffsetStuds = -320, -- chamber center sits this far north of the arena center
	},

	Relay = {
		-- Powering a relay is a commitment, not a tap. Grabbing it broadcasts
		-- your position — the monster is called to this exact spot — and then
		-- the relay fights you: a drifting needle you have to hold centred
		-- while it comes (design/gdd/procedural-chamber.md).
		HoldSeconds = 3.5, -- BEST-CASE seconds to power a relay, i.e. perfect centring; every wobble costs more; safe 2–6
		-- The call fires on the FIRST frame of the grab, not on completion, so
		-- the stabilise is the dread window rather than a delay before one.
		-- Letting go loses every bit of progress; it does not recall the monster.
		SummonGraceSeconds = 14, -- how long it hunts the called spot before giving up; must exceed Monster.LoseSightGraceSeconds or it quits mid-walk; safe 8–25
		SummonOncePerRelay = true, -- a failed hold cannot ring the same bell twice (only a call that actually landed counts)
		-- Answering a call is the fastest it ever travels without a mutation.
		-- Tied to Stamina.SprintSpeedStuds on purpose: a sprinting player can
		-- hold distance from an incoming rush but never gain any, so stopping
		-- to hold a second relay — or running the bar dry — is what lets it
		-- arrive. It drops back the instant it actually sees somebody: the rush
		-- closes distance, it does not do the hunting (MonsterSpeedRules).
		RushSpeedStuds = 20, -- safe 13–26 (13 = no rush, 20 = sprint, above 20 = unoutrunnable)

		-- The "you are calling it here" tell. Server-built and replicated, so
		-- none of it costs a remote.
		CallLightRGB = { 255, 96, 40 }, -- relay light + highlight while the call goes out
		CallPulseHz = 3.4, -- alarm pulse rate of the relay light; safe 1–6
		CallBeaconHeightStuds = 11, -- column of light standing over the called relay; safe 6–18
		CallBeaconRadiusStuds = 0.55, -- column thickness; safe 0.25–1.5
		CallRingCount = 3, -- rings travelling outward across the floor at once; safe 1–5
		CallRingPeriodSeconds = 1.15, -- time for one ring to reach full radius; safe 0.6–2
		CallRingMaxRadiusStuds = 22, -- how far a ring travels before it dies; safe 10–40
		CallRingSegments = 12, -- blocks per ring; higher = rounder and costlier on mobile; safe 8–24
		CallRingThicknessStuds = 0.35,
		CallDroneStartSpeed = 0.72, -- drone PlaybackSpeed at hold start, climbing to...
		CallDroneEndSpeed = 1.65, -- ...this as the hold completes; safe 1.2–2.4

		-- The stabilise minigame. The relay does not want to be powered: a
		-- needle drifts across a bar and only the centre band charges it.
		-- Off-centre BLEEDS progress back, so a bad stretch costs you ground —
		-- but the floor is zero, so it can never become unwinnable, only slow.
		-- And slow is the real punishment here: every extra second is a second
		-- pinned in place with something running at you.
		--
		-- The needle is pulled by two things. A wander — a deterministic pair
		-- of out-of-phase sine waves, which reads as a living, unpredictable
		-- shove while staying exactly reproducible for the unit tests. And an
		-- instability proportional to how far off-centre it already is, which
		-- is what makes the centre a balancing act instead of a resting place:
		-- let go and it does not wobble around the middle, it falls away and
		-- parks against a wall.
		Stabilise = {
			GrabSeconds = 0.35, -- prompt hold to take hold of the relay before the needle appears; safe 0.2–0.8
			CentreHalfWidth = 0.18, -- half-width of the charging band, in needle units where the bar spans -1..1; safe 0.08–0.35
			NudgeSpeedPerSecond = 1.35, -- how fast your input drives the needle across the bar; safe 0.8–2.5
			-- WanderAmplitude + Instability MUST stay below NudgeSpeedPerSecond
			-- or the needle can outrun any input from the far end of the bar and
			-- the relay becomes impossible. Unit-tested.
			WanderAmplitude = 0.5, -- peak shove from the wave pair, in needle units/second; safe 0.25–0.8
			-- Should exceed WanderAmplitude, or the wander can hold the needle
			-- off a wall and an abandoned relay never fully settles. Unit-tested.
			Instability = 0.6, -- extra push per unit of offset: 0 = a placid dial, 1 = it lunges for the walls; safe 0.3–0.9
			DriftPrimaryHz = 0.31, -- the slow wander that decides which way it is leaning; safe 0.15–0.6
			DriftSecondaryHz = 0.83, -- faster jitter riding on top of the wander; safe 0.5–1.6
			DriftSecondaryWeight = 0.45, -- how much jitter mixes into the wander; 0 = a lazy sway, 0.8 = twitchy; safe 0–0.8
			-- MUST exceed HoldSeconds, or drifting loses ground faster than
			-- centring gains it and a shaky player can never finish. Unit-tested.
			DecaySecondsToZero = 6, -- seconds fully off-centre to bleed a full bar back to nothing; safe 4–12
		},
	},

	Locker = {
		-- Hiding (design/gdd/chamber-lockers.md, ADR-006). A locker is the only
		-- hard counter to a chase in the chamber, so it only works if it was
		-- earned: concealment fails if the monster saw you get in, or if you
		-- hid inside the area it is already searching.
		EnterSeconds = 0.6, -- prompt hold to climb in — a commitment, not a tap; safe 0.3–1.5
		PromptDistance = 8, -- prompt activation range, matching the relays
		-- THE balance lever. Investigate hunts the spot where it lost you, and
		-- every occupied locker this close to that spot is opened when it
		-- arrives. Raise it and panic-hiding stops working at all; lower it and
		-- diving into the nearest cabinet becomes the answer to every chase.
		-- The intended counterplay is "break sight, THEN gain distance", so
		-- this wants to be comfortably longer than a room is wide.
		SearchRadiusStuds = 20, -- safe 8–40
		-- Once a hide is compromised the monster is kept coming by re-luring it
		-- every tick, so a locker it saw you enter from across the chamber does
		-- not get forgotten mid-walk. Must exceed Monster.LoseSightGraceSeconds.
		HuntGraceSeconds = 20, -- safe 12–30
		ArriveRadiusStuds = 9, -- how close it must get before it starts working the door; safe 6–14
		RattleSeconds = 2, -- the door shakes this long before the rip-out: your window to bail; safe 1–4
		-- Geometry. The locker fills one carved grid cell (Chamber.CellStuds),
		-- so DepthStuds must stay under it or the model pokes through the wall.
		WidthStuds = 3.4,
		HeightStuds = 8,
		DepthStuds = 3.2,
		SlitHeightStuds = 0.35, -- the vent slit you see out through; safe 0.2–0.8
		RattleShakeStuds = 0.18, -- door travel per shake while it works at it; safe 0.05–0.4
		RattleShakeHz = 9, -- shake rate; safe 4–16
		-- The hiding player's camera sits here, behind the door, looking out.
		CameraHeightStuds = 4.6,
		CameraShakeStuds = 0.25, -- camera jolt during the rattle; safe 0–0.6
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
		-- Ceiling slabs longer than this get more than one fixture, evenly spread
		-- along their long axis, so a 60-stud corridor is a chain of pools rather
		-- than one lit patch with black at both ends. Lower = brighter, denser.
		LampSpacingStuds = 28, -- safe 20–48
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

	AlertEye = {
		-- The "it has seen you" tell (AlertEyeClient): an eye floating over the
		-- head of every player the monster can currently see, and over the
		-- players it is searching for after losing them. Driven entirely by
		-- Attribute.MonsterAlert, which the server publishes per character.
		HeightStuds = 3.1, -- how far above the head the eye floats; safe 2–4.5
		WidthStuds = 2.4, -- billboard width in studs; safe 1.6–3.5
		HeightScale = 0.62, -- billboard height as a fraction of its width; safe 0.5–0.8
		MaxDistanceStuds = 140, -- beyond this it is not drawn at all; safe 60–250
		FadeSeconds = 0.18, -- fade in/out time; keep short — the spot itself is instant; safe 0.05–0.4
		ChaseIrisRGB = { 255, 45, 45 }, -- seen right now: alarm red
		SearchIrisRGB = { 255, 176, 48 }, -- being searched for: amber, it lost you
		ScleraRGB = { 244, 240, 236 },
		PupilRGB = { 12, 10, 12 },
		OutlineRGB = { 8, 7, 9 }, -- keeps the eye readable against a lit wall
		SearchOpenFraction = 0.42, -- how far the eye narrows while searching; safe 0.25–0.7
		SearchAlpha = 0.45, -- how much it dims while searching (0 = solid, 1 = gone); safe 0.2–0.7
		PulseScale = 1.14, -- peak size of the chase pulse; safe 1–1.3 (1 = no pulse)
		PulseSeconds = 0.9, -- one full pulse cycle; safe 0.4–2
	},

	Monster = {
		-- Chamber hunt (design/gdd/monster-in-chamber.md, ADR-004).
		WakeCountdownSeconds = 5, -- dread beat between assembly and the hunt; safe 3–10
		WalkSpeedStuds = 13, -- base chase speed; between Stamina.WalkSpeedStuds and SprintSpeedStuds so walkers lose ground and sprinters escape; safe 8-14
		TurnSpeedDegreesPerSecond = 540, -- heading lerp rate (visual smoothness); safe 240–720
		RepathSeconds = 0.5, -- BFS repath interval; safe 0.25–1
		ContactRadiusStuds = 5, -- body-contact hit reach; safe 4–7
		DoorOpenRadiusStuds = 8, -- closed doors slide open inside this radius; safe 6–12

		-- Perception (MonsterSenses). The monster only chases what it can
		-- actually perceive: grid line of sight plus either the forward cone or
		-- the close-range "felt you" radius. Wider cone / longer range = less
		-- room to flank it.
		SightRangeStuds = 55, -- how far it can see down a clear line; safe 30–80
		SightConeDegrees = 100, -- TOTAL forward cone (±50° off its facing); safe 70–160
		ProximitySenseRadiusStuds = 9, -- felt regardless of facing; safe 6–14 (keep above ContactRadiusStuds)
		LoseSightGraceSeconds = 4, -- pursues the last known position this long after losing sight; safe 2–8

		-- Patrol (no one sensed): a circuit of the rooms whose relay is still
		-- unpressed, so its territory shrinks onto what players still need.
		PatrolSpeedMultiplier = 0.72, -- slower than the chase, so patrol reads as searching; safe 0.5–1
		PatrolArriveRadiusStuds = 6, -- counts as "reached" the patrol room / last known position; safe 4–10
		PatrolPauseSeconds = 1.2, -- scan-in-place beat on arriving at a patrol room; safe 0–3
		PatrolScanDegreesPerSecond = 70, -- how fast it turns while scanning (facing gates sight); safe 30–140
		LaserSightRangeStuds = 44, -- line-of-sight gate for the laser; safe 24–60
		LaserCooldownSeconds = 7, -- safe 5–12
		RocketSpeedMultiplier = 1.2, -- with Rocket Legs installed (13 x 1.2 = 15.6, still under a 20 sprint); safe 1.1-1.45
		DashMinRangeStuds = 20, -- minimum clear line before dashing; safe 12–40
		DashCooldownSeconds = 8, -- safe 6–14
		BombIntervalSeconds = 6, -- bomb drop cadence while hunting; safe 4–12
		TarRangeStuds = 40, -- how far it will spit tar down a clear line; safe 24–60
		TarIntervalSeconds = 7, -- tar drop cadence while hunting; safe 5–14
		ScreamCooldownSeconds = 12, -- Iron Lung: shortest gap between screams, so chase yo-yo cannot spam it; safe 8–20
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

	TarGlands = {
		-- Attack: floor patches that cost no Integrity but take your sprint
		-- (design/gdd/monster-mutations.md, TarRules). Placement mirrors Bomb
		-- Belly: patches land where players are standing and never follow them.
		DangerStars = 2,
		AnticipationSeconds = 0.5, -- glands swell before the spit; safe 0.3-1
		PatchRadiusStuds = 9, -- how much floor one patch denies; safe 6-14
		PatchLifetimeSeconds = 12, -- how long a patch stays walkable-but-sticky; safe 6-20
		PatchFadeSeconds = 1.5, -- final fade before a patch disappears; safe 0.5-3
		PatchHeightToleranceStuds = 8, -- vertical slack when testing "in the tar"; safe 5-12
		SprintLockLingerSeconds = 2, -- sprint stays locked this long after stepping out; safe 1-4
		SoloPatchCount = 1,
		GroupPatchCount = 2, -- up to two patches with multiple active players
		PatchMinSeparationStuds = 12, -- patches must not merge into one unreadable pool
	},

	IronLung = {
		-- Attack: fired the instant it acquires a target. No Integrity damage —
		-- it takes your breath and your exits instead (IronLungRules).
		DangerStars = 2,
		ScreamRadiusStuds = 60, -- who loses breath; passes through walls on purpose; safe 35-90
		StaminaDrainFraction = 0.5, -- share of the CURRENT bar the scream takes; safe 0.3-0.8
		DoorSlamRadiusStuds = 45, -- open doors this close slam shut; safe 25-70
		DoorSlamPlayerClearanceStuds = 6, -- never slam a door someone is standing in; safe 4-10
		DoorSlamSeconds = 0.35, -- slam travel time (a slide takes Chamber.DoorOpenSeconds); safe 0.2-0.8
	},

	RelayHunger = {
		-- Passive: it can undo your work. Left alone at a relay you already
		-- pressed, it drains the relay back to red (RelayHungerRules).
		-- Guardrails exist so a run always converges: one relay at a time, a
		-- hard cap per chamber, and nothing at all once the exit is open.
		DangerStars = 3,
		DrainSeconds = 8, -- unwatched time at a pressed relay before it flips back; safe 5-15
		DrainRadiusStuds = 10, -- how close it must stand to work on a relay; safe 6-16
		MaxDrainsPerChamber = 2, -- hard cap; the run must still be winnable; safe 1-4
		WarningLightRGB = { 255, 176, 48 }, -- relay light while it is being drained: amber, still savable
	},

	ThirdEye = {
		-- Passive: a detached eye patrols a different unpressed relay room from
		-- the body, and whatever it senses, the body chases (ThirdEyeRig).
		-- It obeys the same grid line of sight as the body, so walls and closed
		-- doors hide you from it identically.
		DangerStars = 3,
		SpeedStuds = 8, -- below Stamina.WalkSpeedStuds (10) so a walking player can still leave it behind; safe 5-12
		HoverHeightStuds = 7, -- flight height above the floor; safe 5-10
		SightRangeStuds = 40, -- shorter than the body's 55; safe 24-60
		SightConeDegrees = 150, -- TOTAL cone: wide, it is nothing but an eye; safe 90-200
		ProximitySenseRadiusStuds = 7, -- felt regardless of facing; safe 5-10
		TurnSpeedDegreesPerSecond = 240, -- heading lerp rate; safe 120-480
		RepathSeconds = 0.75, -- BFS repath interval; safe 0.5-1.5
		ArriveRadiusStuds = 6, -- counts as having reached its patrol room; safe 4-10
		BobStuds = 0.5, -- vertical float amplitude; safe 0-1.5
		BobSeconds = 2.4, -- one full float cycle; safe 1-4
		IrisIdleRGB = { 255, 176, 48 }, -- amber: searching, has not found you
		IrisAlertRGB = { 255, 45, 45 }, -- red: it has you, and the body is coming
	},

	OverclockedLegs = {
		-- Passive: it chases faster than you can sprint, but must stop and vent
		-- (design/gdd/monster-mutations.md, OverclockRules). Speed overrides do
		-- not stack — the highest single override wins, so this beats Rocket
		-- Legs' multiplier rather than multiplying with it.
		DangerStars = 3,
		ChaseSpeedStuds = 25, -- above Stamina.SprintSpeedStuds (20) on purpose; safe 21-30
		VentAfterChaseSeconds = 8, -- seconds of chasing before it must vent; safe 5-14
		VentSeconds = 3, -- frozen, silent-on-attacks vent window; safe 2-5
		BudgetRegenPerSecond = 2, -- chase budget regained per second while not chasing; safe 0.5-4
		VentSteamStuds = 3.4, -- size of the steam puff drawn at each vent stack; safe 2-5
	},

	StaticHide = {
		-- Passive: its hide drinks light, so every flashlight degrades near it
		-- (design/gdd/monster-mutations.md, StaticHideRules). Rendered entirely
		-- client-side in FlashlightClient — costs no remotes.
		DangerStars = 2,
		CorruptRadiusStuds = 25, -- beams start degrading inside this; safe 15-40
		MinRangeFraction = 0.4, -- worst-case beam throw, as a fraction of normal; safe 0.25-0.6
		MinBrightnessFraction = 0.45, -- worst-case bulb brightness; safe 0.2-0.7
		FlickerHz = 9, -- flicker rate while it is not chasing you; safe 4-14
		ChaseFlickerHz = 18, -- strobe rate while it is chasing you; safe 12-30
		BaseDipFraction = 0.35, -- share of the effect that is constant rather than flicker; safe 0.2-0.6
		BlackoutSeverity = 0.9, -- severity at which a chase strobe cuts the bulb entirely; safe 0.75-1 (1 = never)
	},
}

return GameConfig
