QBBridge.linkEvents({
    'Notify',
    'Player:SetPlayerData',

    'Client:OnPlayerLoaded',
    'Client:OnPlayerUnload',
    'Client:OnPlayerUpdated',
    'Client:OnJobUpdate',
    'Client:OnGangUpdate',
    'Client:OnMoneyChange',
    'Client:SetDuty',
    'Client:OnPermissionUpdate',
    'Client:PvpHasToggled',

    'Client:UpdateObject',
    'Client:SharedUpdate',
    'Client:OnSharedUpdate',
    'Client:OnSharedUpdateMultiple',

    'Client:VehicleInfo',
    'Client:EnteringVehicle',
    'Client:EnteredVehicle',
    'Client:LeftVehicle',
    'Client:AbortVehicleEntering',

    'Command:TeleportToPlayer',
    'Command:TeleportToCoords',
    'Command:GoToMarker',
    'Command:SpawnVehicle',
    'Command:DeleteVehicle',
    'Command:ShowMe3D',
})

for _, name in ipairs({ 'DrawText', 'ChangeText', 'HideText', 'KeyPressed' }) do
    QBBridge.linkEvent('ascend-base:client:' .. name, 'qb-core:client:' .. name)
end

-- Callbacks. Scripts normally go through the core object, which needs nothing here.
-- These two answer scripts that use qb-core's callback events directly.

RegisterNetEvent('QBCore:Client:TriggerCallback', function(...)
    TriggerEvent('Ascend:Client:TriggerCallback', ...)
end)

RegisterNetEvent('QBCore:Client:TriggerClientCallback', function(name, ...)
    local callback = Ascend.ClientCallbacks[name]
    if not callback then return end

    callback(function(...)
        TriggerServerEvent('QBCore:Server:TriggerClientCallback', name, ...)
    end, ...)
end)

-- The server asks for this when a player's event has to reach handlers under its other name.
-- Only an event sent by the client arrives with the player as its `source`.
RegisterNetEvent('ascend-base:bridge:resend', function(name, ...)
    TriggerServerEvent(name, ...)
end)

RegisterNetEvent('QBCore:Player:UpdatePlayerData', function()
    TriggerServerEvent('Ascend:UpdatePlayer')
end)

RegisterNetEvent('QBCore:Command:CallCommand', function(command)
    ExecuteCommand(command)
end)
