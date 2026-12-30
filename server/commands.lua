Ascend.Commands = {}
Ascend.Commands.List = {}

-- The groups god, admin and mod get their rights in server.cfg: ZexM refuses add_ace from a script. Who may use a command is
-- checked here instead, from the permission it was added with.

-- Register & Refresh Commands

function Ascend.Commands.Add(name, help, arguments, argsrequired, callback, permission, ...)
    if not permission then permission = 'user' end           -- some commands don't pass permission level

    RegisterCommand(name, function(source, args, rawCommand)
        if not Ascend.Commands.IsAllowed(source, name) then
            return TriggerClientEvent('Ascend:Notify', source, Lang:t('error.no_access'), 'error')
        end

        if argsrequired and #args < #arguments then
            return TriggerClientEvent('chat:addMessage', source, {
                color = { 255, 0, 0 },
                multiline = true,
                args = { 'System', Lang:t('error.missing_args2') }
            })
        end

        TriggerEvent('Ascend:Server:PreCommandExecution', source, name, args, rawCommand)
        if WasEventCanceled() then return end

        callback(source, args, rawCommand)
    end, false)

    if ... then
        permission = { permission, ... }
    else
        permission = tostring(permission:lower())
    end

    Ascend.Commands.List[name:lower()] = {
        name = name:lower(),
        permission = permission,
        help = help,
        arguments = arguments,
        argsrequired = argsrequired,
        callback = callback
    }
end

---@param source number
---@param name string
---@return boolean
function Ascend.Commands.IsAllowed(source, name)
    local command = Ascend.Commands.List[name:lower()]
    if not command then return false end
    if source == 0 then return true end

    local permissions = command.permission
    if type(permissions) ~= 'table' then permissions = { permissions } end

    for _, permission in pairs(permissions) do
        if permission == 'user' or IsPlayerAceAllowed(source, permission) then return true end
    end

    return IsPlayerAceAllowed(source, 'command.' .. command.name) == true
end

function Ascend.Commands.Refresh(source)
    local src = source
    local Player = Ascend.Functions.GetPlayer(src)
    local suggestions = {}
    if Player then
        for command, info in pairs(Ascend.Commands.List) do
            local hasPerm = Ascend.Commands.IsAllowed(src, command)
            if hasPerm then
                suggestions[#suggestions + 1] = {
                    name = '/' .. command,
                    help = info.help,
                    params = info.arguments
                }
            else
                TriggerClientEvent('chat:removeSuggestion', src, '/' .. command)
            end
        end
        TriggerClientEvent('chat:addSuggestions', src, suggestions)
    end
end

-- Teleport
Ascend.Commands.Add('tp', Lang:t('command.tp.help'), { { name = Lang:t('command.tp.params.x.name'), help = Lang:t('command.tp.params.x.help') }, { name = Lang:t('command.tp.params.y.name'), help = Lang:t('command.tp.params.y.help') }, { name = Lang:t('command.tp.params.z.name'), help = Lang:t('command.tp.params.z.help') } }, false, function(source, args)
    if args[1] and not args[2] and not args[3] then
        if tonumber(args[1]) then
            local target = GetPlayerPed(tonumber(args[1]))
            if target ~= 0 then
                local coords = GetEntityCoords(target)
                Ascend.ZexM.AllowTeleport(source, coords)
                TriggerClientEvent('Ascend:Command:TeleportToPlayer', source, coords)
            else
                TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
            end
        else
            local location = Ascend.Shared.Locations[args[1]]
            if location then
                Ascend.ZexM.AllowTeleport(source, location)
                TriggerClientEvent('Ascend:Command:TeleportToCoords', source, location.x, location.y, location.z, location.w)
            else
                TriggerClientEvent('Ascend:Notify', source, Lang:t('error.location_not_exist'), 'error')
            end
        end
    else
        if args[1] and args[2] and args[3] then
            local x = tonumber((args[1]:gsub(',', '')))
            local y = tonumber((args[2]:gsub(',', '')))
            local z = tonumber((args[3]:gsub(',', '')))
            local heading = args[4] and tonumber((args[4]:gsub(',', ''))) or false
            if x and y and z then
                Ascend.ZexM.AllowTeleport(source, { x = x + .0, y = y + .0, z = z + .0 })
                TriggerClientEvent('Ascend:Command:TeleportToCoords', source, x + .0, y + .0, z + .0, heading and heading + .0 or false)
            else
                TriggerClientEvent('Ascend:Notify', source, Lang:t('error.wrong_format'), 'error')
            end
        else
            TriggerClientEvent('Ascend:Notify', source, Lang:t('error.missing_args'), 'error')
        end
    end
end, 'admin')

