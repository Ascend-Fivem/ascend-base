RegisterNetEvent('Ascend:Client:OnPlayerLoaded', function()
    LocalPlayer.state:set('isLoggedIn', true, false)
    if not Ascend.Config.Server.PVP then return end
    SetCanAttackFriendly(PlayerPedId(), true, false)
    NetworkSetFriendlyFireOption(true)
end)

RegisterNetEvent('Ascend:Client:OnPlayerUnload', function()
    LocalPlayer.state:set('isLoggedIn', false, false)
end)

RegisterNetEvent('Ascend:Client:PvpHasToggled', function(pvp_state)
    SetCanAttackFriendly(PlayerPedId(), pvp_state, false)
    NetworkSetFriendlyFireOption(pvp_state)
end)

-- Teleport Commands

RegisterNetEvent('Ascend:Command:TeleportToPlayer', function(coords)
    Ascend.ZexM.Teleport(coords.x, coords.y, coords.z)
end)

RegisterNetEvent('Ascend:Command:TeleportToCoords', function(x, y, z, h)
    Ascend.ZexM.Teleport(x, y, z, h or nil)
end)

RegisterNetEvent('Ascend:Command:GoToMarker', function()
    local blipMarker <const> = GetFirstBlipInfoId(8)
    local coords = DoesBlipExist(blipMarker) and GetBlipInfoIdCoord(blipMarker)
    if not coords or (math.abs(coords.x) < 1.0 and math.abs(coords.y) < 1.0) then
        Ascend.Functions.Notify(Lang:t('error.no_waypoint'), 'error', 5000)
        return
    end

    local before = GetEntityCoords(PlayerPedId())
    local ground = Ascend.ZexM.GroundAt(coords.x, coords.y)

    -- The ground isn't loaded that far: go there first, the game then loads it.
    if not ground then
        Ascend.ZexM.Teleport(coords.x, coords.y, coords.z > 1.0 and coords.z or before.z)
        ground = Ascend.ZexM.GroundAt(coords.x, coords.y)
    end

    if not ground then
        Ascend.ZexM.Teleport(before.x, before.y, before.z)
        Ascend.Functions.Notify(Lang:t('error.tp_error'), 'error', 5000)
        return
    end

    Ascend.ZexM.Teleport(coords.x, coords.y, ground + 1.0)
    Ascend.Functions.Notify(Lang:t('success.teleported_waypoint'), 'success', 5000)
end)

-- Vehicle Commands

RegisterNetEvent('Ascend:Command:SpawnVehicle', function(vehName)
    local ped = PlayerPedId()
    local old = GetVehiclePedIsIn(ped, false)
    local coords, heading = GetEntityCoords(ped), GetEntityHeading(ped)

    -- In a vehicle: the new one comes in front, the old one stays.
    if old and old ~= 0 then coords = GetOffsetFromEntityInWorldCoords(old, 0.0, 6.0, 0.0) end

    local vehicle, problem = Ascend.ZexM.SpawnVehicle(vehName, vector4(coords.x, coords.y, coords.z, heading), true)
    if not vehicle then return Ascend.Functions.Notify(problem, 'error', 8000) end

    TriggerEvent('vehiclekeys:client:SetOwner', Ascend.Functions.GetPlate(vehicle))
end)

RegisterNetEvent('Ascend:Command:DeleteVehicle', function()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if not vehicle or vehicle == 0 then vehicle = Ascend.Functions.GetClosestVehicle() end
    if vehicle ~= -1 then DeleteVehicle(vehicle) end
end)

RegisterNetEvent('Ascend:Client:VehicleInfo', function(info)
    local plate = Ascend.Functions.GetPlate(info.vehicle)
    local hasKeys = true

    if GetResourceState('ascend-vehiclekeys') == 'started' then
        hasKeys = exports['ascend-vehiclekeys']:HasKeys(plate)
    end

    local data = {
        vehicle = info.vehicle,
        seat = info.seat,
        name = info.modelName,
        plate = plate,
        driver = GetPedInVehicleSeat(info.vehicle, -1),
        inseat = GetPedInVehicleSeat(info.vehicle, info.seat),
        haskeys = hasKeys
    }

    TriggerEvent('Ascend:Client:' .. info.event .. 'Vehicle', data)
end)

