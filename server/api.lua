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

    exports('RequestPlacement', function(src, definitionId)
        if not src or type(src) ~= "number" then
            return false, 'invalid_source'
        end

        local def = Config.Objects and Config.Objects[definitionId]
        if not def then
            return false, 'invalid_definition'
        end

        if not def.playerPlaceable then
            return false, 'not_player_placeable'
        end

        if not UVIM.Security.allow(src, 'place') then
            return false, 'rate_limited'
        end

        local authId = UVIM.Security.createPlacementAuth(src, definitionId)
        TriggerClientEvent('uvim:client:startAuthorizedPlacement', src, authId, definitionId)
        return true, authId
    end)
end

-- Network event listeners
if RegisterNetEvent then
    RegisterNetEvent('uvim:server:requestInspection', function(netId, archetype)
        local src = source
        if not UVIM.Security.allow(src, 'start_inspection') then
            TriggerClientEvent('uvim:client:inspectionResponse', src, false, 'rate_limited')
            return
        end

        local entity = NetworkGetEntityFromNetworkId(netId)
        if not entity or entity == 0 or not DoesEntityExist(entity) then
            TriggerClientEvent('uvim:client:inspectionResponse', src, false, 'vehicle_not_found')
            return
        end

        local ped = GetPlayerPed(src)
        local pCoords = GetEntityCoords(ped)
        local vCoords = GetEntityCoords(entity)
        if #(pCoords - vCoords) > (Config.AbortDistance or 4.0) + 1.0 then
            TriggerClientEvent('uvim:client:inspectionResponse', src, false, 'too_far')
            return
        end

        local ownership = UVIM.Ownership.resolve(netId)
        local vehicleCtx = {
            kind = ownership.kind,
            netId = netId,
            entitySessionKey = string.format("entity_%d", netId),
            persistentId = ownership.persistentId
        }

        local state = UVIM.Registry.getOrCreate(vehicleCtx, os.time())
        local sanitized = UVIM.Sanitize.listForNUI(state.objects or {})
        local sessionId = UVIM.Security.beginInspection(src, netId)

        TriggerClientEvent('uvim:client:inspectionResponse', src, true, {
            sessionId = sessionId,
            netId = netId,
            archetype = archetype or 'sedan',
            deviceId = string.format("UVIM-%04d", (netId * 37) % 9999),
            objects = sanitized
        })
    end)

    RegisterNetEvent('uvim:server:stopInspection', function()
        local src = source
        UVIM.Security.endInspection(src)
    end)

    RegisterNetEvent('uvim:server:examineObject', function(netId, instanceId)
        local src = source
        if not UVIM.Security.allow(src, 'examine') then
            TriggerClientEvent('uvim:client:examineResponse', src, false, 'rate_limited')
            return
        end

        local active = UVIM.Security.getInspection(src)
        if not active or active.netId ~= netId then
            TriggerClientEvent('uvim:client:examineResponse', src, false, 'no_active_inspection')
            return
        end

        local ownership = UVIM.Ownership.resolve(netId)
        local vehicleCtx = {
            kind = ownership.kind,
            netId = netId,
            entitySessionKey = string.format("entity_%d", netId),
            persistentId = ownership.persistentId
        }

        local obj = UVIM.Registry.getObject(vehicleCtx, instanceId)
        if not obj then
            TriggerClientEvent('uvim:client:examineResponse', src, false, 'object_not_found')
            return
        end

        local def = Config.Objects and Config.Objects[obj.definitionId]
        if not def then
            TriggerClientEvent('uvim:client:examineResponse', src, false, 'missing_definition')
            return
        end

        local removalAuth = nil
        if def.removable then
            local vKey = ownership.persistentId or tostring(netId)
            local token, expiresAt = UVIM.Security.issueRemovalToken(src, vKey, instanceId, obj.slot)
            removalAuth = {
                token = token,
                instanceId = instanceId,
                slot = obj.slot,
                expiresAt = expiresAt,
                durationMs = def.removalDurationMs or 2000
            }
        end

        TriggerClientEvent('uvim:client:examineResponse', src, true, {
            instanceId = instanceId,
            examination = def.examination,
            removalAuth = removalAuth
        })
    end)

    RegisterNetEvent('uvim:server:commitRemoval', function(token)
        local src = source
        if not UVIM.Security.allow(src, 'remove') then
            TriggerClientEvent('uvim:client:removalComplete', src, false, 'rate_limited')
            return
        end

        local ok, record = UVIM.Security.consumeRemovalToken(src, token)
        if not ok then
            TriggerClientEvent('uvim:client:removalComplete', src, false, record or 'invalid_token')
            return
        end

        local netId = tonumber(record.vehicleKey)
        local persistentId = nil
        if not netId then
            persistentId = record.vehicleKey
        end

        local vehicleCtx = {
            kind = persistentId and 'player' or 'unknown',
            netId = netId,
            entitySessionKey = netId and string.format("entity_%d", netId) or nil,
            persistentId = persistentId
        }

        local rmOk, removed = UVIM.Registry.removeObject(vehicleCtx, record.instanceId)
        if rmOk then
            UVIM.Security.invalidateObjectTokens(record.instanceId)
            TriggerClientEvent('uvim:client:removalComplete', src, true, { instanceId = record.instanceId })
        else
            TriggerClientEvent('uvim:client:removalComplete', src, false, 'object_already_removed')
        end
    end)

    RegisterNetEvent('uvim:server:commitPlacement', function(authId, netId, slot)
        local src = source
        if not UVIM.Security.allow(src, 'place') then
            TriggerClientEvent('uvim:client:placementComplete', src, false, 'rate_limited')
            return
        end

        local ok, auth = UVIM.Security.consumePlacementAuth(src, authId)
        if not ok then
            TriggerClientEvent('uvim:client:placementComplete', src, false, auth or 'invalid_auth')
            return
        end

        local ownership = UVIM.Ownership.resolve(netId)
        local vehicleCtx = {
            kind = ownership.kind,
            netId = netId,
            entitySessionKey = string.format("entity_%d", netId),
            persistentId = ownership.persistentId
        }

        local addOk, inst = UVIM.Registry.addPlayerPlaced(vehicleCtx, auth.definitionId, slot, os.time())
        if addOk then
            TriggerClientEvent('uvim:client:placementComplete', src, true, { instanceId = inst.instanceId })
        else
            TriggerClientEvent('uvim:client:placementComplete', src, false, inst or 'placement_failed')
        end
    end)
end
