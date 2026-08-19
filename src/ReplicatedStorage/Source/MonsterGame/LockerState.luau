--!strict

--[[
	What a chamber locker is doing (design/gdd/chamber-lockers.md §3.4).

	Published by ChamberLockerServer as Attribute.LockerState on the locker
	model, so every client can animate the door, the rattle, and the occupant's
	camera locally — the same trick Attribute.RelayCalling uses, which keeps the
	server out of per-frame replication.

	Empty    — door shut, prompt live, anybody may climb in
	Occupied — somebody is inside. Whether they are safe is NOT published:
	           a concealed hide and a compromised one look identical from
	           outside, which is the point.
	Rattling — the monster is at the door working it open. RattleSeconds later
	           the occupant is ripped out; until then they can still bail.
--]]

export type EnumType = "Empty" | "Occupied" | "Rattling"

local LockerState = {
	Empty = "Empty" :: "Empty",
	Occupied = "Occupied" :: "Occupied",
	Rattling = "Rattling" :: "Rattling",
}

return LockerState
