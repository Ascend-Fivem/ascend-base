-- Items are defined in ox_inventory: data/items.lua for items, data/weapons.lua for weapons,
-- attachments and ammo. This builds the QBCore-style Ascend.Shared.Items table from those files
-- for resources that still read it. Add or change items in ox_inventory, not here.

---Mirrors ox_inventory's rule for giving an item a use action (modules/items/shared.lua).
---@param data table
---@return boolean
local function isUseable(data)
    if data.consume ~= nil then return true end

    local client, server = data.client or {}, data.server or {}

    return client.status ~= nil or client.usetime ~= nil or client.export ~= nil or server.export ~= nil
end

local items = {}

for name, data in pairs(dofile('@ox_inventory.data.items')) do
    items[name] = {
        name = name,
        label = data.label,
        weight = data.weight or 0,
        type = 'item',
        image = data.client?.image or ('%s.png'):format(name),
        unique = data.stack == false,
        useable = isUseable(data),
        shouldClose = data.close ~= false,
        description = data.description,
    }
end

-- ox_inventory's data/weapons.lua groups, with the item type each becomes.
local weaponGroups = {
    Weapons = 'weapon',
    Components = 'component',
    Ammo = 'ammo',
    Tints = 'tint',
}

for group, list in pairs(dofile('@ox_inventory.data.weapons')) do
    local itemType = weaponGroups[group]

    if itemType then
        for oxName, data in pairs(list) do
            local name = oxName:lower()

            -- stack and close follow ox_inventory's defaults for weapon data (modules/items/shared.lua)
            items[name] = {
                name = name,
                label = data.label,
                weight = data.weight or 0,
                type = itemType,
                ammotype = data.ammoname,
                image = data.client?.image or ('%s.png'):format(oxName),
                unique = itemType == 'weapon' and not data.throwable,
                useable = false,
                shouldClose = itemType == 'ammo',
                description = data.description,
            }
        end
    end
end

Ascend.Shared.Items = items
