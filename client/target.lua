UVIM = UVIM or {}
UVIM.Target = {}

local isRegistered = false

local function initTarget()
    if isRegistered then return end

    local targetType = (Config.Target and Config.Target.type) or 'auto'
    if targetType == 'none' or (Config.Target and Config.Target.enabled == false) then
        return
    end

    local inspectLabel = (Config.Target and Config.Target.inspectLabel) or 'Araç Altını İncele (UVIM)'
    local removeLabel = (Config.Target and Config.Target.removeLabel) or 'Tespit Edilen Parçayı Sök (UVIM)'
    local maxDist = Config.StartDistance or 3.0

    -- 1. Try ox_target
    if (targetType == 'auto' or targetType == 'ox_target') and GetResourceState('ox_target') == 'started' then
        exports.ox_target:addGlobalVehicle({
            {
                name = 'uvim_inspect_vehicle',
                icon = 'fa-solid fa-magnifying-glass',
                label = inspectLabel,
                onSelect = function(data)
                    UVIM.Inspection.requestStart(data.entity)
                end,
                canInteract = function(entity, distance, coords, name)
                    if not entity or entity == 0 then return false end
                    if UVIM.Inspection and UVIM.Inspection.isActive() then return false end
                    local ped = PlayerPedId()
                    if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end
                    if GetEntitySpeed(entity) > (Config.MaxStartSpeed or 0.25) then return false end
                    return true
                end,
                distance = maxDist
            },
            {
                name = 'uvim_remove_object',
                icon = 'fa-solid fa-wrench',
                label = removeLabel,
                onSelect = function(data)
                    UVIM.Removal.startRemoval(data.entity)
                end,
                canInteract = function(entity, distance, coords, name)
                    if not entity or entity == 0 then return false end
                    if not UVIM.Removal or not UVIM.Removal.getAuth() then return false end
                    if UVIM.Inspection and UVIM.Inspection.isActive() then return false end
                    local ped = PlayerPedId()
                    if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end
                    return true
                end,
                distance = maxDist + 0.5
            }
        })
        isRegistered = true
        print("[UVIM Target] Registered global vehicle options with ox_target.")
        return
    end

    -- 2. Try qb-target
    if (targetType == 'auto' or targetType == 'qb-target') and (GetResourceState('qb-target') == 'started' or exports['qb-target']) then
        exports['qb-target']:AddGlobalVehicle({
            options = {
                {
                    type = 'client',
                    icon = 'fas fa-search',
                    label = inspectLabel,
                    action = function(entity)
                        UVIM.Inspection.requestStart(entity)
                    end,
                    canInteract = function(entity, distance, data)
                        if not entity or entity == 0 then return false end
                        if UVIM.Inspection and UVIM.Inspection.isActive() then return false end
                        local ped = PlayerPedId()
                        if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end
                        if GetEntitySpeed(entity) > (Config.MaxStartSpeed or 0.25) then return false end
                        return true
                    end,
                },
                {
                    type = 'client',
                    icon = 'fas fa-wrench',
                    label = removeLabel,
                    action = function(entity)
                        UVIM.Removal.startRemoval(entity)
                    end,
                    canInteract = function(entity, distance, data)
                        if not entity or entity == 0 then return false end
                        if not UVIM.Removal or not UVIM.Removal.getAuth() then return false end
                        if UVIM.Inspection and UVIM.Inspection.isActive() then return false end
                        local ped = PlayerPedId()
                        if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end
                        return true
                    end,
                }
            },
            distance = maxDist
        })
        isRegistered = true
        print("[UVIM Target] Registered global vehicle options with qb-target.")
        return
    end
end

CreateThread(function()
    Wait(500)
    initTarget()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == 'qb-target' or resourceName == 'ox_target' then
        Wait(200)
        initTarget()
    end
end)
