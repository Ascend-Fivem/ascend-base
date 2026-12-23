local ascendName = GetCurrentResourceName()
local qbName = ascendName:gsub('^ascend%-', 'qb-')

local resourceExports = exports

exports = setmetatable({}, {
    __index = function(_, resource)
        return resourceExports[resource]
    end,

    __call = function(_, name, fn)
        resourceExports(name, fn)

        AddEventHandler(('__cfx_export_%s_%s'):format(qbName, name), function(setCB)
            setCB(fn)
        end)
    end,
})

local registerNetEvent = RegisterNetEvent

-- Both names share one handler, so `source` and the handler's own checks work the same for each.
function RegisterNetEvent(name, handler)
    if name:find('^ascend%-') and not name:find('^ascend%-base:') then
        registerNetEvent((name:gsub('^ascend%-', 'qb-')), handler)
    end

    return registerNetEvent(name, handler)
end

RegisterServerEvent = RegisterNetEvent
