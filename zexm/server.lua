-- What a FiveM server gets from other resources or from the game, done here for ZexM: loading the character of a
-- player when they join, where they arrive, their name, and getting up after a death.
local Config = Ascend.Config.ZexM
local ZexM = ZexM

Ascend.ZexM = { ready = false }

-- Database ------------------------------------------------------------------------------------------

---Creates the missing tables (ascend.sql). Nothing that exists is changed.
local function setupDatabase()
    local sql = LoadResourceFile(GetCurrentResourceName(), 'ascend.sql') or ''

    for query in sql:gmatch('CREATE TABLE.-;') do
        MySQL.query.await(query)
    end

    -- The characters made with zexframework keep their name and their look: zex_character reads its own table without ZEX.
    -- Copied once per player, the table of ZEX is only read.
    if Config.KeepZexCharacters and MySQL.scalar.await([[SELECT COUNT(*) FROM information_schema.TABLES
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'zex_characters']]) > 0 then
        MySQL.query.await([[CREATE TABLE IF NOT EXISTS zex_character (
            identifier VARCHAR(64) NOT NULL PRIMARY KEY,
            firstname VARCHAR(64) NOT NULL DEFAULT '', lastname VARCHAR(64) NOT NULL DEFAULT '',
            dateofbirth VARCHAR(10) NOT NULL DEFAULT '', sex VARCHAR(1) NOT NULL DEFAULT 'm',
            skin LONGTEXT NULL
        ) DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci]])
        MySQL.query.await([[INSERT IGNORE INTO zex_character (identifier, firstname, lastname, dateofbirth, sex, skin)
            SELECT identifier, firstname, lastname, dateofbirth, sex, skin FROM zex_characters
            WHERE skin IS NOT NULL ORDER BY last_seen DESC]])
    end
end

MySQL.ready(function()
    local success, problem = pcall(setupDatabase)

    if not success then
        return Ascend.ShowError('ascend-base', ('the tables could not be made, nobody can load: %s'):format(problem))
    end

    Ascend.ZexM.ready = true
end)

exports('IsDatabaseReady', function() return Ascend.ZexM.ready end)

-- Position ------------------------------------------------------------------------------------------

---Players whose game has put them in the world. Before that, their place means nothing.
---@type table<number, true?>
local placed = {}

---Where a player is, or nil if the server doesn't know.
---@param source number
---@return { x: number, y: number, z: number, h: number }?
local function readPosition(source)
    if not placed[source] then return end

    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return end

    local coords = GetEntityCoords(ped)
    if not coords or math.abs(coords.x) < 1.0 and math.abs(coords.y) < 1.0 then return end

    return { x = coords.x, y = coords.y, z = coords.z, h = GetEntityHeading(ped) or 0.0 }
end

---Keeps the last known place in PlayerData, so it's still there once the player has left.
---@param source number
function Ascend.ZexM.UpdatePosition(source)
    local player = Ascend.Players[source]
    local position = player and readPosition(source)

    if position then player.PlayerData.position = position end
end

CreateThread(function()
    while true do
        Wait(5000)
        for source in pairs(Ascend.Players) do Ascend.ZexM.UpdatePosition(source) end
    end
end)

---@param position table?
local function toPlace(position)
    if type(position) ~= 'table' and type(position) ~= 'vector4' then return end

    local x, y, z = tonumber(position.x), tonumber(position.y), tonumber(position.z)
    if not x or not y or not z or math.abs(x) < 1.0 and math.abs(y) < 1.0 then return end

    return { x = x, y = y, z = z, h = tonumber(position.h or position.w) or 0.0 }
end

local function allowTeleport(source, place)
    if ZexM.AllowPlayerTeleport then ZexM.AllowPlayerTeleport(source, place.x, place.y, place.z) end
end

Ascend.ZexM.AllowTeleport = allowTeleport

-- Joining -------------------------------------------------------------------------------------------

---@type table<number, true?>
local loading = {}

---The name typed on the screen of zex_character becomes the name of the character.
---@param source number
---@param identity { firstname: string, lastname: string, dateofbirth: string, sex: string }?
local function applyIdentity(source, identity)
    local player = Ascend.Players[source]
    if not player or type(identity) ~= 'table' or not identity.firstname then return end

    local charinfo = player.PlayerData.charinfo
    charinfo.firstname = identity.firstname
    charinfo.lastname = identity.lastname
    charinfo.birthdate = identity.dateofbirth
    charinfo.gender = identity.sex == 'f' and 1 or 0

    player.Functions.SetPlayerData('charinfo', charinfo)
    TriggerEvent('Ascend:Server:OnIdentityUpdate', source, charinfo)