Ascend.Commands.Add('tpm', Lang:t('command.tpm.help'), {}, false, function(source)
    TriggerClientEvent('Ascend:Command:GoToMarker', source)
end, 'admin')

Ascend.Commands.Add('togglepvp', Lang:t('command.togglepvp.help'), {}, false, function()
    Ascend.Config.Server.PVP = not Ascend.Config.Server.PVP
    TriggerClientEvent('Ascend:Client:PvpHasToggled', -1, Ascend.Config.Server.PVP)
end, 'admin')

-- Permissions

Ascend.Commands.Add('addpermission', Lang:t('command.addpermission.help'), { { name = Lang:t('command.addpermission.params.id.name'), help = Lang:t('command.addpermission.params.id.help') }, { name = Lang:t('command.addpermission.params.permission.name'), help = Lang:t('command.addpermission.params.permission.help') } }, true, function(source, args)
    local Player = Ascend.Functions.GetPlayer(tonumber(args[1]))
    local permission = tostring(args[2]):lower()
    if Player then
        Ascend.Functions.AddPermission(Player.PlayerData.source, permission)
    else
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'god')

Ascend.Commands.Add('removepermission', Lang:t('command.removepermission.help'), { { name = Lang:t('command.removepermission.params.id.name'), help = Lang:t('command.removepermission.params.id.help') }, { name = Lang:t('command.removepermission.params.permission.name'), help = Lang:t('command.removepermission.params.permission.help') } }, true, function(source, args)
    local Player = Ascend.Functions.GetPlayer(tonumber(args[1]))
    local permission = tostring(args[2]):lower()
    if Player then
        Ascend.Functions.RemovePermission(Player.PlayerData.source, permission)
    else
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'god')

-- Open & Close Server

Ascend.Commands.Add('openserver', Lang:t('command.openserver.help'), {}, false, function(source)
    if not Ascend.Config.Server.Closed then
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.server_already_open'), 'error')
        return
    end
    if Ascend.Functions.HasPermission(source, 'admin') then
        Ascend.Config.Server.Closed = false
        TriggerClientEvent('Ascend:Notify', source, Lang:t('success.server_opened'), 'success')
    else
        Ascend.Functions.Kick(source, Lang:t('error.no_permission'), nil, nil)
    end
end, 'admin')

Ascend.Commands.Add('closeserver', Lang:t('command.closeserver.help'), { { name = Lang:t('command.closeserver.params.reason.name'), help = Lang:t('command.closeserver.params.reason.help') } }, false, function(source, args)
    if Ascend.Config.Server.Closed then
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.server_already_closed'), 'error')
        return
    end
    if Ascend.Functions.HasPermission(source, 'admin') then
        local reason = args[1] or 'No reason specified'
        Ascend.Config.Server.Closed = true
        Ascend.Config.Server.ClosedReason = reason
        for k in pairs(Ascend.Players) do
            if not Ascend.Functions.HasPermission(k, Ascend.Config.Server.WhitelistPermission) then
                Ascend.Functions.Kick(k, reason, nil, nil)
            end
        end
        TriggerClientEvent('Ascend:Notify', source, Lang:t('success.server_closed'), 'success')
    else
        Ascend.Functions.Kick(source, Lang:t('error.no_permission'), nil, nil)
    end
end, 'admin')

-- Vehicle

Ascend.Commands.Add('car', Lang:t('command.car.help'), { { name = Lang:t('command.car.params.model.name'), help = Lang:t('command.car.params.model.help') } }, true, function(source, args)
    TriggerClientEvent('Ascend:Command:SpawnVehicle', source, args[1])
end, 'admin')

