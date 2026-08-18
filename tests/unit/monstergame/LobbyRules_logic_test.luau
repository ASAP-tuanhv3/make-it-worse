--!strict
-- Unit tests for the pure lobby ready-up rules: the run starts when the
-- ready count reaches min(MinPlayers, players in server), so a solo tester
-- can still start alone while full servers need the configured minimum.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.LobbyRules)

local MIN_PLAYERS = 2

return function()
	describe("LobbyRules.getRequiredReadyCount", function()
		it("test_lobbyrules_full_server_requires_configured_minimum", function()
			-- Arrange / Act
			local required = LobbyRules.getRequiredReadyCount(MIN_PLAYERS, 4)

			-- Assert
			expect(required).to.equal(2)
		end)

		it("test_lobbyrules_solo_server_requires_one", function()
			-- Arrange / Act
			local required = LobbyRules.getRequiredReadyCount(MIN_PLAYERS, 1)

			-- Assert
			expect(required).to.equal(1)
		end)

		it("test_lobbyrules_empty_server_still_requires_one", function()
			-- Arrange / Act
			local required = LobbyRules.getRequiredReadyCount(MIN_PLAYERS, 0)

			-- Assert: required never drops to 0 — an empty lobby can never auto-start
			expect(required).to.equal(1)
		end)
	end)

	describe("LobbyRules.isStartAllowed", function()
		it("test_lobbyrules_below_minimum_does_not_start", function()
			-- Arrange
			local readyCount = 1

			-- Act
			local allowed = LobbyRules.isStartAllowed(readyCount, 4, MIN_PLAYERS)

			-- Assert
			expect(allowed).to.equal(false)
		end)

		it("test_lobbyrules_at_minimum_starts", function()
			-- Arrange
			local readyCount = 2

			-- Act
			local allowed = LobbyRules.isStartAllowed(readyCount, 4, MIN_PLAYERS)

			-- Assert
			expect(allowed).to.equal(true)
		end)

		it("test_lobbyrules_solo_ready_starts", function()
			-- Arrange
			local readyCount = 1

			-- Act
			local allowed = LobbyRules.isStartAllowed(readyCount, 1, MIN_PLAYERS)

			-- Assert
			expect(allowed).to.equal(true)
		end)

		it("test_lobbyrules_nobody_ready_does_not_start", function()
			-- Arrange
			local readyCount = 0

			-- Act
			local allowed = LobbyRules.isStartAllowed(readyCount, 1, MIN_PLAYERS)

			-- Assert
			expect(allowed).to.equal(false)
		end)

		it("test_lobbyrules_empty_server_does_not_start", function()
			-- Arrange
			local readyCount = 0

			-- Act
			local allowed = LobbyRules.isStartAllowed(readyCount, 0, MIN_PLAYERS)

			-- Assert
			expect(allowed).to.equal(false)
		end)
	end)
end
