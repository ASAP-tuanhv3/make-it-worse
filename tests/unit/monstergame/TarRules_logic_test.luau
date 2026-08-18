--!strict
-- Unit tests for Tar Glands' sprint lock: the patch test (flat radius with a
-- vertical tolerance) and the lingering lock that makes wading through a pool
-- worse than walking around it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.GameConfig)
local TarRules = require(ReplicatedStorage:WaitForChild("Source").MonsterGame.TarRules)

local CONFIG = GameConfig.TarGlands
local PATCH_CENTER = Vector3.new(100, 20, -50)
local RADIUS = CONFIG.PatchRadiusStuds

-- Runs `seconds` of frames at a fixed step, so tests read as elapsed time
local function stepFor(state: TarRules.StateType, seconds: number, isStandingInTar: boolean)
    local stepSeconds = 0.1
    local ticks = math.floor(seconds / stepSeconds + 0.5)
    local current = state
    for _ = 1, ticks do
        current = TarRules.step(current, stepSeconds, isStandingInTar)
    end
    return current
end

return function()
    describe("TarRules.isInsidePatch", function()
        it("test_tarrules_center_is_inside", function()
            -- Assert
            expect(TarRules.isInsidePatch(PATCH_CENTER, PATCH_CENTER, RADIUS)).to.equal(true)
        end)

        it("test_tarrules_edge_is_inside_and_beyond_is_not", function()
            -- Arrange: just inside and just outside the rim
            local justInside = PATCH_CENTER + Vector3.new(RADIUS - 0.5, 0, 0)
            local justOutside = PATCH_CENTER + Vector3.new(RADIUS + 0.5, 0, 0)

            -- Assert
            expect(TarRules.isInsidePatch(justInside, PATCH_CENTER, RADIUS)).to.equal(true)
            expect(TarRules.isInsidePatch(justOutside, PATCH_CENTER, RADIUS)).to.equal(false)
        end)

        it("test_tarrules_height_is_ignored_within_tolerance", function()
            -- Arrange: standing on the patch but a step up (a jump, a ledge)
            local stepUp = PATCH_CENTER + Vector3.new(0, CONFIG.PatchHeightToleranceStuds - 1, 0)

            -- Assert: still in the tar
            expect(TarRules.isInsidePatch(stepUp, PATCH_CENTER, RADIUS)).to.equal(true)
        end)

        it("test_tarrules_far_above_is_not_inside", function()
            -- Arrange: a hall's upper reaches, directly over a patch
            local wayAbove = PATCH_CENTER + Vector3.new(0, CONFIG.PatchHeightToleranceStuds + 5, 0)

            -- Assert: a patch only grabs the floor it is on
            expect(TarRules.isInsidePatch(wayAbove, PATCH_CENTER, RADIUS)).to.equal(false)
        end)
    end)

    describe("TarRules.step", function()
        it("test_tarrules_newstate_is_unlocked", function()
            -- Act
            local state = TarRules.newState()

            -- Assert
            expect(TarRules.isSprintLocked(state)).to.equal(false)
        end)

        it("test_tarrules_standing_in_tar_locks_sprint", function()
            -- Act
            local state = TarRules.step(TarRules.newState(), 0.1, true)

            -- Assert
            expect(TarRules.isSprintLocked(state)).to.equal(true)
            expect(state.lockRemaining).to.equal(CONFIG.SprintLockLingerSeconds)
        end)

        it("test_tarrules_wading_never_ticks_the_lock_down", function()
            -- Act: a long slog through the pool
            local state = stepFor(TarRules.newState(), 30, true)

            -- Assert: the lock is held at full the whole time
            expect(state.lockRemaining).to.equal(CONFIG.SprintLockLingerSeconds)
            expect(TarRules.isSprintLocked(state)).to.equal(true)
        end)

        it("test_tarrules_lock_lingers_after_stepping_out", function()
            -- Arrange: stood in tar, now clear of it
            local inTar = TarRules.step(TarRules.newState(), 0.1, true)

            -- Act: less time than the linger window
            local justOut = stepFor(inTar, CONFIG.SprintLockLingerSeconds / 2, false)

            -- Assert: still refused — running through is not a shortcut
            expect(TarRules.isSprintLocked(justOut)).to.equal(true)
        end)

        it("test_tarrules_lock_clears_after_the_linger_window", function()
            -- Arrange
            local inTar = TarRules.step(TarRules.newState(), 0.1, true)

            -- Act: wait the whole window out
            local clear = stepFor(inTar, CONFIG.SprintLockLingerSeconds + 0.5, false)

            -- Assert
            expect(TarRules.isSprintLocked(clear)).to.equal(false)
            expect(clear.lockRemaining).to.equal(0)
        end)

        it("test_tarrules_long_hitch_cannot_clear_the_lock_early", function()
            -- Arrange: freshly tarred
            local inTar = TarRules.step(TarRules.newState(), 0.1, true)

            -- Act: one absurd frame out of the pool
            local afterHitch = TarRules.step(inTar, 100, false)

            -- Assert: the step is clamped, so the lock still has to be waited out
            expect(TarRules.isSprintLocked(afterHitch)).to.equal(true)
        end)

        it("test_tarrules_re_entering_refreshes_the_lock", function()
            -- Arrange: almost clear of the lingering lock
            local inTar = TarRules.step(TarRules.newState(), 0.1, true)
            local almostClear = stepFor(inTar, CONFIG.SprintLockLingerSeconds - 0.2, false)
            expect(almostClear.lockRemaining < CONFIG.SprintLockLingerSeconds).to.equal(true)

            -- Act: step back into the pool
            local refreshed = TarRules.step(almostClear, 0.1, true)

            -- Assert
            expect(refreshed.lockRemaining).to.equal(CONFIG.SprintLockLingerSeconds)
        end)
    end)
end
