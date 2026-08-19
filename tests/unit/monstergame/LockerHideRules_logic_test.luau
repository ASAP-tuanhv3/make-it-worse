--!strict
-- Unit tests for locker concealment (design/gdd/chamber-lockers.md §3.3).
-- These are the rules that decide whether hiding was earned. The whole system
-- lives or dies on one property: hiding in front of the monster, or inside the
-- area it is already searching, must NEVER work — and hiding somewhere it has
-- no reason to look must ALWAYS work.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local LockerHideRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.LockerHideRules)
local MonsterAlertMode = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.MonsterAlertMode)

local RADIUS = GameConfig.Locker.SearchRadiusStuds
local LOCKER = Vector3.new(0, 0, 0)

local NOT_SENSED = false
local SENSED = true
local REACHED = true
local NOT_REACHED = false

-- A point `studs` away from the locker on the X axis.
local function away(studs: number): Vector3
    return LOCKER + Vector3.new(studs, 0, 0)
end

return function()
    describe("LockerHideRules.resolve — seen entering", function()
        it("test_hide_while_sensed_is_compromised", function()
            -- Arrange: it has eyes on you as the door closes.
            local outcome = LockerHideRules.resolve(
                SENSED,
                MonsterAlertMode.Chase,
                LOCKER,
                away(200),
                NOT_REACHED
            )

            -- Assert: distance is irrelevant when it watched you climb in.
            expect(outcome).to.equal(LockerHideRules.Compromised)
        end)

        it("test_sensed_outranks_patrol_mode", function()
            -- Arrange: mode says Patrol but it can still perceive you (the
            -- alert state machine only flips to Chase on the NEXT tick).
            local outcome =
                LockerHideRules.resolve(SENSED, MonsterAlertMode.Patrol, LOCKER, nil, NOT_REACHED)

            -- Assert: perception wins over the mode label. Without this, the
            -- one-tick window between being seen and Chase being published
            -- would be a free hide.
            expect(outcome).to.equal(LockerHideRules.Compromised)
        end)
    end)

    describe("LockerHideRules.resolve — searched out", function()
        it("test_hide_inside_reached_search_area_is_compromised", function()
            -- Arrange: it is standing at the spot it lost you, and the locker
            -- is well inside the sweep.
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                away(RADIUS / 2),
                REACHED
            )

            -- Assert
            expect(outcome).to.equal(LockerHideRules.Compromised)
        end)

        it("test_hide_outside_search_radius_is_concealed", function()
            -- Arrange: it searches where it lost you; you kept running first.
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                away(RADIUS + 1),
                REACHED
            )

            -- Assert: this is the counterplay the whole design rests on —
            -- break sight, THEN put distance between you and the locker.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)

        it("test_search_radius_boundary_is_inclusive", function()
            -- Arrange: exactly on the edge of the sweep.
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                away(RADIUS),
                REACHED
            )

            -- Assert: the boundary belongs to the monster.
            expect(outcome).to.equal(LockerHideRules.Compromised)
        end)

        it("test_not_yet_arrived_is_concealed", function()
            -- Arrange: it is investigating a point right on top of the locker
            -- but has not got there yet.
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                away(1),
                NOT_REACHED
            )

            -- Assert: found on arrival, not the instant it starts walking.
            -- The rattle has to happen AT the door, or the tell makes no sense.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)

        it("test_search_ignores_height_difference", function()
            -- Arrange: same floor position, hunted point a storey up (halls
            -- are 24 studs tall and the monster's root rides above the floor).
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                LOCKER + Vector3.new(RADIUS / 2, 40, 0),
                REACHED
            )

            -- Assert: the sweep is measured flat, like every other distance
            -- in the hunt.
            expect(outcome).to.equal(LockerHideRules.Compromised)
        end)
    end)

    describe("LockerHideRules.resolve — concealed", function()
        it("test_patrolling_monster_never_finds_you", function()
            -- Arrange: it is walking its circuit and happens to be standing
            -- directly on top of the locker.
            local outcome =
                LockerHideRules.resolve(NOT_SENSED, MonsterAlertMode.Patrol, LOCKER, LOCKER, REACHED)

            -- Assert: a patrol has no reason to open anything. This is the
            -- payoff moment — it walks past close enough to touch.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)

        it("test_chasing_someone_else_does_not_find_you", function()
            -- Arrange: Chase mode, but not sensing YOU — it is hunting a
            -- teammate and its target happens to be beside your locker.
            local outcome =
                LockerHideRules.resolve(NOT_SENSED, MonsterAlertMode.Chase, LOCKER, away(1), REACHED)

            -- Assert: only Investigate sweeps lockers. A chase is busy.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)

        it("test_investigate_without_a_hunted_position_is_concealed", function()
            -- Arrange: Investigate with nothing remembered (possible for one
            -- tick after the last known position is cleared).
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                nil,
                REACHED
            )

            -- Assert: no point to sweep means no sweep. Must not throw.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)
    end)

    describe("LockerHideRules.resolve — configuration", function()
        it("test_explicit_radius_overrides_the_config_default", function()
            -- Arrange: a tiny sweep, with the locker outside it but well
            -- inside the configured default.
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                away(RADIUS / 2),
                REACHED,
                1
            )

            -- Assert: the override is honoured, so the radius stays tunable
            -- per caller without reaching into GameConfig.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)

        it("test_zero_radius_disables_searching_entirely", function()
            -- Arrange: it is standing exactly on the locker with a 0 sweep.
            local outcome = LockerHideRules.resolve(
                NOT_SENSED,
                MonsterAlertMode.Investigate,
                LOCKER,
                LOCKER,
                REACHED,
                0
            )

            -- Assert: 0 means off, not "only a perfect hit". Guards the
            -- tuning knob against a surprise at the bottom of its range.
            expect(outcome).to.equal(LockerHideRules.Concealed)
        end)
    end)
end
