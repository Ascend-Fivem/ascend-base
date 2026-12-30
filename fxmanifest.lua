fx_version 'cerulean'
game 'gta6'
lua54 'yes'
author 'Sanyo'
description 'Core resource for the framework, contains all the core functionality and features for sixm needs'
version '0.0.1'

shared_scripts {
    'bridge/qb/shared/*.lua', -- keep first, see the note in bridge/qb/shared/qb-core.lua
    'config.lua',
    'shared/locale.lua',
    'locale/en.lua',
    'locale/*.lua',
    'shared/main.lua',
    'shared/functions.lua',
    'shared/items.lua',
    'shared/jobs.lua',
    'shared/vehicles.lua',
    'shared/gangs.lua',
    'shared/weapons.lua',
    'shared/locations.lua'
}

client_scripts {
    'zexm/natives.lua',
    'client/functions.lua',
    'zexm/client.lua',
    'client/loops.lua',
    'client/events.lua',
    'client/drawtext.lua',
    'bridge/qb/client/*.lua',
    'bridge/zex/client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/functions.lua',
    'server/player.lua',
    'zexm/server.lua',
    'server/events.lua',
    'server/commands.lua',
    'server/exports.lua',
    'server/debug.lua',
    'bridge/qb/server/*.lua'
}

ui_page 'html/index.html'

files {
    'bridge/qb/names.lua',
    'html/index.html',
    'html/css/style.css',
    'html/css/drawtext.css',
    'html/js/*.js'
}

dependency 'oxmysql'

provide 'qb-core'
