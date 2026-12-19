-- Add or change (a) method(s) in the Ascend.Functions table
local function SetMethod(methodName, handler)
    if type(methodName) ~= 'string' then
        return false, 'invalid_method_name'
    end
    if Ascend.Functions[methodName] ~= nil then
        return false, 'method_exists'
    end
    Ascend.Functions[methodName] = handler
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.SetMethod = SetMethod
exports('SetMethod', SetMethod)

-- Add or change (a) field(s) in the Ascend table
local function SetField(fieldName, data)
    if type(fieldName) ~= 'string' then
        return false, 'invalid_field_name'
    end
    if Ascend[fieldName] ~= nil then
        return false, 'field_exists'
    end
    Ascend[fieldName] = data
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.SetField = SetField
exports('SetField', SetField)

-- Single add job function which should only be used if you planning on adding a single job
local function AddJob(jobName, job)
    if type(jobName) ~= 'string' then
        return false, 'invalid_job_name'
    end

    if Ascend.Shared.Jobs[jobName] then
        return false, 'job_exists'
    end

    Ascend.Shared.Jobs[jobName] = job

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Jobs', jobName, job)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.AddJob = AddJob
exports('AddJob', AddJob)

-- Multiple Add Jobs
local function AddJobs(jobs)
    for key, value in pairs(jobs) do
        if type(key) ~= 'string' then return false, 'invalid_job_name', value end
        if Ascend.Shared.Jobs[key] then return false, 'job_exists', value end
    end
    for key, value in pairs(jobs) do
        Ascend.Shared.Jobs[key] = value
    end
    TriggerClientEvent('Ascend:Client:OnSharedUpdateMultiple', -1, 'Jobs', jobs)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success', nil
end

Ascend.Functions.AddJobs = AddJobs
exports('AddJobs', AddJobs)

-- Single Remove Job
local function RemoveJob(jobName)
    if type(jobName) ~= 'string' then
        return false, 'invalid_job_name'
    end

    if not Ascend.Shared.Jobs[jobName] then
        return false, 'job_not_exists'
    end

    Ascend.Shared.Jobs[jobName] = nil

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Jobs', jobName, nil)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.RemoveJob = RemoveJob
exports('RemoveJob', RemoveJob)

-- Single Update Job
local function UpdateJob(jobName, job)
    if type(jobName) ~= 'string' then
        return false, 'invalid_job_name'
    end

    if not Ascend.Shared.Jobs[jobName] then
        return false, 'job_not_exists'
    end

    Ascend.Shared.Jobs[jobName] = job

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Jobs', jobName, job)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.UpdateJob = UpdateJob
exports('UpdateJob', UpdateJob)

-- Items are defined in ox_inventory/data/items.lua, which can't change at runtime. The item exports
-- below only change the Ascend.Shared.Items mirror, so they warn whenever they're used.
local mirrorOnlyWarning = "%s used %s for '%s'. Only Ascend.Shared.Items changed: "
    .. 'define items in ox_inventory/data/items.lua.'

---@param exportName string
---@param itemName string
local function warnMirrorOnly(exportName, itemName)
    lib.print.warn(mirrorOnlyWarning:format(GetInvokingResource() or GetCurrentResourceName(), exportName, itemName))
end

-- Single add item
---@deprecated Define items in ox_inventory/data/items.lua instead.
local function AddItem(itemName, item)
    if type(itemName) ~= 'string' then
        return false, 'invalid_item_name'
    end

    if Ascend.Shared.Items[itemName] then
        return false, 'item_exists'
    end

    Ascend.Shared.Items[itemName] = item
    warnMirrorOnly('AddItem', itemName)

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Items', itemName, item)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.AddItem = AddItem
exports('AddItem', AddItem)

-- Single update item
---@deprecated Change items in ox_inventory/data/items.lua instead.
local function UpdateItem(itemName, item)
    if type(itemName) ~= 'string' then
        return false, 'invalid_item_name'
    end
    if not Ascend.Shared.Items[itemName] then
        return false, 'item_not_exists'
    end
    Ascend.Shared.Items[itemName] = item
    warnMirrorOnly('UpdateItem', itemName)
    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Items', itemName, item)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.UpdateItem = UpdateItem
exports('UpdateItem', UpdateItem)

