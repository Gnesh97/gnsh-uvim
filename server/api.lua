UVIM = UVIM or {}
UVIM.API = {}

-- Server exports for external integration
if exports then
    exports('SetVehicleIdentity', function(netId, kind, persistentId)
        return UVIM.Ownership.setIdentity(netId, kind, persistentId)
    end)

    exports('ClearVehicleIdentity', function(netId)
        return UVIM.Ownership.clearIdentity(netId)
    end)

    exports('ResetAmbientState', function(persistentId)
        return UVIM.Registry.resetAmbient(persistentId)
    end)

    exports('ClearPersistentVehicle', function(persistentId, mode)
        return UVIM.Registry.clearPersistentVehicle(persistentId, mode)
    end)

    exports('GetSanitizedVehicleState', function(netId)
        local ownership = UVIM.Ownership.resolve(netId)
        local ctx = {
            kind = ownership.kind,
            netId = netId,
            persistentId = ownership.persistentId
        }
        local state = UVIM.Registry.getOrCreate(ctx, os.time())
        return UVIM.Sanitize.listForNUI(state.objects or {})
    end)
end
