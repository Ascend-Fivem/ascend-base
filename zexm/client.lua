-- The game side of zexm/server.lua: arriving, moving far away, vehicles, and being down.
local ZexM = ZexM
local NAME = GetCurrentResourceName()

Ascend.ZexM = {}

---@return boolean placed the character has a place, even behind the loading screen
local function isPlaced()
    local ped = PlayerPedId()
    if not ped or ped == 0 then return false end

    local coords = GetEntityCoords(ped)
    return math.abs(coords.x) > 1.0 or math.abs(coords.y) > 1.0
end

local function inWorld()
    if GetIsLoadingScreenActive() or ZexM.IsLoadingScreenShown and ZexM.IsLoadingScreenShown() then return false end
    return isPlaced()
end

-- Moving --------------------------------------------------------------------------------------------

---Moves the player, with their vehicle. Far away the ground comes after them: they're held until it is there.
---@param x number
---@param y number
---@param z number
---@param heading? number
function Ascend.ZexM.Teleport(x, y, z, heading)
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    local entity = vehicle and vehicle ~= 0 and vehicle or ped
    local from = GetEntityCoords(entity)
    local far = (from.x - x) ^ 2 + (from.y - y) ^ 2 > 100.0 ^ 2

    if far then FreezeEntityPosition(entity, true) end

    SetEntityCoords(entity, x + 0.0, y + 0.0, z + 0.0, false, false, false, false)
    if heading then SetEntityHeading(entity, heading + 0.0) end

    if not far then return end

    local timeout = GetGameTimer() + 8000
    repeat Wait(50) until HasCollisionLoadedAroundEntity(entity) == true or GetGameTimer() > timeout

    FreezeEntityPosition(entity, false)
end

---@return number? z the ground at this point, searched from top to bottom
function Ascend.ZexM.GroundAt(x, y)
    for _, height in ipairs({ 1000.0, 600.0, 300.0, 150.0, 75.0, 25.0 }) do
        local found, z = GetGroundZFor_3dCoord(x + 0.0, y + 0.0, height, false)
        if found then return z end
    end
end

-- Arriving ------------------------------------------------------------------------------------------

local arrived = false
local joining = not inWorld() -- false: the resource was restarted while they play, they stay where they are
-- Without AutoLogin the choice of the character is on the screen: the loading screen must go.
local held = joining and Ascend.Config.ZexM.AutoLogin and ZexM.HoldArrival and ZexM.HoldArrival(NAME, 60)

local function release()
    if held then ZexM.ReleaseArrival(NAME) end
    held = false
end

RegisterNetEvent('ascend-base:zexm:arrival', function(place, start)
    if arrived then return end
    arrived = true

    if joining and (Ascend.Config.ZexM.AutoLogin or not inWorld()) then
        -- ZexM puts them there behind the loading screen, or at the second place if the first one has no ground.
        local setArrivalPoint = ZexMSetArrivalPoint or SixMSetArrivalPoint

        if setArrivalPoint then
            setArrivalPoint(place.x, place.y, place.z, place.h, start.x, start.y, start.z, start.h)
        end

        release()
        while not inWorld() do Wait(100) end

        local coords = GetEntityCoords(PlayerPedId())
        local function near(point) return (coords.x - point.x) ^ 2 + (coords.y - point.y) ^ 2 < 50.0 ^ 2 end

        if not near(place) and not near(start) then Ascend.ZexM.Teleport(place.x, place.y, place.z, place.h) end
    end

    release()
    TriggerServerEvent('ascend-base:zexm:placed')
    TriggerServerEvent('Ascend:Server:OnPlayerLoaded')
end)

-- Asked again while there's no answer: the first message can be lost.
CreateThread(function()
    while not arrived do
        TriggerServerEvent('ascend-base:zexm:ready', inWorld())
        Wait(5000)
    end
end)