-- Multiple Add Items
---@deprecated Define items in ox_inventory/data/items.lua instead.
local function AddItems(items)
    for key, value in pairs(items) do
        if type(key) ~= 'string' then return false, 'invalid_item_name', value end
        if Ascend.Shared.Items[key] then return false, 'item_exists', value end
    end
    local names = {}
    for key, value in pairs(items) do
        Ascend.Shared.Items[key] = value
        names[#names + 1] = key
    end
    warnMirrorOnly('AddItems', table.concat(names, ', '))
    TriggerClientEvent('Ascend:Client:OnSharedUpdateMultiple', -1, 'Items', items)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success', nil
end

Ascend.Functions.AddItems = AddItems
exports('AddItems', AddItems)

-- Single Remove Item
---@deprecated Remove items from ox_inventory/data/items.lua instead.
local function RemoveItem(itemName)
    if type(itemName) ~= 'string' then
        return false, 'invalid_item_name'
    end

    if not Ascend.Shared.Items[itemName] then
        return false, 'item_not_exists'
    end

    Ascend.Shared.Items[itemName] = nil
    warnMirrorOnly('RemoveItem', itemName)

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Items', itemName, nil)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.RemoveItem = RemoveItem
exports('RemoveItem', RemoveItem)

-- Single Add Gang
local function AddGang(gangName, gang)
    if type(gangName) ~= 'string' then
        return false, 'invalid_gang_name'
    end

    if Ascend.Shared.Gangs[gangName] then
        return false, 'gang_exists'
    end

    Ascend.Shared.Gangs[gangName] = gang

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Gangs', gangName, gang)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.AddGang = AddGang
exports('AddGang', AddGang)

-- Multiple Add Gangs
local function AddGangs(gangs)
    for key, value in pairs(gangs) do
        if type(key) ~= 'string' then return false, 'invalid_gang_name', value end
        if Ascend.Shared.Gangs[key] then return false, 'gang_exists', value end
    end
    for key, value in pairs(gangs) do
        Ascend.Shared.Gangs[key] = value
    end
    TriggerClientEvent('Ascend:Client:OnSharedUpdateMultiple', -1, 'Gangs', gangs)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success', nil
end

Ascend.Functions.AddGangs = AddGangs
exports('AddGangs', AddGangs)

-- Single Remove Gang
local function RemoveGang(gangName)
    if type(gangName) ~= 'string' then
        return false, 'invalid_gang_name'
    end

    if not Ascend.Shared.Gangs[gangName] then
        return false, 'gang_not_exists'
    end

    Ascend.Shared.Gangs[gangName] = nil

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Gangs', gangName, nil)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.RemoveGang = RemoveGang
exports('RemoveGang', RemoveGang)

-- Single Update Gang
local function UpdateGang(gangName, gang)
    if type(gangName) ~= 'string' then
        return false, 'invalid_gang_name'
    end

    if not Ascend.Shared.Gangs[gangName] then
        return false, 'gang_not_exists'
    end

    Ascend.Shared.Gangs[gangName] = gang

    TriggerClientEvent('Ascend:Client:OnSharedUpdate', -1, 'Gangs', gangName, gang)
    TriggerEvent('Ascend:Server:UpdateObject')
    return true, 'success'
end

Ascend.Functions.UpdateGang = UpdateGang
exports('UpdateGang', UpdateGang)

local resourceName = GetCurrentResourceName()
local function GetCoreVersion(InvokingResource)
    local resourceVersion = GetResourceMetadata(resourceName, 'version')
    if InvokingResource and InvokingResource ~= '' then
        print(('%s called Ascend version check: %s'):format(InvokingResource or 'Unknown Resource', resourceVersion))
    end
    return resourceVersion
end

Ascend.Functions.GetCoreVersion = GetCoreVersion
exports('GetCoreVersion', GetCoreVersion)

local function ExploitBan(playerId, origin)
    local name = GetPlayerName(playerId)
    MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
        name,
        Ascend.Functions.GetIdentifier(playerId, 'license'),
        Ascend.Functions.GetIdentifier(playerId, 'discord'),
        Ascend.Functions.GetIdentifier(playerId, 'ip'),
        origin,
        2147483647,
        'Anti Cheat'
    })
    DropPlayer(playerId, Lang:t('info.exploit_banned', { discord = Ascend.Config.Server.Discord }))
    TriggerEvent('ascend-log:server:CreateLog', 'anticheat', 'Anti-Cheat', 'red', name .. ' has been banned for exploiting ' .. origin, true)
end

exports('ExploitBan', ExploitBan)
