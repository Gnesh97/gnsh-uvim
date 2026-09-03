UVIM = UVIM or {}
UVIM.Placement = {}

local isPlacing = false

RegisterNetEvent('uvim:client:startAuthorizedPlacement', function(authId, definitionId)
    if isPlacing then return end

    local ped = PlayerPedId()
    if IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedInAnyVehicle(ped, false) then
        return
    end

    local vehicle = UVIM.Vehicle.findNearestEligible(Config.StartDistance or 3.0)
    if not vehicle or vehicle == 0 then
        return
    end

    local speed = GetEntitySpeed(vehicle)
    if speed > (Config.MaxStartSpeed or 0.25) then
        return
    end

    isPlacing = true
    local pCoords = GetEntityCoords(ped)
    local slot = UVIM.Vehicle.getPlacementSlot(vehicle, pCoords)
    local netId = NetworkGetNetworkIdFromEntity(vehicle)

    TaskStartScenarioInPlace(ped, "CODE_HUMAN_MEDIC_KNEEL", 0, true)

    SetTimeout(1800, function()
        ClearPedTasks(ped)
        isPlacing = false
        TriggerServerEvent('uvim:server:commitPlacement', authId, netId, slot)
    end)
end)

RegisterNetEvent('uvim:client:placementComplete', function(success, data)
    isPlacing = false
end)
