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
