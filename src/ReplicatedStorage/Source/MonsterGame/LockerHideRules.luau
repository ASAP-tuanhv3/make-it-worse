--!strict

--[[
	When hiding in a locker works, and when it does not
	(design/gdd/chamber-lockers.md §3.3, ADR-006).

	A locker is the only hard counter to a chase in the chamber, so it cannot
	be a switch the player flips in front of the monster. There are exactly two
	ways to be found:

	  1. Seen entering — it could perceive you as the door closed. Distance
	     does not save you; it watched you climb in and it is coming.
	  2. Searched out — it is investigating, it has ARRIVED at the point it is
	     hunting, and your locker is inside the sweep around that point.

	Because Investigate's target is the last position it saw you at, clause 2
	is what makes hiding a skill: dive into the first locker after breaking
	sight and you are inside the sweep. The counterplay is to break sight and
	THEN put distance between yourself and the locker you intend to use — a
	rule the player can watch happen and learn, which is the whole reason it is
	derived from Investigate rather than from a hidden per-player memory timer
	(ADR-006 §2).

	Anything else is concealment: the monster walks past close enough to touch
	and does not know.

	Pure and deterministic — no Roblox instances, no server state — so the
	rules are unit-testable headlessly. Evaluated at two moments by
	ChamberLockerServer: once as the door closes, and again on every think tick
	while somebody is inside. All tuning lives in GameConfig.Locker.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local MonsterAlertMode = require(ReplicatedStorage.Source.MonsterGame.MonsterAlertMode)

export type OutcomeType = "Concealed" | "Compromised"

local LockerHideRules = {
	Concealed = "Concealed" :: OutcomeType,
	Compromised = "Compromised" :: OutcomeType,
}

local function flatDistance(a: Vector3, b: Vector3): number
	local offset = a - b
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

--[[
	Whether the player in this locker is still hidden.

	@param isSensedByMonster -- the monster or its Third Eye can perceive this
	       player right now (MonsterSenses.canSense was true for them)
	@param alertMode -- the monster's current MonsterAlertMode
	@param lockerPosition -- world position of the locker
	@param huntedPosition -- the point the monster is investigating, i.e. its
	       last known position for its target; nil when it remembers nothing
	@param isHuntedPositionReached -- it is standing at that point already
	@param searchRadiusStuds -- sweep radius around the hunted point; defaults
	       to GameConfig.Locker.SearchRadiusStuds. 0 disables searching.
]]
function LockerHideRules.resolve(
	isSensedByMonster: boolean,
	alertMode: MonsterAlertMode.EnumType,
	lockerPosition: Vector3,
	huntedPosition: Vector3?,
	isHuntedPositionReached: boolean,
	searchRadiusStuds: number?
): OutcomeType
	-- 1. It watched you get in. Nothing else matters.
	if isSensedByMonster then
		return LockerHideRules.Compromised
	end

	-- 2. It is turning over the spot where it lost you. A chase is busy with
	-- somebody it can actually see, and a patrol has no reason to open
	-- anything, so only Investigate sweeps.
	if alertMode ~= MonsterAlertMode.Investigate or not isHuntedPositionReached or huntedPosition == nil then
		return LockerHideRules.Concealed
	end

	local radius = searchRadiusStuds or GameConfig.Locker.SearchRadiusStuds
	if radius <= 0 then
		return LockerHideRules.Concealed
	end

	-- Flat, like every other distance in the hunt: halls are 24 studs tall and
	-- the monster's root rides above the floor.
	if flatDistance(lockerPosition, huntedPosition) <= radius then
		return LockerHideRules.Compromised
	end

	return LockerHideRules.Concealed
end

return LockerHideRules
