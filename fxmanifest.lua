fx_version 'cerulean'
game 'gta5'

author 'jonathan0626'
description 'ESX item packs with inventory previews and server-side claims'

dependency 'es_extended'
shared_script '@es_extended/imports.lua'
server_scripts {
    'config.lua',
    'server/packs.lua',
    'server/inventory.lua',
    'server/main.lua'
}
client_script 'client/main.lua'

ui_page 'html/index.html'
nui_callback_strict_mode 'true'
files {
    'html/index.html',
    'html/app.js',
    'html/style.css',
    'html/icons.js',
    'html/icons.svg',
    'html/crate.webp'
}
