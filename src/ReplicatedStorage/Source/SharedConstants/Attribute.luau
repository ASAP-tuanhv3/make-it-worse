--!strict

--[[
	All instance attribute names used by scripts. Reference attributes through this enum
	to avoid typo-prone raw strings. Add entries here for any new attributes your gameplay needs.
--]]

export type EnumType =
	"OwnerId"
	| "ZoneId"
	| "DisplayName"
	| "DescriptionLong"
	| "DescriptionShort"
	| "PurchaseCost"
	| "DeveloperProductId"
	| "CoinBundleSize"
	| "FlashlightOn"
	| "MonsterAlert"
	| "RelayCalling"
	| "LockerState"
-- TODO: Add your gameplay-specific attribute names here.
-- | "MyAttribute"

local Attribute = {
	OwnerId = "OwnerId" :: "OwnerId",
	ZoneId = "ZoneId" :: "ZoneId",
	DisplayName = "DisplayName" :: "DisplayName",
	DescriptionLong = "DescriptionLong" :: "DescriptionLong",
	DescriptionShort = "DescriptionShort" :: "DescriptionShort",
	PurchaseCost = "PurchaseCost" :: "PurchaseCost",
	DeveloperProductId = "DeveloperProductId" :: "DeveloperProductId",
	CoinBundleSize = "CoinBundleSize" :: "CoinBundleSize",
	-- Set on a character by FlashlightServer; every client reads it to show or
	-- hide that player's beam.
	FlashlightOn = "FlashlightOn" :: "FlashlightOn",
	-- Set on a character by ChamberMonsterServer: how the monster currently
	-- regards this player, as a MonsterAlertMode value ("Chase" while it can
	-- see them, "Investigate" while it is searching for them). Absent when the
	-- monster is unaware of them. Every client reads it to show the eye tell.
	MonsterAlert = "MonsterAlert" :: "MonsterAlert",
	-- Set true on a relay's button by ChamberBuilder for as long as somebody is
	-- holding it. Every client reads it to draw the "calling it here" beacon
	-- and floor rings locally, so the whole room can see who rang the bell
	-- without the server animating replicated parts.
	RelayCalling = "RelayCalling" :: "RelayCalling",
	-- Set on a chamber locker's model by ChamberLockerServer as a LockerState
	-- value ("Occupied" while somebody is inside, "Rattling" while the monster
	-- is working the door open). Absent when the locker is empty. Clients read
	-- it to animate the door and, for the occupant, the hiding camera — so
	-- none of the shake costs a remote or a replicated tween.
	LockerState = "LockerState" :: "LockerState",
	-- TODO: Add your gameplay-specific attribute names here.
	-- MyAttribute = "MyAttribute" :: "MyAttribute",
}

return Attribute
