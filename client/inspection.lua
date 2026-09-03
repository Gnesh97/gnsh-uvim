UVIM = UVIM or {}
UVIM.Inspection = {}

local state = 'idle'
local currentVehicle = nil

function UVIM.Inspection.getState()
    return state
end

function UVIM.Inspection.getCurrentVehicle()
    return currentVehicle
end

function UVIM.Inspection.isActive()
    return state == 'open' or state == 'animating' or state == 'requesting'
end

function UVIM.Inspection.requestStart(targetVehicle)
    if UVIM.Inspection.isActive() then
        return false, 'already_active'
    end

    local ped = PlayerPedId()
    if IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedInAnyVehicle(ped, false) then
        return false, 'invalid_player_state'
    end

    local vehicle = targetVehicle
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        vehicle = UVIM.Vehicle.findNearestEligible(Config.StartDistance or 3.0)
    else
        if not UVIM.Vehicle.isEligible(vehicle) then
            return false, 'ineligible_vehicle'
        end
        local pCoords = GetEntityCoords(ped)
        local vCoords = GetEntityCoords(vehicle)
        if #(pCoords - vCoords) > ((Config.StartDistance or 3.0) + 1.5) then
            return false, 'too_far'
        end
    end

    if not vehicle or vehicle == 0 then
        return false, 'no_eligible_vehicle'
    end

    local speed = GetEntitySpeed(vehicle)
    if speed > (Config.MaxStartSpeed or 0.25) then
        return false, 'vehicle_moving'
    end

    state = 'requesting'
    currentVehicle = vehicle

    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    local archetype = UVIM.Vehicle.getArchetype(vehicle)

    TriggerServerEvent('uvim:server:requestInspection', netId, archetype)
    return true
end

function UVIM.Inspection.startSession(payload)
    if state ~= 'requesting' then return end

    state = 'animating'
    UVIM.Animation.startInspection()

    SetTimeout(600, function()
        if state ~= 'animating' then return end
        UVIM.NUI.open(payload)
        state = 'open'
        UVIM.Inspection.startMonitor()
    end)
end

function UVIM.Inspection.startMonitor()
    CreateThread(function()
        while state == 'open' do
            Wait(Config.SessionMonitorMs or 250)

            if state ~= 'open' then break end

            local ped = PlayerPedId()
            if IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedInAnyVehicle(ped, false) then
                UVIM.Inspection.stop('player_interrupted')
                break
            end

            if not currentVehicle or currentVehicle == 0 or not DoesEntityExist(currentVehicle) then
                UVIM.Inspection.stop('vehicle_lost')
                break
            end

            local speed = GetEntitySpeed(currentVehicle)
            if speed > (Config.MaxInspectionSpeed or 0.50) then
                UVIM.Inspection.stop('vehicle_moved')
                break
            end

            local pCoords = GetEntityCoords(ped)
            local vCoords = GetEntityCoords(currentVehicle)
            if #(pCoords - vCoords) > (Config.AbortDistance or 4.0) then
                UVIM.Inspection.stop('out_of_range')
                break
            end
        end
    end)
end

function UVIM.Inspection.stop(reason)
    if state == 'idle' or state == 'closing' then return end
    state = 'closing'

    UVIM.NUI.close()
    UVIM.Animation.stopInspection()

    TriggerServerEvent('uvim:server:stopInspection')

    currentVehicle = nil
    state = 'idle'
end

RegisterNetEvent('uvim:client:inspectionResponse', function(success, payload)
    if success and payload then
        UVIM.Inspection.startSession(payload)
    else
        UVIM.Inspection.stop('rejected')
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        UVIM.Inspection.stop('resource_stopped')
    end
end)
