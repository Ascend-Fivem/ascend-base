Ascend.Shared = {}
Ascend.ClientCallbacks = {}
Ascend.ServerCallbacks = {}

--- @param filters ('Config'|'Shared'|'ClientCallbacks'|'ServerCallbacks'|'PlayerData'|'Functions'|'Players'|'PlayersByCitizenId'|'Player_Buckets'|'Entity_Buckets'|'UsableItems'|'Commands')[]?
--- @return table
local function GetCoreObject(filters)
    if not filters then return Ascend end
    local results = {}
    for i = 1, #filters do
        local key = filters[i]
        if Ascend[key] then
            results[key] = Ascend[key]
        end
    end
    return results
end
exports('GetCoreObject', GetCoreObject)

--- @param namespace 'Vehicles' | 'VehicleHashes' | 'Items' | 'Gangs' | 'Jobs' | 'Locations' | 'Weapons' | 'StarterItems'
--- @param item string?
--- @return table?
function GetShared(namespace, item)
    local ns = Ascend.Shared[namespace]
    if not ns then return nil end

    return item and ns[item] or ns
end

exports('GetShared', GetShared)
