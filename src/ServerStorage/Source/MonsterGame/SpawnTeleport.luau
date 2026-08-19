--!strict

--[[
	Moves characters between the lobby, the chambers, and the arena.

	Why this exists instead of a bare `character:PivotTo(...)`: every
	destination is built on the server in the same frame the characters are
	moved into it (GameLoopServer's chamber arc calls ChamberServer.prepare and
	then moves everyone, with no yield between them), and the place runs with
	StreamingEnabled. A client owns its own character's physics, so a character
	dropped ~500 studs away into a region whose parts have not replicated to
	that client yet simulates a fall through the missing floor -- and the server
	accepts the fallen position, because the client is the owner. That is the
	"player drops underground on chamber entry" bug. It gets likelier with each
	extra player, since the whole freshly built chamber is streaming to all of
	them at once.

	Two guards, both needed:

	  1. Ask the server to stream the destination to the client BEFORE the
	     character is moved there (Player:RequestStreamAroundAsync). For a group
	     transition every player is asked at once, and a slow client times out
	     rather than stalling the run.
	  2. Hold server network ownership of the root part across the move, so a
	     client that still has not received the floor cannot simulate the fall
	     at all -- the server, which does have the floor, simulates it instead.
	     Same technique the fling uses (PlayerStateServer.applyHit).

	Guard 1 is the fix; guard 2 is the backstop for whoever times out.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)

local SpawnTeleport = {}

type Move = {
	player: Player,
	character: Model,
	cframe: CFrame,
}

--- Asks the server to stream `position` to every listed player at once, and
--- returns once they have all answered or `SpawnStreamTimeoutSeconds` has
--- expired. A client that never answers is moved anyway: guard 2 covers it,
--- and one bad connection must not hold up the whole run.
local function awaitStreamedAsync(requests: { { player: Player, position: Vector3 } })
	local timeoutSeconds = GameConfig.Player.SpawnStreamTimeoutSeconds
	local pending = #requests

	for _, request in requests do
		task.spawn(function()
			-- Errors on a player who leaves mid-request, and on timeout.
			-- Either way the move still happens.
			pcall(function()
				request.player:RequestStreamAroundAsync(request.position, timeoutSeconds)
			end)
			pending -= 1
		end)
	end

	local deadline = os.clock() + timeoutSeconds
	while pending > 0 and os.clock() < deadline do
		task.wait()
	end
end

--- Asks the server to stream `position` to one player. Yields, bounded by
--- `SpawnStreamTimeoutSeconds`.
---
--- Exposed separately from `place` so a caller that is about to create the
--- character (CharacterSpawner) can prefetch the destination first, rather
--- than leaving a loaded character standing at the default spawn while the
--- request is in flight.
function SpawnTeleport.requestStreamAsync(player: Player, position: Vector3)
	awaitStreamedAsync({ { player = player, position = position } })
end

--- Puts one player's character down at `cframe` with no leftover momentum, and
--- keeps the server simulating it long enough for the destination to arrive on
--- the owning client.
function SpawnTeleport.place(player: Player, cframe: CFrame)
	local character = player.Character
	if character == nil or character.Parent == nil then
		return
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not (rootPart and rootPart:IsA("BasePart")) then
		return
	end

	-- Ownership is taken before the pivot on purpose: taking it afterwards
	-- leaves a frame in which the client is still the simulator at the new
	-- position, which is the whole frame the fall starts in.
	-- IsGrounded (not just Anchored) is the guard SetNetworkOwner requires:
	-- it also covers a character jointed to something anchored, which is how
	-- a Lab Jar and a locker hold their occupant.
	if not rootPart:IsGrounded() then
		rootPart:SetNetworkOwner(nil)
	end

	character:PivotTo(cframe)
	-- Whatever the character was doing in the old area does not follow it into
	-- the new one; a retained downward velocity is exactly what tunnels
	-- through a 2-stud floor slab.
	rootPart.AssemblyLinearVelocity = Vector3.zero
	rootPart.AssemblyAngularVelocity = Vector3.zero

	task.delay(GameConfig.Player.SpawnServerOwnershipSeconds, function()
		-- Anchored or grounded means something else has taken the character
		-- over since (a Lab Jar, or a locker occupant); leave it to them.
		if rootPart.Parent ~= nil and not rootPart.Anchored and not rootPart:IsGrounded() then
			rootPart:SetNetworkOwnershipAuto()
		end
	end)
end

--- Moves every loaded character onto the given area's next spawn pad. Yields
--- until the destination has streamed to the clients (bounded by
--- `SpawnStreamTimeoutSeconds`).
function SpawnTeleport.moveAllAsync(getNextSpawnCFrame: () -> CFrame)
	-- Pads are handed out before anything yields, so which player gets which
	-- pad stays the plain round-robin order and cannot interleave with a
	-- respawn drawing from the same rotation mid-wait.
	local moves: { Move } = {}
	local requests: { { player: Player, position: Vector3 } } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			local cframe = getNextSpawnCFrame()
			table.insert(moves, { player = player, character = character, cframe = cframe })
			table.insert(requests, { player = player, position = cframe.Position })
		end
	end
	if #moves == 0 then
		return
	end

	awaitStreamedAsync(requests)

	for _, move in moves do
		-- The wait yields, so a player may have respawned into a different
		-- character since this move was planned; that respawn does its own
		-- placing through CharacterSpawner.
		if move.player.Character == move.character then
			SpawnTeleport.place(move.player, move.cframe)
		end
	end
end

return SpawnTeleport
