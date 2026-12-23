QBBridge.linkEvents({
    'Player:SetPlayerData',

    'Server:PlayerLoaded',
    'Server:PlayerDropped',
    'Server:OnPlayerUnload',
    'Server:OnPlayerUpdated',
    'Server:OnJobUpdate',
    'Server:OnGangUpdate',
    'Server:OnMoneyChange',
    'Server:SetDuty',

    'Server:UpdateObject',
    'Server:PreCommandExecution',
})

-- Events players send. Their handlers need `source`, and re-firing the event here would lose it,
-- so the player's client is asked to send it again under the other name. ascend-base's own
-- handlers then do the work, with their own permission checks.

---How many copies of each event are on their way back, by player and event name.
---@type table<number, table<string, number>>
local resending = {}

---@param from string
---@param to string
local function resendEvent(from, to)
    RegisterNetEvent(from, function(...)
        local src = source
        if type(src) ~= 'number' then return end

        local pending = resending[src] or {}
        resending[src] = pending

        if (pending[from] or 0) > 0 then
            pending[from] -= 1
            return
        end

        pending[to] = (pending[to] or 0) + 1
        TriggerClientEvent('ascend-base:bridge:resend', src, to, ...)
    end)
end

for _, name in ipairs({
    'Server:OnPlayerLoaded',
    'Server:OpenServer',
    'Server:CloseServer',
    'UpdatePlayer',
    'ToggleDuty',
    'CallCommand',
}) do
    resendEvent('Ascend:' .. name, 'QBCore:' .. name)
    resendEvent('QBCore:' .. name, 'Ascend:' .. name)
end

AddEventHandler('playerDropped', function()
    resending[source] = nil
end)

RegisterNetEvent('QBCore:DebugSomething', function(...)
    TriggerEvent('Ascend:DebugSomething', ...)
end)

-- Callbacks. Scripts normally go through the core object, which needs nothing here.
-- These two answer scripts that use qb-core's callback events directly.

RegisterNetEvent('QBCore:Server:TriggerCallback', function(name, ...)
    local src = source
    local callback = Ascend.ServerCallbacks[name]
    if not callback then return end

    callback(src, function(...)
        TriggerClientEvent('QBCore:Client:TriggerCallback', src, name, ...)
    end, ...)
end)

RegisterNetEvent('QBCore:Server:TriggerClientCallback', function(name, ...)
    local key = name .. source
    local pending = Ascend.ClientCallbacks[key]
    if not pending then return end

    pending.promise:resolve(...)
    if pending.callback then pending.callback(...) end

    Ascend.ClientCallbacks[key] = nil
end)

-- qb-core's own callbacks, under the names its scripts ask for.

for _, name in ipairs({ 'Server:SpawnVehicle', 'Server:CreateVehicle' }) do
    Ascend.Functions.CreateCallback('QBCore:' .. name, Ascend.ServerCallbacks['Ascend:' .. name])
end

Ascend.Functions.CreateCallback('QBCore:HasItem', function(source, cb, items, amount)
    cb(Ascend.Functions.HasItem(source, items, amount))
end)

-- Core functions qb-core scripts expect that ascend-base doesn't have.
-- server/functions.lua has already made its exports by now, so these make their own.

---@param name string
---@param source number
---@param cb function
function Ascend.Functions.TriggerCallback(name, source, cb, ...)
    local callback = Ascend.ServerCallbacks[name]
    if not callback then return end

    callback(source, cb, ...)
end

---@param vehicle number
---@return string?
function Ascend.Functions.GetPlate(vehicle)
    if not vehicle or vehicle == 0 then return end
    return Ascend.Shared.Trim(GetVehicleNumberPlateText(vehicle))
end

---@param source number
---@param data any
---@param pattern string
---@return boolean matches whether the whole value matches the pattern
function Ascend.Functions.PrepForSQL(source, data, pattern)
    data = tostring(data)
    local result = data:match(pattern)
    if result and #result == #data then return true end

    local license = Ascend.Functions.GetIdentifier(source, 'license') or source
    TriggerEvent('ascend-log:server:CreateLog', 'anticheat', 'SQL Exploit Attempted', 'red', ('%s attempted to exploit SQL!'):format(license))
    return false
end

for _, name in ipairs({ 'TriggerCallback', 'GetPlate', 'PrepForSQL' }) do
    exports(name, Ascend.Functions[name])
end

-- A callback asked for as `qb-<name>:...` falls back to the `ascend-<name>:...` one.
setmetatable(Ascend.ServerCallbacks, {
    __index = function(callbacks, name)
        if type(name) == 'string' and name:find('^qb%-') then
            return rawget(callbacks, (name:gsub('^qb%-', 'ascend-')))
        end
    end,
})