-- Other stuff

---A list with gaps (the items, by slot) arrives with its numbers written as text on ZexM.
local function numberKeys(items)
    local result = {}
    for slot, item in pairs(items) do result[tonumber(slot) or slot] = item end
    return result
end

RegisterNetEvent('Ascend:Client:OnPlayerUpdated', function(key, val)
    if key == 'items' and val then val = numberKeys(val) end
    if key == 'all' and val.items then val.items = numberKeys(val.items) end

    if key == 'all' then
        Ascend.PlayerData = val
        TriggerEvent('Ascend:Player:SetPlayerData', val)
        TriggerEvent('Ascend:Client:OnJobUpdate', val.job)
        TriggerEvent('Ascend:Client:OnGangUpdate', val.gang)
    elseif Ascend.PlayerData and key then
        Ascend.PlayerData[key] = val
        if key == 'job' then TriggerEvent('Ascend:Client:OnJobUpdate', val) end
        if key == 'gang' then TriggerEvent('Ascend:Client:OnGangUpdate', val) end
    end
end)

RegisterNetEvent('Ascend:Notify', function(text, type, length, icon)
    Ascend.Functions.Notify(text, type, length, icon)
end)

RegisterNUICallback('getNotifyConfig', function(_, cb)
    cb(Ascend.Config.Notify)
end)

-- Callback Events --

-- Client Callback
RegisterNetEvent('Ascend:Client:TriggerClientCallback', function(name, ...)
    if not Ascend.ClientCallbacks[name] then return end

    Ascend.ClientCallbacks[name](function(...)
        TriggerServerEvent('Ascend:Server:TriggerClientCallback', name, ...)
    end, ...)
end)

-- Server Callback
RegisterNetEvent('Ascend:Client:TriggerCallback', function(name, ...)
    if Ascend.ServerCallbacks[name] then
        Ascend.ServerCallbacks[name].promise:resolve(...)

        if Ascend.ServerCallbacks[name].callback then
            Ascend.ServerCallbacks[name].callback(...)
        end

        Ascend.ServerCallbacks[name] = nil
    end
end)

-- Me command

local function Draw3DText(coords, str)
    local onScreen, worldX, worldY = World3dToScreen2d(coords.x, coords.y, coords.z)
    local camCoords = GetGameplayCamCoord()
    local scale = 200 / (GetGameplayCamFov() * #(camCoords - coords))
    if onScreen then
        SetTextScale(1.0, 0.5 * scale)
        SetTextFont(4)
        SetTextColour(255, 255, 255, 255)
        SetTextEdge(2, 0, 0, 0, 150)
        SetTextProportional(1)
        SetTextOutline()
        SetTextCentre(1)
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(str)
        EndTextCommandDisplayText(worldX, worldY)
    end
end

RegisterNetEvent('Ascend:Command:ShowMe3D', function(senderId, msg)
    local sender = GetPlayerFromServerId(senderId)
    CreateThread(function()
        local displayTime = 5000 + GetGameTimer()
        while displayTime > GetGameTimer() do
            local targetPed = GetPlayerPed(sender)
            if not targetPed or targetPed == 0 then return end
            local tCoords = GetEntityCoords(targetPed)
            Draw3DText(tCoords, msg)
            Wait(0)
        end
    end)
end)

-- Listen to Shared being updated
RegisterNetEvent('Ascend:Client:OnSharedUpdate', function(tableName, key, value)
    Ascend.Shared[tableName][key] = value
    TriggerEvent('Ascend:Client:UpdateObject')
end)

RegisterNetEvent('Ascend:Client:OnSharedUpdateMultiple', function(tableName, values)
    for key, value in pairs(values) do
        Ascend.Shared[tableName][key] = value
    end
    TriggerEvent('Ascend:Client:UpdateObject')
end)

RegisterNetEvent('Ascend:Client:SharedUpdate', function(shared)
    for namespace, entries in pairs(shared) do Ascend.Shared[namespace] = entries end
end)
