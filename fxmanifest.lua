fx_version 'adamant'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

lua54 'yes'

author 'Madd'
description 'Chat System'
version '1.0.0'

shared_scripts {
    'config.lua',
    'framework.lua',
}

server_scripts {
    'server/*.lua',
}

client_scripts {
    'client/*.lua',
}

files {
    'ui/dist/index.html',
    'ui/dist/assets/*',
    'ui/dist/fonts/*',
    'ui/dist/*',
}

ui_page 'ui/dist/index.html'
