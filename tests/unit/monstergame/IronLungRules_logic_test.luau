--!strict
-- Unit tests for Iron Lung's scream: who loses breath, how much of the bar it
-- takes, and which doors slam — including the rule that a door with a player in
-- it is always left alone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local IronLungRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.IronLungRules)

local CONFIG = GameConfig.IronLung
local SCREAM_ORIGIN = Vector3.new(0, 5, 0)

return function()
    describe("IronLungRules.isWithinScream", function()
        it("test_ironlungrules_close_player_is_within_scream", function()
            -- Arrange: a few studs away
            local nearby = SCREAM_ORIGIN + Vector3.new(10, 0, 0)

            -- Assert
            expect(IronLungRules.isWithinScream(nearby, SCREAM_ORIGIN, CONFIG.ScreamRadiusStuds)).to.equal(true)
        end)

        it("test_ironlungrules_distant_player_is_out_of_range", function()
            -- Arrange: beyond the radius
            local far = SCREAM_ORIGIN + Vector3.new(CONFIG.ScreamRadiusStuds + 10, 0, 0)

            -- Assert
            expect(IronLungRules.isWithinScream(far, SCREAM_ORIGIN, CONFIG.ScreamRadiusStuds)).to.equal(false)
        end)

        it("test_ironlungrules_height_does_not_shield_from_a_scream", function()
            -- Arrange: same floor plan position, far above (a hall's ceiling)
            local above = SCREAM_ORIGIN + Vector3.new(5, 100, 0)

            -- Assert: the test is flat on purpose — a scream carries
            expect(IronLungRules.isWithinScream(above, SCREAM_ORIGIN, CONFIG.ScreamRadiusStuds)).to.equal(true)
        end)
    end)

    describe("IronLungRules.getDrainedStamina", function()
        it("test_ironlungrules_scream_takes_the_configured_share", function()
            -- Act: a full bar, drained by half
            local drained = IronLungRules.getDrainedStamina(100, 0.5)

            -- Assert
            expect(drained).to.equal(50)
        end)

        it("test_ironlungrules_drain_is_a_share_of_what_is_left", function()
            -- Act: an already-spent bar loses less in absolute terms
            local drained = IronLungRules.getDrainedStamina(40, 0.5)

            -- Assert: never below zero, always proportional
            expect(drained).to.equal(20)
        end)

        it("test_ironlungrules_empty_bar_stays_empty", function()
            -- Assert
            expect(IronLungRules.getDrainedStamina(0, 0.5)).to.equal(0)
        end)

        it("test_ironlungrules_drain_fraction_is_clamped", function()
            -- Assert: a bad payload can neither refund stamina nor go negative
            expect(IronLungRules.getDrainedStamina(100, -1)).to.equal(100)
            expect(IronLungRules.getDrainedStamina(100, 5)).to.equal(0)
        end)
    end)

    describe("IronLungRules.shouldSlamDoor", function()
        it("test_ironlungrules_open_door_in_range_slams", function()
            -- Arrange: an open door beside the monster, nobody near it
            local doorPosition = SCREAM_ORIGIN + Vector3.new(20, 0, 0)

            -- Assert
            expect(IronLungRules.shouldSlamDoor(doorPosition, SCREAM_ORIGIN, false, {})).to.equal(true)
        end)

        it("test_ironlungrules_closed_door_is_left_alone", function()
            -- Arrange: nothing to slam
            local doorPosition = SCREAM_ORIGIN + Vector3.new(20, 0, 0)

            -- Assert
            expect(IronLungRules.shouldSlamDoor(doorPosition, SCREAM_ORIGIN, true, {})).to.equal(false)
        end)

        it("test_ironlungrules_distant_door_is_left_alone", function()
            -- Arrange: an open door across the chamber
            local doorPosition = SCREAM_ORIGIN + Vector3.new(CONFIG.DoorSlamRadiusStuds + 15, 0, 0)

            -- Assert
            expect(IronLungRules.shouldSlamDoor(doorPosition, SCREAM_ORIGIN, false, {})).to.equal(false)
        end)

        it("test_ironlungrules_never_slams_a_door_a_player_stands_in", function()
            -- Arrange: someone in the doorway
            local doorPosition = SCREAM_ORIGIN + Vector3.new(20, 0, 0)
            local inDoorway = doorPosition + Vector3.new(CONFIG.DoorSlamPlayerClearanceStuds - 1, 0, 0)

            -- Assert: the scream must never crush or trap a player in a door
            expect(IronLungRules.shouldSlamDoor(doorPosition, SCREAM_ORIGIN, false, { inDoorway })).to.equal(false)
        end)

        it("test_ironlungrules_slams_when_players_are_clear_of_the_doorway", function()
            -- Arrange: players in the room, none in the frame
            local doorPosition = SCREAM_ORIGIN + Vector3.new(20, 0, 0)
            local clearOfDoor = doorPosition + Vector3.new(CONFIG.DoorSlamPlayerClearanceStuds + 4, 0, 0)

            -- Assert
            expect(IronLungRules.shouldSlamDoor(doorPosition, SCREAM_ORIGIN, false, { clearOfDoor })).to.equal(true)
        end)

        it("test_ironlungrules_one_player_in_the_doorway_spares_it", function()
            -- Arrange: a crowd nearby, one of them standing in the door
            local doorPosition = SCREAM_ORIGIN + Vector3.new(20, 0, 0)
            local positions = {
                doorPosition + Vector3.new(30, 0, 0),
                doorPosition + Vector3.new(0, 0, 1),
                doorPosition + Vector3.new(25, 0, 5),
            }

            -- Assert
            expect(IronLungRules.shouldSlamDoor(doorPosition, SCREAM_ORIGIN, false, positions)).to.equal(false)
        end)
    end)
end
