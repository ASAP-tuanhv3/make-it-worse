--!strict

--[[
	Tar Glands' sprint lock (design/gdd/monster-mutations.md).

	Tar costs no Integrity. What it takes is your sprint: while a player stands
	in a patch they cannot sprint at all, and the lock lingers
	SprintLockLingerSeconds after they step out, so charging straight through a
	pool is worse than walking around it.

	Two pure pieces, both free of Roblox instance dependencies so they can be
	unit-tested headlessly:

	  - isInsidePatch: flat-radius test with a vertical tolerance, so a patch
	    only grabs the players actually standing on that floor.
	  - step: one frame of the lingering lock. Standing in tar refreshes the
	    full linger window; stepping out counts it down.

	Evaluated on each client for its own character (StaminaClient) — stamina is
	already simulated client-side, and the patches are replicated Instances, so
	nothing about tar needs a remote. All tuning lives in GameConfig.TarGlands.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

-- A frame this long is a hitch, not gameplay: never let one clear the lock
local MAX_STEP_SECONDS = 0.25

export type StateType = {
	lockRemaining: number, -- seconds of sprint lock left (0 = free to sprint)
}

local TarRules = {}

--- Fresh state: no tar, no lock.
function TarRules.newState(): StateType
	return {
		lockRemaining = 0,
	}
end

--[[
	Is this position standing in a given tar patch?

	@param position -- the character's world position
	@param patchPosition -- the patch's world center
	@param patchRadiusStuds -- the patch's radius
]]
function TarRules.isInsidePatch(position: Vector3, patchPosition: Vector3, patchRadiusStuds: number): boolean
	if math.abs(position.Y - patchPosition.Y) > GameConfig.TarGlands.PatchHeightToleranceStuds then
		return false
	end
	local offset = Vector3.new(position.X - patchPosition.X, 0, position.Z - patchPosition.Z)
	return offset.Magnitude <= patchRadiusStuds
end

--[[
	Advances the lock by one frame. Never mutates `state`.

	@param state -- previous lock state
	@param deltaSeconds -- frame time; clamped to MAX_STEP_SECONDS
	@param isStandingInTar -- inside any patch this frame
	@return the new lock state
]]
function TarRules.step(state: StateType, deltaSeconds: number, isStandingInTar: boolean): StateType
	if isStandingInTar then
		-- In the pool: the lock is held at full, so it never ticks down while
		-- a player is still wading.
		return {
			lockRemaining = GameConfig.TarGlands.SprintLockLingerSeconds,
		}
	end

	local delta = math.clamp(deltaSeconds, 0, MAX_STEP_SECONDS)
	return {
		lockRemaining = math.max(0, state.lockRemaining - delta),
	}
end

--- True while sprint must be refused.
function TarRules.isSprintLocked(state: StateType): boolean
	return state.lockRemaining > 0
end

return TarRules
