fx_version 'cerulean'
game 'gta5'

author 'UVIM'
description 'Under-Vehicle Inspection Mirror'
version '1.0.0'

ui_page 'ui/index.html'

shared_scripts {
    'shared/constants.lua',
    'shared/slots.lua',
    'config/shared.lua',
    'config/vehicles.lua'
}

client_scripts {
    'client/vehicle.lua',
    'client/animation.lua',
    'client/nui.lua',
    'client/inspection.lua',
    'client/placement.lua',
    'client/removal.lua',
    'client/target.lua',
    'client/debug.lua',
    'client/main.lua'
}

optional_dependencies {
    'qb-target',
    'ox_target'
}

server_scripts {
    'shared/weighted.lua',
    'shared/sanitize.lua',
    'config/objects.lua',
    'server/ownership.lua',
    'server/registry.lua',
    'server/generation.lua',
    'server/persistence.lua',
    'server/security.lua',
    'server/api.lua',
    'server/debug.lua',
    'server/main.lua'
}

files {
    'ui/index.html',
    'ui/css/app.css',
    'ui/js/*.js',
    'ui/assets/underbodies/*.svg',
    'ui/assets/objects/*.svg'
}
