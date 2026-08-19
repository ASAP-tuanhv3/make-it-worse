--!strict
-- Guards the wiring of the area-transition path (SpawnTeleport), which exists
-- to stop players falling through a chamber floor that has not streamed to
-- their client yet.
--
-- Scope note: the bug this path fixes is a network replication race, so the
-- fix itself can only be proven with two real clients over a real connection
-- (see production/qa/evidence/). What IS checkable headlessly is everything
-- around it: the entry points still resolve, the tuning knobs stay inside
-- their documented safe ranges, and an empty server does not burn spawn pads.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Source.MonsterGame.GameConfig)
local CharacterSpawner = require(ServerStorage.Source.CharacterSpawner)
local SpawnTeleport = require(ServerStorage.Source.MonsterGame.SpawnTeleport)

return function()
	describe("SpawnTeleport", function()
		-- A rename that misses a call site is silent until a player joins and
		-- never spawns, so the names are asserted rather than assumed.
		it("test_exposes_the_movement_entry_points", function()
			expect(SpawnTeleport.moveAllAsync).to.be.a("function")
			expect(SpawnTeleport.requestStreamAsync).to.be.a("function")
			expect(SpawnTeleport.place).to.be.a("function")
		end)

		it("test_character_spawner_entry_points_are_async_named", function()
			expect(CharacterSpawner.startRespawnLoopAsync).to.be.a("function")
			expect(CharacterSpawner.spawnCharacterAsync).to.be.a("function")
			expect(CharacterSpawner.stopRespawnLoop).to.be.a("function")
		end)

		-- Pads are drawn from a 4-slot round robin. Drawing one for a player
		-- who is not there would desync every later player from their pad, so
		-- an empty server must not touch the rotation at all.
		it("test_move_all_async_draws_no_pad_when_nobody_is_loaded", function()
			local draws = 0
			local function getNextSpawnCFrame(): CFrame
				draws += 1
				return CFrame.new()
			end

			SpawnTeleport.moveAllAsync(getNextSpawnCFrame)

			expect(draws).to.equal(0)
		end)
	end)

	describe("SpawnTeleport tuning", function()
		-- Both knobs carry a documented safe range in GameConfig. Outside it
		-- the guard stops guarding: too short a stream wait reopens the race,
		-- and too long a one hangs chamber entry on one bad connection.
		it("test_stream_timeout_is_within_its_safe_range", function()
			local seconds = GameConfig.Player.SpawnStreamTimeoutSeconds
			expect(seconds >= 1).to.equal(true)
			expect(seconds <= 5).to.equal(true)
		end)

		it("test_server_ownership_hold_is_within_its_safe_range", function()
			local seconds = GameConfig.Player.SpawnServerOwnershipSeconds
			expect(seconds >= 0.5).to.equal(true)
			expect(seconds <= 3).to.equal(true)
		end)
	end)
end