Ascend.Commands.Add('dv', Lang:t('command.dv.help'), {}, false, function(source)
    local netId = Ascend.Functions.TriggerClientCallback('ascend-base:zexm:findVehicle', source)
    if netId then Ascend.ZexM.DeleteVehicle(netId) end
end, 'admin')

Ascend.Commands.Add('dvall', Lang:t('command.dvall.help'), {}, false, function()
    for _, vehicle in pairs(Ascend.ZexM.GetVehicles()) do
        Ascend.ZexM.DeleteVehicle(vehicle.id)
    end
end, 'admin')

-- Peds

Ascend.Commands.Add('dvp', Lang:t('command.dvp.help'), {}, false, function()
    local peds = GetAllPeds()
    for _, ped in ipairs(peds) do
        DeleteEntity(ped)
    end
end, 'admin')

-- Objects

Ascend.Commands.Add('dvo', Lang:t('command.dvo.help'), {}, false, function()
    local objects = GetAllObjects()
    for _, object in ipairs(objects) do
        DeleteEntity(object)
    end
end, 'admin')

-- Death

Ascend.Commands.Add('revive', 'Get a player up (Admin Only)', { { name = 'id', help = 'Player ID, empty: you' } }, false, function(source, args)
    if not Ascend.Functions.RevivePlayer(tonumber(args[1]) or source) then
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'admin')

Ascend.Commands.Add('coords', 'Show where you are, to write it in a script (Admin Only)', {}, false, function(source)
    local ped = GetPlayerPed(source)
    local coords = GetEntityCoords(ped)
    local text = ('vector4(%.2f, %.2f, %.2f, %.1f)'):format(coords.x, coords.y, coords.z, GetEntityHeading(ped) or 0.0)

    print(text)
    TriggerClientEvent('chat:addMessage', source, { args = { 'Coords', text } })
end, 'admin')

-- Money

Ascend.Commands.Add('givemoney', Lang:t('command.givemoney.help'), { { name = Lang:t('command.givemoney.params.id.name'), help = Lang:t('command.givemoney.params.id.help') }, { name = Lang:t('command.givemoney.params.moneytype.name'), help = Lang:t('command.givemoney.params.moneytype.help') }, { name = Lang:t('command.givemoney.params.amount.name'), help = Lang:t('command.givemoney.params.amount.help') } }, true, function(source, args)
    local Player = Ascend.Functions.GetPlayer(tonumber(args[1]))
    if Player then
        Player.Functions.AddMoney(tostring(args[2]), tonumber(args[3]), 'Admin give money')
    else
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'admin')

Ascend.Commands.Add('setmoney', Lang:t('command.setmoney.help'), { { name = Lang:t('command.setmoney.params.id.name'), help = Lang:t('command.setmoney.params.id.help') }, { name = Lang:t('command.setmoney.params.moneytype.name'), help = Lang:t('command.setmoney.params.moneytype.help') }, { name = Lang:t('command.setmoney.params.amount.name'), help = Lang:t('command.setmoney.params.amount.help') } }, true, function(source, args)
    local Player = Ascend.Functions.GetPlayer(tonumber(args[1]))
    if Player then
        Player.Functions.SetMoney(tostring(args[2]), tonumber(args[3]))
    else
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'admin')

-- Job

Ascend.Commands.Add('job', Lang:t('command.job.help'), {}, false, function(source)
    local Player = Ascend.Functions.GetPlayer(source)
    if not Player then return end
    local PlayerJob = Player.PlayerData.job
    TriggerClientEvent('Ascend:Notify', source, Lang:t('info.job_info', { value = PlayerJob.label, value2 = PlayerJob.grade.name, value3 = PlayerJob.onduty }))
end, 'user')

