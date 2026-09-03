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

    local veh = vehicle or UVIM.Vehicle.findNearestEligible(3.5)
    if not veh or veh == 0 then
        return false, 'no_vehicle'
    end

    local removalPoint = UVIM.Vehicle.getRemovalPoint(veh, activeAuth.slot)
    local pCoords = GetEntityCoords(PlayerPedId())
    local dist = #(pCoords - removalPoint)
    local vDist = #(pCoords - GetEntityCoords(veh))

    if dist > 3.0 and vDist > 4.0 then
        return false, 'not_at_removal_point'
    end

    isRemoving = true
    -- Step 1: Send beginRemoval request to server
    TriggerServerEvent('uvim:server:beginRemoval', activeAuth.token)
    return true
end

RegisterNetEvent('uvim:client:beginRemovalResponse', function(success, data)
    if not isRemoving then return end

    if not success then
        isRemoving = false
        print(string.format("[UVIM Removal] Begin rejected: %s", tostring(data)))
        return
    end

    local duration = (data and data.durationMs) or 2000
    local token = data and data.token

    -- Step 2: Play animation and progress
    UVIM.Animation.playRemovalProgress(duration, function()
        -- Step 3: Send finishRemoval request to server
        TriggerServerEvent('uvim:server:finishRemoval', token)
    end, function(reason)
        isRemoving = false
    end)
end)

RegisterNetEvent('uvim:client:removalComplete', function(success, data)
    isRemoving = false
    if success then
        UVIM.Removal.clearAuth()
    end
end)

-- Concurrent inspectors update
RegisterNetEvent('uvim:client:objectRemoved', function(netId, instanceId)
    local currentVeh = UVIM.Inspection and UVIM.Inspection.getCurrentVehicle()
    if currentVeh and currentVeh ~= 0 and DoesEntityExist(currentVeh) then
        local myNetId = NetworkGetNetworkIdFromEntity(currentVeh)
        if myNetId == netId then
            SendNUIMessage({
                action = 'removeObject',
                instanceId = instanceId
            })
        end
    end
end)

-- In-world prompt thread when mirror is closed but an object is authorized for removal
CreateThread(function()
    while true do
        local sleep = 800
        if activeAuth and not isRemoving and UVIM.Inspection and not UVIM.Inspection.isActive() then
            local ped = PlayerPedId()
            if not IsPedInAnyVehicle(ped, false) and not IsEntityDead(ped) then
                local veh = UVIM.Vehicle.findNearestEligible(3.5)
                if veh and veh ~= 0 then
                    sleep = 0
                    BeginTextCommandDisplayHelp("STRING")
                    AddTextComponentSubstringPlayerName("~INPUT_CONTEXT~ Tespit Edilen Parçayı Sök (~y~E~w~)")
                    EndTextCommandDisplayHelp(0, false, true, -1)

                    if IsControlJustPressed(0, 38) or IsControlJustPressed(0, 47) then -- E (38) or G (47)
                        UVIM.Removal.startRemoval(veh)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)