-- Death ---------------------------------------------------------------------------------------------
-- The events zex:onDeath, zex:onDeathText and zex:onRespawn are those zex_death (the death screen), ox_inventory and
-- zex_character listen to. Without zex_death, the text is shown here.

local KEY = 38 -- E
local down

function Ascend.Functions.IsDead() return down ~= nil end

local function stopDeath(place)
    if not down then return end

    down = nil
    exports[NAME]:HideText()
    TriggerEvent('zex:onRespawn', place)
end

RegisterNetEvent('ascend-base:zexm:death', function(keyAfter, autoAfter)
    if down then return end

    local death = {}
    down = death

    TriggerEvent('zex:onDeath', { mode = 'location', key = KEY, keyAfter = keyAfter, autoAfter = autoAfter })

    local start, lastText, lastAsked = GetGameTimer(), nil, -1000

    while down == death do
        local now = GetGameTimer()
        local waited = (now - start) / 1000
        local canAsk = waited >= keyAfter
        local text, parts

        if not canAsk then
            text = Lang:t('zexm.death_wait', { value = math.ceil(keyAfter - waited) })
        elseif autoAfter > 0 then
            local left = math.max(0, math.ceil(autoAfter - waited))
            text = Lang:t('zexm.death_key_auto', { key = 'E', value = left })
            parts = Lang:t('zexm.death_key_auto', { key = '\1', value = left })
        else
            text, parts = Lang:t('zexm.death_key', { key = 'E' }), Lang:t('zexm.death_key', { key = '\1' })
        end

        if text ~= lastText then
            lastText = text
            -- On ZexM TriggerEvent says if the event was cancelled: zex_death shows it, then.
            if not TriggerEvent('zex:onDeathText', text, Lang:t('zexm.death_title'), parts, parts and 'E') then
                exports[NAME]:DrawText(text, 'top')
            end
        end

        if canAsk and now - lastAsked >= 1000 and not IsNuiFocused() and IsControlJustPressed(0, KEY) then
            lastAsked = now
            TriggerServerEvent('ascend-base:zexm:respawn')
        end

        Wait(0)
    end
end)

RegisterNetEvent('ascend-base:zexm:up', function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    stopDeath({ x = coords.x, y = coords.y, z = coords.z, h = GetEntityHeading(ped) })
end)

local reviving = false

RegisterNetEvent('ascend-base:zexm:revive', function(place)
    if reviving then return end
    reviving = true

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local to = place or { x = coords.x, y = coords.y, z = coords.z, h = GetEntityHeading(ped) }

    if place then
        DoScreenFadeOut(300)
        Wait(400)
    end

    if IsEntityDead(ped) or IsPlayerDead(PlayerId()) then
        NetworkResurrectLocalPlayer(to.x + 0.0, to.y + 0.0, to.z + 0.0, (to.h or 0.0) + 0.0, true, false)
    end

    ped = PlayerPedId()
    ClearPedTasksImmediately(ped)

    local max = GetEntityMaxHealth(ped)
    SetEntityHealth(ped, max and max > 0 and max or 200)

    if place then
        FreezeEntityPosition(ped, true)

        local timeout = GetGameTimer() + 8000
        repeat Wait(50) until HasCollisionLoadedAroundEntity(ped) == true or GetGameTimer() > timeout

        FreezeEntityPosition(ped, false)
    end

    stopDeath(to)
    if place then DoScreenFadeIn(500) end
    reviving = false
end)

AddEventHandler('onClientResourceStop', function(resource)
    if resource == NAME and reviving then
        FreezeEntityPosition(PlayerPedId(), false)
        DoScreenFadeIn(0)
    end
end)

-- For a HUD made for qb-core. ZexM writes a warning for each event no script declared, and there may be no such HUD.
RegisterNetEvent('hud:client:UpdateNeeds')
RegisterNetEvent('hud:client:OnMoneyChange')

-- Vehicles ------------------------------------------------------------------------------------------