Ascend.Commands.Add('setjob', Lang:t('command.setjob.help'), { { name = Lang:t('command.setjob.params.id.name'), help = Lang:t('command.setjob.params.id.help') }, { name = Lang:t('command.setjob.params.job.name'), help = Lang:t('command.setjob.params.job.help') }, { name = Lang:t('command.setjob.params.grade.name'), help = Lang:t('command.setjob.params.grade.help') } }, true, function(source, args)
    local Player = Ascend.Functions.GetPlayer(tonumber(args[1]))
    if Player then
        Player.Functions.SetJob(tostring(args[2]), tonumber(args[3]))
    else
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'admin')

-- Gang

Ascend.Commands.Add('gang', Lang:t('command.gang.help'), {}, false, function(source)
    local Player = Ascend.Functions.GetPlayer(source)
    if not Player then return end
    local PlayerGang = Player.PlayerData.gang
    TriggerClientEvent('Ascend:Notify', source, Lang:t('info.gang_info', { value = PlayerGang.label, value2 = PlayerGang.grade.name }))
end, 'user')

Ascend.Commands.Add('setgang', Lang:t('command.setgang.help'), { { name = Lang:t('command.setgang.params.id.name'), help = Lang:t('command.setgang.params.id.help') }, { name = Lang:t('command.setgang.params.gang.name'), help = Lang:t('command.setgang.params.gang.help') }, { name = Lang:t('command.setgang.params.grade.name'), help = Lang:t('command.setgang.params.grade.help') } }, true, function(source, args)
    local Player = Ascend.Functions.GetPlayer(tonumber(args[1]))
    if Player then
        Player.Functions.SetGang(tostring(args[2]), tonumber(args[3]))
    else
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.not_online'), 'error')
    end
end, 'admin')

-- Out of Character Chat
Ascend.Commands.Add('ooc', Lang:t('command.ooc.help'), {}, false, function(source, args)
    local message = table.concat(args, ' ')
    local Players = Ascend.Functions.GetPlayers()
    local Player = Ascend.Functions.GetPlayer(source)
    local playerCoords = GetEntityCoords(GetPlayerPed(source))
    for _, v in pairs(Players) do
        if v == source then
            TriggerClientEvent('chat:addMessage', v, {
                color = Ascend.Config.Commands.OOCColor,
                multiline = true,
                args = { 'OOC | ' .. GetPlayerName(source), message }
            })
        elseif #(playerCoords - GetEntityCoords(GetPlayerPed(v))) < 20.0 then
            TriggerClientEvent('chat:addMessage', v, {
                color = Ascend.Config.Commands.OOCColor,
                multiline = true,
                args = { 'OOC | ' .. GetPlayerName(source), message }
            })
        elseif Ascend.Functions.HasPermission(v, 'admin') then
            if Ascend.Functions.IsOptin(v) then
                TriggerClientEvent('chat:addMessage', v, {
                    color = Ascend.Config.Commands.OOCColor,
                    multiline = true,
                    args = { 'Proximity OOC | ' .. GetPlayerName(source), message }
                })
                TriggerEvent('ascend-log:server:CreateLog', 'ooc', 'OOC', 'white', '**' .. GetPlayerName(source) .. '** (CitizenID: ' .. Player.PlayerData.citizenid .. ' | ID: ' .. source .. ') **Message:** ' .. message, false)
            end
        end
    end
end, 'user')

-- Me command

Ascend.Commands.Add('me', Lang:t('command.me.help'), { { name = Lang:t('command.me.params.message.name'), help = Lang:t('command.me.params.message.help') } }, false, function(source, args)
    if #args < 1 then
        TriggerClientEvent('Ascend:Notify', source, Lang:t('error.missing_args2'), 'error')
        return
    end
    local ped = GetPlayerPed(source)
    local pCoords = GetEntityCoords(ped)
    local msg = table.concat(args, ' '):gsub('[~<].-[>~]', '')
    local Players = Ascend.Functions.GetPlayers()
    for i = 1, #Players do
        local Player = Players[i]
        local target = GetPlayerPed(Player)
        local tCoords = GetEntityCoords(target)
        if target == ped or #(pCoords - tCoords) < 20 then
            TriggerClientEvent('Ascend:Command:ShowMe3D', Player, source, msg)
        end
    end
end, 'user')
