-- Event Handler

AddEventHandler('chatMessage', function(_, _, message)
    if string.sub(message, 1, 1) == '/' then
        CancelEvent()
        return
    end
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    if not Ascend.Players[src] then return end
    local player = Ascend.Players[src]
    TriggerEvent('ascend-log:server:CreateLog', 'joinleave', 'Dropped', 'red', '**' .. GetPlayerName(src) .. '** (' .. player.PlayerData.license .. ') left..' .. '\n **Reason:** ' .. reason)
    player.Functions.Save()
    TriggerEvent('Ascend:Server:PlayerDropped', src)
    TriggerEvent('Ascend:Server:OnPlayerUnload', src)
    Ascend.Player_Buckets[player.PlayerData.license] = nil
    Ascend.PlayersByCitizenId[player.PlayerData.citizenid] = nil
    Ascend.Players[src] = nil
end)

AddEventHandler('onResourceStop', function(resName)
    for i, v in pairs(Ascend.UsableItems) do
        if v.resource == resName then
            Ascend.UsableItems[i] = nil
        end
    end
end)

-- Player Connecting
local readyFunction = MySQL.ready
local databaseConnected, bansTableExists = readyFunction == nil, readyFunction == nil
if readyFunction ~= nil then
    MySQL.ready(function()
        databaseConnected = true

        local DatabaseInfo = Ascend.Functions.GetDatabaseInfo()
        if not DatabaseInfo or not DatabaseInfo.exists then return end

        local result = MySQL.query.await('SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = ? AND TABLE_NAME = "bans";', { DatabaseInfo.database })
        if result and result[1] then
            bansTableExists = true
        end
    end)
end

local function onPlayerConnecting(name, _, deferrals)
    local src = source
    deferrals.defer()

    if Ascend.Config.Server.Closed and not IsPlayerAceAllowed(src, 'qbadmin.join') then
        return deferrals.done(Ascend.Config.Server.ClosedReason)
    end

    if not databaseConnected then
        return deferrals.done(Lang:t('error.connecting_database_error'))
    end

    if Ascend.Config.Server.Whitelist then
        Wait(0)
        deferrals.update(string.format(Lang:t('info.checking_whitelisted'), name))
        if not Ascend.Functions.IsWhitelisted(src) then
            return deferrals.done(Lang:t('error.not_whitelisted'))
        end
    end

    Wait(0)
    deferrals.update(string.format('Hello %s. Your license is being checked', name))
    local license = Ascend.Functions.GetIdentifier(src, 'license')

    if not license then
        return deferrals.done(Lang:t('error.no_valid_license'))
    elseif Ascend.Config.Server.CheckDuplicateLicense and Ascend.Functions.IsLicenseInUse(license) then
        return deferrals.done(Lang:t('error.duplicate_license'))
    end

    Wait(0)
    deferrals.update(string.format(Lang:t('info.checking_ban'), name))

    if not bansTableExists then
        return deferrals.done(Lang:t('error.ban_table_not_found'))
    end

    local success, isBanned, reason = pcall(Ascend.Functions.IsPlayerBanned, src)
    if not success then return deferrals.done(Lang:t('error.connecting_database_error')) end
    if isBanned then return deferrals.done(reason) end

    Wait(0)
    deferrals.update(string.format(Lang:t('info.join_server'), name))
    deferrals.done()

    TriggerClientEvent('Ascend:Client:SharedUpdate', src, Ascend.Shared)
end

AddEventHandler('playerConnecting', onPlayerConnecting)

-- Open & Close Server (prevents players from joining)

RegisterNetEvent('Ascend:Server:CloseServer', function(reason)
    local src = source
    if Ascend.Functions.HasPermission(src, 'admin') then
        reason = reason or 'No reason specified'
        Ascend.Config.Server.Closed = true
        Ascend.Config.Server.ClosedReason = reason
        for k in pairs(Ascend.Players) do
            if not Ascend.Functions.HasPermission(k, Ascend.Config.Server.WhitelistPermission) then
                Ascend.Functions.Kick(k, reason, nil, nil)
            end
        end
    else
        Ascend.Functions.Kick(src, Lang:t('error.no_permission'), nil, nil)
    end
end)

RegisterNetEvent('Ascend:Server:OpenServer', function()
    local src = source
    if Ascend.Functions.HasPermission(src, 'admin') then
        Ascend.Config.Server.Closed = false
    else
        Ascend.Functions.Kick(src, Lang:t('error.no_permission'), nil, nil)
    end
end)

-- Callback Events --

-- Client Callback
RegisterNetEvent('Ascend:Server:TriggerClientCallback', function(name, ...)
    local ClientCallback = Ascend.ClientCallbacks[name .. source]
    if ClientCallback then
        ClientCallback.promise:resolve(...)

        if ClientCallback.callback then
            ClientCallback.callback(...)
        end

        Ascend.ClientCallbacks[name .. source] = nil
    end
end)

