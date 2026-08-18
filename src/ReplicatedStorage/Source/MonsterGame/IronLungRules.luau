--!strict

--[[
	Iron Lung's scream (design/gdd/monster-mutations.md).

	The moment it acquires a target it screams. No Integrity comes off — it
	takes your breath and your exits instead:

	  - every player within ScreamRadiusStuds loses StaminaDrainFraction of
	    whatever is left in their bar (walls do not stop a scream);
	  - every open or part-open door within DoorSlamRadiusStuds slams shut,
	    except any door a player is standing in, which is left alone so the
	    scream can never crush or trap someone in a doorway.

	Pure decision helpers, free of Roblox instance dependencies so they are
	unit-testable. The server applies the door half (ChamberMonsterServer +
	ChamberBuilder.slamDoor) and each client applies the breath half to its own
	bar (StaminaClient), matching how stamina is simulated everywhere else.
	All tuning lives in GameConfig.IronLung.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local IronLungRules = {}

local function flatDistance(from: Vector3, to: Vector3): number
	return Vector3.new(from.X - to.X, 0, from.Z - to.Z).Magnitude
end

--[[
	Is this player close enough to hear it and lose their breath? Walls do not
	stop a scream, so this is distance only — no line of sight.

	`radiusStuds` rides the scream remote for the same reason `drainFraction`
	does: the server owns the tuning even though the client applies the effect.
]]
function IronLungRules.isWithinScream(playerPosition: Vector3, screamPosition: Vector3, radiusStuds: number): boolean
	return flatDistance(playerPosition, screamPosition) <= radiusStuds
end

--[[
	What a bar of `stamina` drops to when the scream lands.

	`drainFraction` rides the scream remote rather than being read from config
	here, so the server stays the authority on how hard a scream bites even
	though each client applies it to its own bar.
]]
function IronLungRules.getDrainedStamina(stamina: number, drainFraction: number): number
	local remainingFraction = 1 - math.clamp(drainFraction, 0, 1)
	return math.max(0, stamina * remainingFraction)
end

--[[
	Should this door slam?

	@param doorPosition -- the door part's world position
	@param screamPosition -- the monster's world position
	@param isClosed -- the door is already fully shut (nothing to slam)
	@param playerPositions -- every active player's world position
]]
function IronLungRules.shouldSlamDoor(
	doorPosition: Vector3,
	screamPosition: Vector3,
	isClosed: boolean,
	playerPositions: { Vector3 }
): boolean
	if isClosed then
		return false
	end
	if flatDistance(doorPosition, screamPosition) > GameConfig.IronLung.DoorSlamRadiusStuds then
		return false
	end

	-- Someone is in the doorway: leave it open rather than shutting a player
	-- into (or out of) a room through the part they are standing in.
	for _, playerPosition in playerPositions do
		if flatDistance(playerPosition, doorPosition) <= GameConfig.IronLung.DoorSlamPlayerClearanceStuds then
			return false
		end
	end
	return true
end

return IronLungRules
