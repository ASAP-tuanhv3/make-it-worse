--!strict

--[[
	Player-facing display data for each Mutation: kind, card language, danger
	stars, counterplay line, attachment point, and theme color. The vote cards,
	HUD, assembly callouts, and result screen all read from this single table.

	`kind` decides whether the mutation ever attacks (MutationKind) — the attack
	rotation and the ballot builder both read it, so a new mutation only has to
	declare itself here. Passives have no action to name, so their actionVerb is
	GameString.PassiveVerb.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local MutationKind = require(ReplicatedStorage.Source.MonsterGame.MutationKind)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local GameString = require(ReplicatedStorage.Source.MonsterGame.GameString)

export type InfoType = {
	kind: MutationKind.EnumType,
	displayName: string,
	actionVerb: string,
	counterplayText: string,
	dangerStars: number,
	icon: string,
	color: Color3,
}

local MutationInfo: { [MutationId.EnumType]: InfoType } = {
	[MutationId.LaserEye] = {
		kind = MutationKind.Attack,
		displayName = "LASER EYE",
		actionVerb = "SWEEP",
		counterplayText = "MOVE TO THE SAFE SIDE",
		dangerStars = GameConfig.LaserEye.DangerStars,
		icon = "👁️",
		color = Color3.fromRGB(255, 80, 80),
	},
	[MutationId.RocketLegs] = {
		kind = MutationKind.Attack,
		displayName = "ROCKET LEGS",
		actionVerb = "DASH",
		counterplayText = "GET OUT OF THE LANE",
		dangerStars = GameConfig.RocketLegs.DangerStars,
		icon = "🚀",
		color = Color3.fromRGB(255, 170, 60),
	},
	[MutationId.BombBelly] = {
		kind = MutationKind.Attack,
		displayName = "BOMB BELLY",
		actionVerb = "DROP",
		counterplayText = "LEAVE THE MARKED AREA",
		dangerStars = GameConfig.BombBelly.DangerStars,
		icon = "💣",
		color = Color3.fromRGB(170, 120, 255),
	},
	[MutationId.TarGlands] = {
		kind = MutationKind.Attack,
		displayName = "TAR GLANDS",
		actionVerb = "SPIT",
		counterplayText = "WALK AROUND THE TAR",
		dangerStars = GameConfig.TarGlands.DangerStars,
		icon = "🕳️",
		color = Color3.fromRGB(90, 96, 110),
	},
	[MutationId.IronLung] = {
		kind = MutationKind.Attack,
		displayName = "IRON LUNG",
		actionVerb = "SCREAM",
		counterplayText = "SPEND YOUR SPRINT BEFORE IT SCREAMS",
		dangerStars = GameConfig.IronLung.DangerStars,
		icon = "🗣️",
		color = Color3.fromRGB(240, 130, 90),
	},
	[MutationId.OverclockedLegs] = {
		kind = MutationKind.Passive,
		displayName = "OVERCLOCKED LEGS",
		actionVerb = GameString.PassiveVerb,
		counterplayText = "YOU CANNOT OUTRUN IT — OUTLAST IT",
		dangerStars = GameConfig.OverclockedLegs.DangerStars,
		icon = "⚙️",
		color = Color3.fromRGB(120, 240, 200),
	},
	[MutationId.StaticHide] = {
		kind = MutationKind.Passive,
		displayName = "STATIC HIDE",
		actionVerb = GameString.PassiveVerb,
		counterplayText = "YOUR TORCH DIES NEAR IT",
		dangerStars = GameConfig.StaticHide.DangerStars,
		icon = "📺",
		color = Color3.fromRGB(150, 160, 185),
	},
	[MutationId.RelayHunger] = {
		kind = MutationKind.Passive,
		displayName = "RELAY HUNGER",
		actionVerb = GameString.PassiveVerb,
		counterplayText = "DON'T LEAVE A RELAY BEHIND",
		dangerStars = GameConfig.RelayHunger.DangerStars,
		icon = "🔌",
		color = Color3.fromRGB(255, 176, 48),
	},
	[MutationId.ThirdEye] = {
		kind = MutationKind.Passive,
		displayName = "THIRD EYE",
		actionVerb = GameString.PassiveVerb,
		counterplayText = "THE EYE IS WHERE IT ISN'T",
		dangerStars = GameConfig.ThirdEye.DangerStars,
		icon = "👁",
		color = Color3.fromRGB(255, 210, 120),
	},
}

return MutationInfo
