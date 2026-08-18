--!strict

--[[
	Pure lobby ready-up rules for BUILD A MONSTER... THEN RUN!

	The run starts when the number of ready players reaches
	min(minPlayers, players in server) — a full server needs the configured
	minimum, while a solo tester can start alone. The requirement never
	drops below one so an empty lobby can never auto-start.

	Pure functions only (no services, no state) so the rules stay unit-testable.
--]]

local LobbyRules = {}

--- How many ready players are required before the run may start.
function LobbyRules.getRequiredReadyCount(minPlayers: number, playerCount: number): number
	return math.max(1, math.min(minPlayers, playerCount))
end

--- Whether the run may start right now.
function LobbyRules.isStartAllowed(readyCount: number, playerCount: number, minPlayers: number): boolean
	if playerCount < 1 then
		return false
	end
	return readyCount >= LobbyRules.getRequiredReadyCount(minPlayers, playerCount)
end

return LobbyRules