end

AddEventHandler('zex_character:created', applyIdentity)

---@param source number
local function readIdentity(source)
    if GetResourceState('zex_character') ~= 'started' then return end

    local success, identity = pcall(function() return exports.zex_character:GetCharacter(source) end)

    if success then applyIdentity(source, identity) end
end

---@param source number
local function giveStarterItems(source)
    local timeout = GetGameTimer() + 60000

    while GetGameTimer() < timeout and Ascend.Players[source] do
        if GetResourceState('ox_inventory') == 'started' and exports.ox_inventory:GetInventory(source) then
            for _, starter in pairs(Ascend.Shared.StarterItems) do
                pcall(function() exports.ox_inventory:AddItem(source, starter.item, starter.amount) end)
            end

            return
        end

        Wait(1000)
    end
end

---Loads the last character of this player, or makes their first one.
---@param source number
---@return boolean? loaded
local function loadCharacter(source)
    local license = Ascend.Functions.GetIdentifier(source, 'license')

    if not license then
        DropPlayer(source, Lang:t('error.no_valid_license'))
        return
    end

    local banned, reason = Ascend.Functions.IsPlayerBanned(source)

    if banned then
        DropPlayer(source, reason)
        return
    end

    -- After a cut, a game comes back under another number before the server saw it leave: the old one is saved and closed.
    for other, player in pairs(Ascend.Players) do
        if other ~= source and player.PlayerData.license == license then
            Ascend.Player.Logout(other)
            DropPlayer(other, Lang:t('error.duplicate_license'))
            Wait(500)
            break
        end
    end

    local citizenid = MySQL.scalar.await('SELECT citizenid FROM players WHERE license = ? ORDER BY last_updated DESC LIMIT 1', { license })
    local newData = not citizenid and { cid = 1, charinfo = { firstname = GetPlayerName(source), lastname = '' } } or nil

    if not Ascend.Player.Login(source, citizenid, newData) then return end

    if not GetPlayerName(source) then
        Ascend.Player.Logout(source)
        return
    end

    Ascend.Commands.Refresh(source)
    CreateThread(function() readIdentity(source) end)

    if not citizenid then CreateThread(function() giveStarterItems(source) end) end

    return true
end

---@param source number
---@param inWorld boolean their game never left the world: the resource was restarted
local function sendArrival(source, inWorld)
    local player = Ascend.Players[source]
    local start = toPlace(Ascend.Config.DefaultSpawn)
    local metadata = player.PlayerData.metadata
    local place = toPlace(player.PlayerData.position) or start

    -- They left while they were down: same thing as getting up.
    if metadata.isdead and not inWorld then
        place = Config.Death.Enabled and Ascend.ZexM.NearestPlace(place) or start
        player.Functions.SetMetaData('isdead', false)
    end

    player.Functions.UpdateClient()
    Ascend.ZexM.SendShared(source)
    allowTeleport(source, place)
    TriggerClientEvent('ascend-base:zexm:arrival', source, place, start)
end

RegisterNetEvent('ascend-base:zexm:ready', function(inWorld)
    local src = source

    if loading[src] or not Config.AutoLogin and not Ascend.Players[src] then return end

    loading[src] = true

    local success, problem = pcall(function()
        while not Ascend.ZexM.ready do
            Wait(250)
            if not GetPlayerName(src) then return end
        end

        if Ascend.Players[src] or loadCharacter(src) then sendArrival(src, inWorld == true) end
    end)

    loading[src] = nil

    if not success then
        Ascend.ShowError('ascend-base', ('the character of player %s could not be loaded: %s'):format(src, problem))
    end
end, { debit = 2 })

RegisterNetEvent('ascend-base:zexm:placed', function()
    if Ascend.Players[source] then placed[source] = true end
end, { debit = 2 })

-- Death ---------------------------------------------------------------------------------------------

---@type table<number, { at: number, reviving?: boolean }?>
local deaths = {}

---@type table<number, number?> how many times in a row the server read them dead
local seen = {}

---@param coords { x: number, y: number, z: number }
function Ascend.ZexM.NearestPlace(coords)
    local best, closest

    for _, place in ipairs(Config.Death.Places) do
        local distance = (place.x - coords.x) ^ 2 + (place.y - coords.y) ^ 2 + (place.z - coords.z) ^ 2
        if not closest or distance < closest then best, closest = place, distance end
    end

    return toPlace(best or Ascend.Config.DefaultSpawn)
end

---@param source number
---@return boolean? dead nil if the server can't tell
local function isDead(source)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return end

    return (GetEntityHealth(ped) or 0) <= 0
end

