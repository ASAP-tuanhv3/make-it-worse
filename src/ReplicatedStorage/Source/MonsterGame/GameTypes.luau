--!strict

--[[
	Shared type definitions for the game state snapshot the server broadcasts
	to all clients on every meaningful change. The snapshot is the single
	source of truth the client UI renders from.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GamePhase = require(ReplicatedStorage.Source.MonsterGame.GamePhase)
local MutationId = require(ReplicatedStorage.Source.MonsterGame.MutationId)
local HitCause = require(ReplicatedStorage.Source.MonsterGame.HitCause)

export type PlayerStateType = {
	userId: number,
	displayName: string,
	integrity: number,
	isCaptured: boolean,
	capturedByCause: HitCause.EnumType?,
}

export type InstalledMutationType = {
	mutationId: MutationId.EnumType,
	contributorNames: { string },
}

export type VoteOptionType = {
	mutationId: MutationId.EnumType,
	voterUserIds: { number },
}

export type ChamberStateType = {
	chamberIndex: number, -- which chamber of the chain is active (1-based)
	chamberTotal: number,
	relaysPressed: number,
	relayTotal: number,
	exitUnlocked: boolean,
	cleared: boolean,
	wakeAtServerTime: number?, -- countdown target while the monster is waking
	monsterAwake: boolean, -- true once the hunt has begun
}

export type GameSnapshotType = {
	phase: GamePhase.EnumType,
	phaseEndsAtServerTime: number, -- workspace:GetServerTimeNow() timestamp; 0 = untimed phase
	roundIndex: number, -- 1 or 2
	installedMutations: { InstalledMutationType },
	playerStates: { PlayerStateType },
	voteOptions: { VoteOptionType }?, -- present during the Vote phase
	winningMutationId: MutationId.EnumType?, -- present during Assembly
	winnerContributorNames: { string }?, -- present during Assembly
	runCleared: boolean?, -- present during Result
	lastSurvivorName: string?, -- present when a round ended with exactly one active player
	runDurationSeconds: number?, -- present during Result
	totalDangerStars: number?, -- present during Result
	chamber: ChamberStateType?, -- present during the Chamber phase
}

-- Telegraph payloads broadcast when an attack begins. Clients render all
-- telegraph and attack visuals locally for smooth motion; the server only
-- computes hits.
export type LaserTelegraphType = {
	mutationId: MutationId.EnumType,
	origin: Vector3,
	startAngle: number, -- world-space Y-plane angle, radians
	endAngle: number,
	telegraphSeconds: number,
	sweepSeconds: number,
	rangeStuds: number,
	startedAtServerTime: number,
}

export type DashTelegraphType = {
	mutationId: MutationId.EnumType,
	startPosition: Vector3,
	endPosition: Vector3,
	laneWidthStuds: number,
	telegraphSeconds: number,
	dashSeconds: number,
	startedAtServerTime: number,
}

export type BombTelegraphType = {
	mutationId: MutationId.EnumType,
	markerPositions: { Vector3 },
	markerRadiusStuds: number,
	fuseSeconds: number,
	startedAtServerTime: number,
}

-- Iron Lung's scream (RemoteEvents.MonsterScream). Not a telegraph: there is
-- nothing to dodge, so clients react rather than render — each one drains its
-- own stamina bar if its character is inside the radius.
export type ScreamType = {
	mutationId: MutationId.EnumType,
	originPosition: Vector3,
	radiusStuds: number,
	drainFraction: number,
	startedAtServerTime: number,
}

return {}
