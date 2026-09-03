UVIM = UVIM or {}
UVIM.Removal = {}

local activeAuth = nil
local isRemoving = false

function UVIM.Removal.storeAuth(authData)
    activeAuth = authData
end

function UVIM.Removal.getAuth()
    return activeAuth
end

function UVIM.Removal.clearAuth()
    activeAuth = nil
    isRemoving = false
end

function UVIM.Removal.startRemoval(vehicle)
    if not activeAuth then return false, 'no_active_auth' end
    if isRemoving then return false, 'already_removing' end

    local veh = vehicle or UVIM.Vehicle.findNearestEligible(2.5)
    if not veh or veh == 0 then
        return false, 'no_vehicle'
    end

    local removalPoint = UVIM.Vehicle.getRemovalPoint(veh, activeAuth.slot)
    local pCoords = GetEntityCoords(PlayerPedId())
    if #(pCoords - removalPoint) > 2.0 then
        return false, 'not_at_removal_point'
    end

    isRemoving = true
    local duration = activeAuth.durationMs or 2000

    UVIM.Animation.playRemovalProgress(duration, function()
        if activeAuth then
            TriggerServerEvent('uvim:server:commitRemoval', activeAuth.token)
        end
    end, function(reason)
        isRemoving = false
    end)

    return true
end

RegisterNetEvent('uvim:client:removalComplete', function(success, data)
    isRemoving = false
    if success then
        UVIM.Removal.clearAuth()
    end
end)