---The names ZexM can spawn that begin like this one.
---@param name string
---@return string[]
local function similarVehicles(name)
    local found = {}

    for _, model in ipairs(ZexM.Vehicles and ZexM.Vehicles() or {}) do
        if model:find(name:lower():sub(1, 4), 1, true) == 1 and not model:find('_preset%d*$') then
            found[#found + 1] = model
            if #found == 5 then break end
        end
    end

    return found
end

---@param model string | number
---@param coords? vector3 | vector4 | table
---@param warp? boolean
---@return number? vehicle
---@return string? problem
function Ascend.ZexM.SpawnVehicle(model, coords, warp)
    local ped = PlayerPedId()
    local hash = type(model) == 'string' and GetHashKey(model) or model

    if IsModelInCdimage(hash) == false or IsModelAVehicle(hash) == false then
        local similar = type(model) == 'string' and similarVehicles(model) or {}

        return nil, #similar > 0 and Lang:t('zexm.unknown_vehicle_close', { value = model, names = table.concat(similar, ', ') })
            or Lang:t('zexm.unknown_vehicle', { value = model })
    end

    RequestModel(hash)

    -- A slow PC reads a vehicle for a long time.
    local timeout = GetGameTimer() + 25000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > timeout then
            SetModelAsNoLongerNeeded(hash)
            return nil, Lang:t('zexm.vehicle_failed')
        end
        Wait(50)
    end

    local heading = coords and (coords.w or coords.h or coords.heading) or GetEntityHeading(ped)
    coords = coords or GetEntityCoords(ped)

    local found, ground = GetGroundZFor_3dCoord(coords.x + 0.0, coords.y + 0.0, coords.z + 3.0, false)
    local z = found and math.abs(ground - coords.z) < 20.0 and ground or coords.z - 1.0
    local vehicle, problem = CreateVehicle(hash, coords.x + 0.0, coords.y + 0.0, z + 0.0, heading + 0.0, true, false)

    SetModelAsNoLongerNeeded(hash)

    if not vehicle or vehicle == 0 then
        return nil, ('%s %s'):format(Lang:t('zexm.vehicle_failed'), type(problem) == 'string' and problem or '')
    end

    SetVehicleOnGroundProperly(vehicle)
    if warp then SetPedIntoVehicle(ped, vehicle, -1) end

    return vehicle
end

---The number the server and the other players know this vehicle by.
---@param vehicle number
---@return number? netId
function Ascend.ZexM.GetNetworkId(vehicle)
    local timeout = GetGameTimer() + 5000

    while GetGameTimer() < timeout do
        local id = ZexM.GetVehicleNetworkId and ZexM.GetVehicleNetworkId(vehicle) or 0
        if id ~= 0 then return id end
        Wait(50)
    end
end

Ascend.Functions.CreateClientCallback('ascend-base:zexm:spawnVehicle', function(cb, model, coords, warp)
    local vehicle, problem = Ascend.ZexM.SpawnVehicle(model, coords, warp)

    if not vehicle then
        Ascend.Functions.Notify(problem, 'error')
        return cb(nil)
    end

    cb(Ascend.ZexM.GetNetworkId(vehicle))
end)

---The vehicle to delete: theirs, or the closest one. One the server doesn't know is deleted here.
Ascend.Functions.CreateClientCallback('ascend-base:zexm:findVehicle', function(cb)
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)

    if not vehicle or vehicle == 0 then
        local distance
        vehicle, distance = Ascend.Functions.GetClosestVehicle()
        if vehicle == -1 or distance > 6.0 then return cb(nil) end
    end

    local id = ZexM.GetVehicleNetworkId and ZexM.GetVehicleNetworkId(vehicle) or 0
    if id ~= 0 then return cb(id) end

    DeleteVehicle(vehicle)
    cb(nil)
end)

for _, name in ipairs({ 'IsDead' }) do exports(name, Ascend.Functions[name]) end
