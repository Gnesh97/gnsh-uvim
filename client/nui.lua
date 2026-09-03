UVIM = UVIM or {}
UVIM.NUI = {}

local examinePromises = {}

function UVIM.NUI.open(payload)
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openInspection',
        sessionId = payload.sessionId,
        archetype = payload.archetype,
        deviceId = payload.deviceId,
        objects = payload.objects,
        zoomLevels = UVIM.Constants.ZoomLevels
    })
end

function UVIM.NUI.close()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeInspection' })
end

-- Register NUI Callbacks
RegisterNUICallback('closeInspection', function(data, cb)
    UVIM.Inspection.stop('nui_closed')
    cb({ ok = true })
end)

RegisterNUICallback('examineObject', function(data, cb)
    local instanceId = data and data.instanceId
    if not instanceId then
        cb({ ok = false, error = 'missing_instance_id' })
        return
    end

    local currentVeh = UVIM.Inspection.getCurrentVehicle()
    if not currentVeh or currentVeh == 0 or not DoesEntityExist(currentVeh) then
        cb({ ok = false, error = 'no_active_vehicle' })
        return
    end

    local netId = NetworkGetNetworkIdFromEntity(currentVeh)
    TriggerServerEvent('uvim:server:examineObject', netId, instanceId)

    -- Register one-time listener for server response
    examinePromises[instanceId] = cb
end)

RegisterNetEvent('uvim:client:examineResponse', function(success, payload)
    if not payload then return end
    local instanceId = payload.instanceId
    local cb = examinePromises[instanceId]

    if cb then
        examinePromises[instanceId] = nil
        if success then
            -- If removal authorization token was issued, save it to removal manager
            if payload.removalAuth then
                UVIM.Removal.storeAuth(payload.removalAuth)
            end

            cb({
                ok = true,
                examination = payload.examination,
                removable = (payload.removalAuth ~= nil)
            })
        else
            cb({ ok = false, error = payload })
        end
    end
end)