---@param source number
local function setAlive(source)
    deaths[source], seen[source] = nil, nil

    local player = Ascend.Players[source]
    if player then player.Functions.SetMetaData('isdead', false) end

    TriggerEvent('Ascend:Server:OnPlayerRevived', source)
end

---Gets a player up.
---@param source number
---@param place? { x: number, y: number, z: number, h?: number } where they are if it isn't given
---@return boolean
function Ascend.Functions.RevivePlayer(source, place)
    source = tonumber(source)
    if not source or not Ascend.Players[source] then return false end

    local death = deaths[source] or { at = GetGameTimer() }
    if death.reviving then return true end

    deaths[source] = death
    death.reviving = true

    CreateThread(function()
        -- The first message can come while their game is busy: it's sent again until the server sees them up.
        for _ = 1, 5 do
            if place then allowTeleport(source, place) end
            TriggerClientEvent('ascend-base:zexm:revive', source, place)

            local timeout = GetGameTimer() + 3000
            while GetGameTimer() < timeout do
                Wait(250)
                if deaths[source] ~= death then return end
                if isDead(source) == false then return setAlive(source) end
            end
        end

        death.reviving = false
    end)

    return true
end

exports('RevivePlayer', Ascend.Functions.RevivePlayer)
exports('IsPlayerDead', function(source) return deaths[tonumber(source)] ~= nil end)

---@param source number
local function respawn(source)
    local ped = GetPlayerPed(source)
    Ascend.Functions.RevivePlayer(source, Ascend.ZexM.NearestPlace(GetEntityCoords(ped)))
end

RegisterNetEvent('ascend-base:zexm:respawn', function()
    local src = source
    local death = deaths[src]

    if not death or death.reviving or GetGameTimer() - death.at < Config.Death.KeyAfter * 1000 then return end

    respawn(src)
end, { debit = 2 })

if Config.Death.Enabled then
    CreateThread(function()
        while true do
            Wait(500)

            for source, player in pairs(Ascend.Players) do
                local dead = placed[source] and isDead(source)
                local death = deaths[source]

                if dead and not death then
                    seen[source] = (seen[source] or 0) + 1

                    if seen[source] >= 2 then
                        deaths[source] = { at = GetGameTimer() }
                        player.Functions.SetMetaData('isdead', true)
                        TriggerClientEvent('ascend-base:zexm:death', source, Config.Death.KeyAfter, Config.Death.AutoAfter)
                        TriggerEvent('Ascend:Server:OnPlayerDied', source)
                    end
                elseif dead == false then
                    seen[source] = nil

                    -- Another script got them up.
                    if death and not death.reviving then
                        setAlive(source)
                        TriggerClientEvent('ascend-base:zexm:up', source)
                    end
                elseif death and not death.reviving and Config.Death.AutoAfter > 0
                    and GetGameTimer() - death.at >= Config.Death.AutoAfter * 1000 then
                    respawn(source)
                end
            end
        end
    end)
end

-- Leaving -------------------------------------------------------------------------------------------

AddEventHandler('Ascend:Server:OnPlayerUnload', function(source)
    placed[source], deaths[source], seen[source] = nil, nil, nil
end)

-- Shared data ---------------------------------------------------------------------------------------
-- The game of a player already has the files of shared/. Only what scripts added, changed or removed since the start is
-- sent: the whole table has functions and numbered keys, which don't survive the trip on ZexM.

local original = {}

for _, namespace in ipairs({ 'Items', 'Jobs', 'Gangs' }) do
    original[namespace] = {}
    for key, value in pairs(Ascend.Shared[namespace]) do original[namespace][key] = value end
end

---@param source number
function Ascend.ZexM.SendShared(source)
    for namespace, entries in pairs(original) do
        local current = Ascend.Shared[namespace]

        for key, value in pairs(current) do
            if entries[key] ~= value then
                TriggerClientEvent('Ascend:Client:OnSharedUpdate', source, namespace, key, value)
            end
        end

        for key in pairs(entries) do
            if current[key] == nil then
                TriggerClientEvent('Ascend:Client:OnSharedUpdate', source, namespace, key, nil)
            end
        end
    end
end

-- Vehicles ------------------------------------------------------------------------------------------

---Every vehicle the server knows: { id, model, x, y, z, owner, ... }
function Ascend.ZexM.GetVehicles()
    return ZexM.GetNetworkVehicles and ZexM.GetNetworkVehicles() or {}
end

---@param id number network id
function Ascend.ZexM.DeleteVehicle(id)
    return ZexM.DeleteNetworkEntity ~= nil and ZexM.DeleteNetworkEntity(id) == true
end
