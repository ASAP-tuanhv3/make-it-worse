--!strict

--[[
	How fast the monster travels right now
	(design/gdd/monster-in-chamber.md, design/gdd/monster-mutations.md).

	Pure and free of Roblox instance dependencies so the precedence between
	speed sources can be unit-tested headlessly. That precedence is the fragile
	part: "speed sources never stack — the fastest single one wins" is exactly
	the kind of invariant that breaks silently the next time a mutation adds a
	multiplier, and multiplying two of them together produces a monster nobody
	can read.

	Precedence, highest first:
	  1. Venting (Overclocked Legs) — stopped dead. Nothing overrides it.
	  2. Chasing — it has eyes on somebody. Base speed, or Overclocked Legs'
	     chase speed, whichever is greater.
	  3. Rushing a relay call — somebody rang a relay and it is crossing the
	     map to answer. Sprint speed, so a sprinting player holds distance but
	     never gains any. Ends the moment it sees anyone, which is why chasing
	     is checked first: the rush closes distance, it does not do the hunting.
	  4. Anything else — patrolling, or an ordinary lost-sight search. Scaled
	     down by PatrolSpeedMultiplier, because prowling is not charging.

	Rocket Legs' multiplier applies to the base before any of that and is then
	subject to the same max(), so it can raise a speed but never compound one.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

--- Everything about the monster's current state that can affect its speed.
export type InputType = {
	isVenting: boolean, -- Overclocked Legs is mid-vent
	isChasing: boolean, -- alert mode is Chase
	isRushingCall: boolean, -- answering a relay hold (see ChamberMonsterServer.summonTo)
	hasRocketLegs: boolean,
	hasOverclockedLegs: boolean,
}

local MonsterSpeedRules = {}

--[[
	The monster's walk speed in studs/second for this tick.

	@param input -- its current state; see InputType
	@return studs per second, 0 while venting
]]
function MonsterSpeedRules.compute(input: InputType): number
	if input.isVenting then
		return 0 -- Overclocked Legs: stopped dead until it has cooled
	end

	local speed = GameConfig.Monster.WalkSpeedStuds
	if input.hasRocketLegs then
		speed *= GameConfig.Monster.RocketSpeedMultiplier
	end

	if input.isChasing then
		-- Overclocked Legs replaces the Rocket Legs multiplier rather than
		-- compounding with it.
		if input.hasOverclockedLegs then
			speed = math.max(speed, GameConfig.OverclockedLegs.ChaseSpeedStuds)
		end
		return speed
	end

	if input.isRushingCall then
		return math.max(speed, GameConfig.Relay.RushSpeedStuds)
	end

	-- Searching, not hunting: it prowls instead of charging.
	return speed * GameConfig.Monster.PatrolSpeedMultiplier
end

return MonsterSpeedRules