-- Server Callback
RegisterNetEvent('Ascend:Server:TriggerCallback', function(name, ...)
    if not Ascend.ServerCallbacks[name] then return end

    local src = source

    Ascend.ServerCallbacks[name](src, function(...)
        TriggerClientEvent('Ascend:Client:TriggerCallback', src, name, ...)
    end, ...)
end)

-- Player

local updateCooldowns = {}
RegisterNetEvent('Ascend:UpdatePlayer', function()
    local src = source
    local now = GetGameTimer()
    if updateCooldowns[src] and (now - updateCooldowns[src]) < 10000 then return end
    updateCooldowns[src] = now
    local Player = Ascend.Functions.GetPlayer(src)
    if not Player then return end
    local newHunger = Player.PlayerData.metadata['hunger'] - Ascend.Config.Player.HungerRate
    local newThirst = Player.PlayerData.metadata['thirst'] - Ascend.Config.Player.ThirstRate
    if newHunger <= 0 then
        newHunger = 0
    end
    if newThirst <= 0 then
        newThirst = 0
    end
    Player.PlayerData.metadata['hunger'] = newHunger
    Player.PlayerData.metadata['thirst'] = newThirst
    Player.Functions.UpdateClient('metadata', Player.PlayerData.metadata)
    TriggerClientEvent('hud:client:UpdateNeeds', src, newHunger, newThirst)
    Player.Functions.Save()
end)

RegisterNetEvent('Ascend:ToggleDuty', function()
    local src = source
    local Player = Ascend.Functions.GetPlayer(src)
    if not Player then return end
    if Player.PlayerData.job.onduty then
        Player.Functions.SetJobDuty(false)
        TriggerClientEvent('Ascend:Notify', src, Lang:t('info.off_duty'))
    else
        Player.Functions.SetJobDuty(true)
        TriggerClientEvent('Ascend:Notify', src, Lang:t('info.on_duty'))
    end

    TriggerEvent('Ascend:Server:SetDuty', src, Player.PlayerData.job.onduty)
    TriggerClientEvent('Ascend:Client:SetDuty', src, Player.PlayerData.job.onduty)
end)

RegisterNetEvent('Ascend:Server:OnPlayerLoaded', function()
    local src = source
    if not Ascend.Players[src] then return end
    TriggerClientEvent('Ascend:Client:OnPlayerLoaded', src)
end)

-- Central server-side data change handler — re-fires legacy events for backward compat
AddEventHandler('Ascend:Server:OnPlayerUpdated', function(src, key, val)
    if key == 'job' then
        TriggerEvent('Ascend:Server:OnJobUpdate', src, val)
    elseif key == 'gang' then
        TriggerEvent('Ascend:Server:OnGangUpdate', src, val)
    elseif key == 'all' then
        TriggerEvent('Ascend:Server:OnJobUpdate', src, val.job)
        TriggerEvent('Ascend:Server:OnGangUpdate', src, val.gang)
    end
end)

-- BaseEvents

-- Vehicles
RegisterServerEvent('baseevents:enteringVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Entering'
    }
    TriggerClientEvent('Ascend:Client:VehicleInfo', src, data)
end)

RegisterServerEvent('baseevents:enteredVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Entered'
    }
    TriggerClientEvent('Ascend:Client:VehicleInfo', src, data)
end)

RegisterServerEvent('baseevents:enteringAborted', function()
    local src = source
    TriggerClientEvent('Ascend:Client:AbortVehicleEntering', src)
end)

RegisterServerEvent('baseevents:leftVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Left'
    }
    TriggerClientEvent('Ascend:Client:VehicleInfo', src, data)
end)

-- Non-Chat Command Calling (ex: qb-adminmenu)

RegisterNetEvent('Ascend:CallCommand', function(command, args)
    local src = source
    if not Ascend.Commands.List[command] then return end
    local Player = Ascend.Functions.GetPlayer(src)
    if not Player then return end
    local hasPerm = Ascend.Functions.HasPermission(src, 'command.' .. Ascend.Commands.List[command].name)
    if hasPerm then
        if Ascend.Commands.List[command].argsrequired and #Ascend.Commands.List[command].arguments ~= 0 and not args[#Ascend.Commands.List[command].arguments] then
            TriggerClientEvent('Ascend:Notify', src, Lang:t('error.missing_args2'), 'error')
        else
            Ascend.Commands.List[command].callback(src, args)
        end
    else
        TriggerClientEvent('Ascend:Notify', src, Lang:t('error.no_access'), 'error')
    end
end)

-- Use this for player vehicle spawning
-- Vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
Ascend.Functions.CreateCallback('Ascend:Server:SpawnVehicle', function(source, cb, model, coords, warp)
    local veh = Ascend.Functions.SpawnVehicle(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

-- Use this for long distance vehicle spawning
-- vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
Ascend.Functions.CreateCallback('Ascend:Server:CreateVehicle', function(source, cb, model, coords, warp)
    local veh = Ascend.Functions.CreateAutomobile(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

--Ascend.Functions.CreateCallback('Ascend:HasItem', function(source, cb, items, amount)
-- https://github.com/ascend-framework/qb-inventory/blob/e4ef156d93dd1727234d388c3f25110c350b3bcf/server/main.lua#L2066
--end)
