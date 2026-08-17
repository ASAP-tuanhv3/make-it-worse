--!strict
-- Test stub: in-memory DataStore double for unit tests. Real DataStores are
-- unavailable/rate-limited in headless Studio, and unit tests must never touch
-- them anyway. Matches the GlobalDataStore call shape (colon methods) and
-- records every write so tests can assert on interactions.
--
-- This is the seed pattern for stubbing any external service (remotes,
-- MarketplaceService, HttpService): a plain class satisfying the interface the
-- module under test uses, injected via constructor/parameter.
local FakeDataStore = {}
FakeDataStore.__index = FakeDataStore

export type Call = { key: string, value: any }
export type ClassType = typeof(setmetatable(
    {} :: {
        calls: { Call },
        _data: { [string]: any },
    },
    FakeDataStore
))

function FakeDataStore.new(initial: { [string]: any }?): ClassType
    local self = setmetatable({} :: any, FakeDataStore)
    self._data = initial or {}
    self.calls = {}
    return self
end

function FakeDataStore.GetAsync(self: ClassType, key: string): any
    return self._data[key]
end

function FakeDataStore.SetAsync(self: ClassType, key: string, value: any)
    table.insert(self.calls, { key = key, value = value })
    self._data[key] = value
end

return FakeDataStore
