RegisterNetEvent('uvim:server:debugRequestPlacement', function(definitionId)
    local src = source
    local def = Config.Objects and Config.Objects[definitionId]
    if not def then
        print(string.format("[UVIM Debug] Unknown object definition: %s", tostring(definitionId)))
        return
    end

    local authId = UVIM.Security.createPlacementAuth(src, definitionId)
    TriggerClientEvent('uvim:client:startAuthorizedPlacement', src, authId, definitionId)
end)

RegisterNetEvent('uvim:server:debugResetVehicle', function(netId)
    local src = source
    if not netId then return end

    if exports['gnsh-uvim'] and exports['gnsh-uvim'].ResetAmbient then
        exports['gnsh-uvim']:ResetAmbient(netId)
    elseif UVIM.Registry and UVIM.Registry.resetAmbient then
        UVIM.Registry.resetAmbient(netId)
    end

    print(string.format("[UVIM Debug] Vehicle netId %s ambient state reset by player %s", tostring(netId), tostring(src)))
end)
