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
