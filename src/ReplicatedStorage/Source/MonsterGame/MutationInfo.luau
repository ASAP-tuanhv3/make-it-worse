--!strict

--[[
	Player-facing display data for each Mutation: card language, danger stars,
	counterplay line, attachment point, and theme color. The vote cards, HUD,
	assembly callouts, and result screen all read from this single table.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

export type InfoType = {
	displayName: string,
	actionVerb: string,
	counterplayText: string,
	dangerStars: number,
	icon: string,
	color: Color3,
}

local MutationInfo: { [MutationId.EnumType]: InfoType } = {
	[MutationId.LaserEye] = {
		displayName = "LASER EYE",
		actionVerb = "SWEEP",
		counterplayText = "MOVE TO THE SAFE SIDE",
		dangerStars = GameConfig.LaserEye.DangerStars,
		icon = "👁️",
		color = Color3.fromRGB(255, 80, 80),
	},
	[MutationId.RocketLegs] = {
		displayName = "ROCKET LEGS",
		actionVerb = "DASH",
		counterplayText = "GET OUT OF THE LANE",
		dangerStars = GameConfig.RocketLegs.DangerStars,
		icon = "🚀",
		color = Color3.fromRGB(255, 170, 60),
	},
	[MutationId.BombBelly] = {
		displayName = "BOMB BELLY",
		actionVerb = "DROP",
		counterplayText = "LEAVE THE MARKED AREA",
		dangerStars = GameConfig.BombBelly.DangerStars,
		icon = "💣",
		color = Color3.fromRGB(170, 120, 255),
	},
}

return MutationInfo
