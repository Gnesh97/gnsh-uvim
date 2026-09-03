UVIM = UVIM or {}
UVIM.Target = {}

local registeredQb = false
local registeredOx = false

local function getInspectOptions()
    local inspectLabel = (Config.Target and Config.Target.inspectLabel) or 'Araç Altını İncele (UVIM)'
    local removeLabel = (Config.Target and Config.Target.removeLabel) or 'Tespit Edilen Parçayı Sök (UVIM)'

    return {
        inspect = {
            label = inspectLabel,
            icon = 'fas fa-search',
            oxIcon = 'fa-solid fa-magnifying-glass',
            action = function(entity)
                UVIM.Inspection.requestStart(entity)
            end,
            canInteract = function(entity, distance, data)
                if not entity or entity == 0 or not DoesEntityExist(entity) then return false end
                if not IsEntityAVehicle(entity) then return false end
                if UVIM.Inspection and UVIM.Inspection.isActive() then return false end
                local ped = PlayerPedId()
                if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end
                return true
            end
        },
        remove = {
            label = removeLabel,
            icon = 'fas fa-wrench',
            oxIcon = 'fa-solid fa-wrench',
            action = function(entity)
                UVIM.Removal.startRemoval(entity)
            end,
            canInteract = function(entity, distance, data)
                if not entity or entity == 0 or not DoesEntityExist(entity) then return false end
                if not IsEntityAVehicle(entity) then return false end
                if not UVIM.Removal or not UVIM.Removal.getAuth() then return false end
                if UVIM.Inspection and UVIM.Inspection.isActive() then return false end
                local ped = PlayerPedId()
                if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end
                return true
            end
        }
    }
end

local function registerQbTarget()
    if registeredQb then return end
    local hasQb = (GetResourceState('qb-target') == 'started') or (exports['qb-target'] ~= nil)
    if not hasQb then return end

    local opts = getInspectOptions()
    local maxDist = 5.0

    local qbOptions = {
        options = {
            {
                num = 1,
                type = 'client',
                icon = opts.inspect.icon,
                label = opts.inspect.label,
                action = opts.inspect.action,
                canInteract = opts.inspect.canInteract,
            },
            {
                num = 2,
                type = 'client',
                icon = opts.remove.icon,
                label = opts.remove.label,
                action = opts.remove.action,
                canInteract = opts.remove.canInteract,
            }
        },
        distance = maxDist
    }

    local ok1, err1 = pcall(function()
        exports['qb-target']:AddGlobalVehicle(qbOptions)
    end)

    -- Register on ALL vehicle bones so pointing anywhere (doors, hood, trunk, wheels, chassis, windows) shows the option
    local allVehicleBones = {
        'chassis', 'chassis_dummy', 'chassis_Control', 'bodyshell',
        'door_dside_f', 'door_dside_r', 'door_pside_f', 'door_pside_r',
        'seat_dside_f', 'seat_pside_f', 'seat_dside_r', 'seat_pside_r', 'seat_r',
        'bonnet', 'boot', 'engine', 'exhaust', 'overheat',
        'wheel_lf', 'wheel_rf', 'wheel_lr', 'wheel_rr',
        'suspension_lm', 'suspension_lr',
        'windscreen', 'windscreen_f',
        'window_lf', 'window_lr', 'window_rf', 'window_rr',
        'platelight', 'attach_female', 'attach_male'
    }
    local ok2, err2 = pcall(function()
        exports['qb-target']:AddTargetBone(allVehicleBones, qbOptions)
    end)

    if ok1 or ok2 then
        registeredQb = true
        print("[UVIM Target] Successfully registered vehicle options with qb-target on all vehicle surfaces.")
    else
        print("[UVIM Target] Failed to register with qb-target: " .. tostring(err1 or err2))
    end
end

