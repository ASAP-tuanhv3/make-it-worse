--!strict

--[[
	Pure knockback math for a landed hit. Given where the hit came from and
	where the player is standing, produces the launch velocity applied to the
	player's root part: horizontal, straight away from the source point, plus a
	fixed upward pop — both scaled by the per-cause multiplier in GameConfig.

	Degenerate case: a player standing (near-)exactly on the source point has no
	horizontal direction to be pushed along, so they are launched backwards
	along their own facing instead — never straight up with no travel.

	Kept free of Roblox instance dependencies so it is unit-testable.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)

local MIN_DIRECTION_STUDS = 0.1 -- shorter than this and the offset is treated as degenerate
local FALLBACK_DIRECTION = Vector3.new(1, 0, 0) -- last resort when the facing is degenerate too

local function flatten(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

--[[
	@param cause -- what hit the player; selects the speed multiplier
	@param sourcePosition -- world point the hit came from (Y ignored)
	@param playerPosition -- the player's root part position
	@param playerLookVector -- the player's facing, used only in the degenerate case
	@return the velocity to assign to the player's root assembly
--]]
local function computeFlingVelocity(
	cause: HitCause.EnumType,
	sourcePosition: Vector3,
	playerPosition: Vector3,
	playerLookVector: Vector3
): Vector3
	local config = GameConfig.Player
	local multiplier = config.FlingSpeedMultiplierByCause[cause] or config.FlingDefaultSpeedMultiplier

	local offset = flatten(playerPosition - sourcePosition)
	local direction: Vector3
	if offset.Magnitude >= MIN_DIRECTION_STUDS then
		direction = offset.Unit
	else
		local look = flatten(playerLookVector)
		direction = if look.Magnitude >= MIN_DIRECTION_STUDS then -look.Unit else FALLBACK_DIRECTION
	end

	return direction * (config.FlingSpeedStuds * multiplier)
		+ Vector3.new(0, config.FlingUpSpeedStuds * multiplier, 0)
end

return computeFlingVelocity
