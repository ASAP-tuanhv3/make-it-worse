--!strict

--[[
	Names of all RemoteEvents. One RemoteEvent is created per entry at startup.
	Never reference remote names as raw strings — always use this enum.

	To add a new event:
	  1. Add a value to the EnumType union and the table below
	  2. Fire from client: Network.fireServer(RemoteEventName.MyEvent, ...)
	     Fire from server: Network.fireClient(player, RemoteEventName.MyEvent, ...)
	  3. Listen on server: Network.connectEvent(RemoteEventName.MyEvent, handler)
--]]

export type EnumType =
	"PlayerDataLoaded"
	| "PlayerDataUpdated"
	| "PlayerDataSaved"
	| "ResetData"
	| "MonsterGameSnapshot"
	| "CastMutationVote"
	| "RequestPlayAgain"
	| "MutationTelegraph"
	| "MutationHit"
	| "SetFlashlightOn"
	| "MonsterScream"
	| "RequestLeaveLocker"
	| "RelayStabiliseEnded"

local RemoteEventName = {
	PlayerDataLoaded = "PlayerDataLoaded" :: "PlayerDataLoaded",
	PlayerDataUpdated = "PlayerDataUpdated" :: "PlayerDataUpdated",
	PlayerDataSaved = "PlayerDataSaved" :: "PlayerDataSaved",
	ResetData = "ResetData" :: "ResetData",
	MonsterGameSnapshot = "MonsterGameSnapshot" :: "MonsterGameSnapshot", -- server -> all: full game state snapshot
	CastMutationVote = "CastMutationVote" :: "CastMutationVote", -- client -> server: vote (or re-vote) for a mutation
	RequestPlayAgain = "RequestPlayAgain" :: "RequestPlayAgain", -- client -> server: restart the run from the Result screen
	MutationTelegraph = "MutationTelegraph" :: "MutationTelegraph", -- server -> all: an attack telegraph began (clients render it)
	MutationHit = "MutationHit" :: "MutationHit", -- server -> all: a player lost Integrity (userId, cause, remaining)
	SetFlashlightOn = "SetFlashlightOn" :: "SetFlashlightOn", -- client -> server: my flashlight is on/off (server republishes via a character attribute)
	MonsterScream = "MonsterScream" :: "MonsterScream", -- server -> all: Iron Lung screamed (origin, radius, drain) — each client drains its own stamina
	RequestLeaveLocker = "RequestLeaveLocker" :: "RequestLeaveLocker", -- client -> server: get me out of the locker I am hiding in (also the bail-out during a rattle)
	RelayStabiliseEnded = "RelayStabiliseEnded" :: "RelayStabiliseEnded", -- client -> server: my relay stabilise finished (button, didComplete); the server re-checks range and elapsed time before powering anything
}

return RemoteEventName
