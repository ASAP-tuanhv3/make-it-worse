--!strict
-- Tests for tests/helpers/FakeDataStore — the dependency-stub seed pattern.
-- Verifies the stub honors the DataStore call shape (colon methods) and records writes.
local ServerStorage = game:GetService("ServerStorage")

return function()
    local FakeDataStore = require(
        ServerStorage:WaitForChild("Tests"):WaitForChild("helpers"):WaitForChild("FakeDataStore")
    ) :: any

    describe("FakeDataStore", function()
        -- Serves canned initial data through GetAsync.
        it("test_get_returns_seeded_value", function()
            local store = FakeDataStore.new({ coins = 100 })
            expect(store:GetAsync("coins")).to.equal(100)
        end)

        -- Missing keys read as nil, matching real DataStore behavior.
        it("test_get_missing_key_returns_nil", function()
            local store = FakeDataStore.new()
            expect(store:GetAsync("ghost")).to.equal(nil)
        end)

        -- Writes are visible to subsequent reads and recorded for assertions.
        it("test_set_records_call_and_updates_value", function()
            local store = FakeDataStore.new()
            store:SetAsync("coins", 42)
            expect(store:GetAsync("coins")).to.equal(42)
            expect(#store.calls).to.equal(1)
            expect(store.calls[1].key).to.equal("coins")
            expect(store.calls[1].value).to.equal(42)
        end)

        -- Instances are independent — no shared state between cases.
        it("test_instances_are_isolated", function()
            local a = FakeDataStore.new({ coins = 1 })
            local b = FakeDataStore.new({ coins = 2 })
            a:SetAsync("coins", 99)
            expect(b:GetAsync("coins")).to.equal(2)
        end)
    end)
end