local function registerOxTarget()
    if registeredOx then return end
    local hasOx = (GetResourceState('ox_target') == 'started')
    if not hasOx then return end

    local opts = getInspectOptions()
    local maxDist = 5.0

    local ok, err = pcall(function()
        exports.ox_target:addGlobalVehicle({
            {
                name = 'uvim_inspect_vehicle',
                icon = opts.inspect.oxIcon,
                label = opts.inspect.label,
                onSelect = function(data)
                    opts.inspect.action(data.entity)
                end,
                canInteract = function(entity, distance, coords, name)
                    return opts.inspect.canInteract(entity, distance)
                end,
                distance = maxDist
            },
            {
                name = 'uvim_remove_object',
                icon = opts.remove.oxIcon,
                label = opts.remove.label,
                onSelect = function(data)
                    opts.remove.action(data.entity)
                end,
                canInteract = function(entity, distance, coords, name)
                    return opts.remove.canInteract(entity, distance)
                end,
                distance = maxDist
            }
        })
    end)

    if ok then
        registeredOx = true
        print("[UVIM Target] Successfully registered vehicle options with ox_target.")
    else
        print("[UVIM Target] Failed to register with ox_target: " .. tostring(err))
    end
end

local function initTarget()
    if Config.Target and Config.Target.enabled == false then return end

    local targetType = (Config.Target and Config.Target.type) or 'auto'
    if targetType == 'none' then return end

    if targetType == 'auto' or targetType == 'qb-target' then
        registerQbTarget()
    end

    if targetType == 'auto' or targetType == 'ox_target' then
        registerOxTarget()
    end
end

CreateThread(function()
    Wait(600)
    initTarget()
    -- Retry once after 2 seconds in case target resources load late
    Wait(2000)
    initTarget()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == 'qb-target' or resourceName == 'ox_target' or resourceName == GetCurrentResourceName() then
        Wait(300)
        initTarget()
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1000)
    initTarget()
end)

-- Debug command to diagnose target status in F8 console
RegisterCommand('uvim_target_debug', function()
    local qbState = GetResourceState('qb-target')
    local oxState = GetResourceState('ox_target')
    print(string.format("[UVIM Target Debug] qb-target resource state: %s (registered: %s)", qbState, tostring(registeredQb)))
    print(string.format("[UVIM Target Debug] ox_target resource state: %s (registered: %s)", oxState, tostring(registeredOx)))

    local veh = UVIM.Vehicle.findNearestEligible(5.0)
    if veh and veh ~= 0 then
        local model = GetEntityModel(veh)
        local archetype = UVIM.Vehicle.getArchetype(veh)
        print(string.format("[UVIM Target Debug] Nearest vehicle: %s (Model: %s, Archetype: %s, Eligible: %s)", tostring(veh), tostring(model), archetype, tostring(UVIM.Vehicle.isEligible(veh))))
    else
        print("[UVIM Target Debug] No vehicle found within 5.0m.")
    end
end, false)

-- Direct Interaction Menu (Works via F6 key or /uvim_menu command)
local function openUvimMenu()
    local veh = UVIM.Vehicle.findNearestEligible(4.5)
    if not veh or veh == 0 then
        TriggerEvent('QBCore:Notify', 'Yakında uygun araç bulunamadı.', 'error')
        return
    end

    local hasAuth = (UVIM.Removal and UVIM.Removal.getAuth() ~= nil)

    if GetResourceState('ox_lib') == 'started' and exports.ox_lib then
        exports.ox_lib:registerContext({
            id = 'uvim_interaction_menu',
            title = 'UVIM - Araç Teftiş Menüsü',
            options = {
                {
                    title = '🔍 Araç Altını İncele',
                    description = 'Ayna ve teftiş kamerasını başlatır',
                    icon = 'magnifying-glass',
                    onSelect = function()
                        UVIM.Inspection.requestStart(veh)
                    end
                },
                {
                    title = '🔧 Tespit Edilen Parçayı Sök',
                    description = hasAuth and 'İncelenmiş parçayı araçtan söker' or 'Henüz incelenip sökülecek parça tespit edilmedi',
                    icon = 'wrench',
                    disabled = not hasAuth,
                    onSelect = function()
                        UVIM.Removal.startRemoval(veh)
                    end
                }
            }
        })
        exports.ox_lib:showContext('uvim_interaction_menu')
    else
        if hasAuth then
            UVIM.Removal.startRemoval(veh)
        else
            UVIM.Inspection.requestStart(veh)
        end
    end
end

RegisterCommand('uvim_menu', openUvimMenu, false)
RegisterKeyMapping('uvim_menu', 'UVIM Araç Teftiş Menüsü', 'keyboard', 'F6')

