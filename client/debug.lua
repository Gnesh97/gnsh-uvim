RegisterCommand('uvim_inspect', function()
    local ok, reason = UVIM.Inspection.requestStart()
    if not ok then
        print(string.format("[UVIM] Inspection failed to start: %s", tostring(reason)))
    end
end, false)

RegisterCommand('uvim_remove', function()
    local ok, reason = UVIM.Removal.startRemoval()
    if not ok then
        print(string.format("[UVIM] Removal interaction failed: %s", tostring(reason)))
    end
end, false)

RegisterCommand('uvim_place', function(source, args)
    local defId = args[1] or 'magnetic_electronic_module'
    TriggerServerEvent('uvim:server:debugRequestPlacement', defId)
end, false)

RegisterCommand('uvim_reset', function()
    local vehicle = UVIM.Vehicle.findNearestEligible(Config.StartDistance or 3.0)
    if not vehicle or vehicle == 0 then
        print("[UVIM] No vehicle nearby to reset.")
        return
    end
    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    TriggerServerEvent('uvim:server:debugResetVehicle', netId)
end, false)
