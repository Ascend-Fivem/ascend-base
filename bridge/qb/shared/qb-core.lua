local isServer = IsDuplicityVersion()

QBBridge = {}

-- Every export ascend-base makes is also answered as `exports['qb-core']:<name>`.
-- This file has to load before the rest of ascend-base, so it sees each one being made.
local resourceExports = exports

exports = setmetatable({}, {
    __index = function(_, resource)
        return resourceExports[resource]
    end,

    __call = function(_, name, fn)
        resourceExports(name, fn)

        AddEventHandler(('__cfx_export_qb-core_%s'):format(name), function(setCB)
            setCB(fn)
        end)
    end,
})

---Events being fired by the bridge right now, so their own copy isn't sent back again.
---@type table<string, true?>
local forwarding = {}

---@param from string
---@param to string
local function forwardEvent(from, to)
    AddEventHandler(from, function(...)
        if forwarding[from] then return end

        local previous = forwarding[to]
        forwarding[to] = true
        TriggerEvent(to, ...)
        forwarding[to] = previous

        if WasEventCanceled() then CancelEvent() end
    end)
end

---Links two event names, so firing either one also reaches scripts listening for the other.
---Clients accept both from the server. On the server both stay local, so players can't fire them.
---@param ascendName string
---@param qbName string
function QBBridge.linkEvent(ascendName, qbName)
    if not isServer then
        RegisterNetEvent(ascendName)
        RegisterNetEvent(qbName)
    end

    forwardEvent(ascendName, qbName)
    forwardEvent(qbName, ascendName)
end

---Links `Ascend:<name>` with `QBCore:<name>`.
---@param names string[]
function QBBridge.linkEvents(names)
    for i = 1, #names do
        QBBridge.linkEvent('Ascend:' .. names[i], 'QBCore:' .. names[i])
    end
end

for _, namespace in ipairs({ 'Items', 'Vehicles', 'Weapons', 'Jobs', 'Gangs' }) do
    exports('GetShared' .. namespace, function()
        return Ascend.Shared[namespace]
    end)
end
