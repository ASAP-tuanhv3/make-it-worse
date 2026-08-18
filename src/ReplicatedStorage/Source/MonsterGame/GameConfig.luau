--!strict

--[[
	Every tuning knob for the BUILD A MONSTER... THEN RUN! prototype in one place.
	All timings are seconds, all distances are studs, all angles are degrees.

	Values follow the design brief's starting points. Adjust only to preserve
	readability and pacing — Danger must never turn a hit into a one-shot.
--]]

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
