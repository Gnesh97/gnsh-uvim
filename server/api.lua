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

    exports('ResetAmbient', function(persistentId)
        return UVIM.Registry.resetAmbient(persistentId)
    end)

    exports('ClearVehicleObjects', function(persistentId, mode)
        local validModes = { all = true, ambient_only = true, common_ambient_only = true }
        if not mode or not validModes[mode] then
            return false, 'invalid_mode'
        end
        return UVIM.Registry.clearPersistentVehicle(persistentId, mode)
    end)

    exports('ServiceVehicle', function(persistentId, options)
        -- Service cleaning defaults to common_ambient_only
        local mode = (options and options.mode) or 'common_ambient_only'
        return UVIM.Registry.clearPersistentVehicle(persistentId, mode)
    end)

    exports('GetVehicleState', function(persistentId)
        if not persistentId then return nil end
        local store = UVIM.Registry.getRawPersistentStore()
        local state = store[persistentId]
        if not state then return nil end
        -- Return deep copy
        local copy = {
            generatedAmbient = state.generatedAmbient,
            generatedAt = state.generatedAt,
            objects = {}
        }
        for _, obj in ipairs(state.objects or {}) do
            table.insert(copy.objects, {
                instanceId = obj.instanceId,
                definitionId = obj.definitionId,
                source = obj.source,
                slot = obj.slot,
                x = obj.x,
                y = obj.y,
                rotation = obj.rotation,
                scale = obj.scale,
                createdAt = obj.createdAt,
                expiresAt = obj.expiresAt
            })
        end
        return copy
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
            TriggerEvent('uvim:placementResult', src, nil, definitionId, false, 'invalid_source')
            return false, 'invalid_source'
        end

        local def = Config.Objects and Config.Objects[definitionId]
        if not def then
            TriggerEvent('uvim:placementResult', src, nil, definitionId, false, 'definition_invalid')
            return false, 'definition_invalid'
        end

        if not def.playerPlaceable then
            TriggerEvent('uvim:placementResult', src, nil, definitionId, false, 'not_player_placeable')
            return false, 'not_player_placeable'
        end

        if not UVIM.Security.allow(src, 'place') then
            TriggerEvent('uvim:placementResult', src, nil, definitionId, false, 'rate_limited')
            return false, 'rate_limited'
        end

        local authId = UVIM.Security.createPlacementAuth(src, definitionId)
        TriggerClientEvent('uvim:client:startAuthorizedPlacement', src, authId, definitionId)
        return true, authId
    end)
end

local removalInProgress = {}

-- Safe tool check helper
function UVIM.API.checkTool(src, toolName)
    if not toolName or toolName == '' then
        return true
    end

    local toolCfg = Config.ToolCheck
    if not toolCfg or not toolCfg.resource or not toolCfg.export then
        return false, 'tool_check_unavailable'
    end

    if GetResourceState(toolCfg.resource) ~= 'started' then
        return false, 'tool_resource_stopped'
    end

    local success, result = pcall(function()
        return exports[toolCfg.resource][toolCfg.export](exports[toolCfg.resource], src, toolName)
    end)

    if not success then
        print(string.format("[UVIM ToolCheck Error] %s", tostring(result)))
        return false, 'tool_check_error'
    end

    if not result then
        return false, 'missing_required_tool'
    end

    return true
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
            category = def.category,
            slot = obj.slot,
            removable = (def.removable == true and removalAuth ~= nil),
            examination = def.examination,
            removalAuth = removalAuth
        })
    end)

    -- Two-phase removal begin
    RegisterNetEvent('uvim:server:beginRemoval', function(token)
        local src = source
        if not UVIM.Security.allow(src, 'remove') then
            TriggerClientEvent('uvim:client:beginRemovalResponse', src, false, 'rate_limited')
            return
        end

        -- Check token
        local ok, record = UVIM.Security.consumeRemovalToken(src, token)
        if not ok then
            TriggerClientEvent('uvim:client:beginRemovalResponse', src, false, record or 'invalid_token')
            return
        end

        local netId = tonumber(record.vehicleKey)
        local persistentId = not netId and record.vehicleKey or nil
        local vehicleCtx = {
            kind = persistentId and 'player' or 'unknown',
            netId = netId,
            entitySessionKey = netId and string.format("entity_%d", netId) or nil,
            persistentId = persistentId
        }

        local obj = UVIM.Registry.getObject(vehicleCtx, record.instanceId)
        if not obj then
            TriggerClientEvent('uvim:client:beginRemovalResponse', src, false, 'object_not_found')
            return
        end

        local def = Config.Objects and Config.Objects[obj.definitionId]
        if not def or not def.removable then
            TriggerClientEvent('uvim:client:beginRemovalResponse', src, false, 'not_removable')
            return
        end

        -- Check tool if required
        local toolOk, toolReason = UVIM.API.checkTool(src, def.requiredTool)
        if not toolOk then
            TriggerClientEvent('uvim:client:beginRemovalResponse', src, false, toolReason)
            return
        end

        local duration = def.removalDurationMs or 2000
        removalInProgress[token] = {
            source = src,
            record = record,
            vehicleCtx = vehicleCtx,
            startedAt = GetGameTimer(),
            durationMs = duration
        }

        TriggerClientEvent('uvim:client:beginRemovalResponse', src, true, {
            token = token,
            durationMs = duration
        })
    end)

    -- Two-phase removal finish
    RegisterNetEvent('uvim:server:finishRemoval', function(token)
        local src = source
        local session = removalInProgress[token]
        if not session or session.source ~= src then
            TriggerClientEvent('uvim:client:removalComplete', src, false, 'invalid_session')
            return
        end

        removalInProgress[token] = nil

        local elapsed = GetGameTimer() - session.startedAt
        -- Allow 250ms network tolerance
        if elapsed < (session.durationMs - 250) then
            TriggerClientEvent('uvim:client:removalComplete', src, false, 'timing_violation')
            return
        end

        local rmOk, removed = UVIM.Registry.removeObject(session.vehicleCtx, session.record.instanceId)
        if rmOk then
            UVIM.Security.invalidateObjectTokens(session.record.instanceId)
            -- Broadcast update to concurrent inspectors of this vehicle
            if session.record.netId then
                TriggerClientEvent('uvim:client:objectRemoved', -1, session.record.netId, session.record.instanceId)
            end
            TriggerClientEvent('uvim:client:removalComplete', src, true, { instanceId = session.record.instanceId })
        else
            TriggerClientEvent('uvim:client:removalComplete', src, false, 'object_already_removed')
        end
    end)

    RegisterNetEvent('uvim:server:commitPlacement', function(authId, netId, slot)
        local src = source
        if not UVIM.Security.allow(src, 'place') then
            TriggerClientEvent('uvim:client:placementComplete', src, false, 'rate_limited')
            TriggerEvent('uvim:placementResult', src, authId, nil, false, 'rate_limited')
            return
        end

        local ok, auth = UVIM.Security.consumePlacementAuth(src, authId)
        if not ok then
            TriggerClientEvent('uvim:client:placementComplete', src, false, auth or 'invalid_auth')
            TriggerEvent('uvim:placementResult', src, authId, nil, false, auth or 'invalid_auth')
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
            TriggerEvent('uvim:placementResult', src, authId, auth.definitionId, true, nil)
        else
            TriggerClientEvent('uvim:client:placementComplete', src, false, inst or 'placement_failed')
            TriggerEvent('uvim:placementResult', src, authId, auth.definitionId, false, inst or 'placement_failed')
        end
    end)

    RegisterNetEvent('uvim:server:cancelPlacement', function(authId, reason)
        local src = source
        UVIM.Security.consumePlacementAuth(src, authId)
        TriggerEvent('uvim:placementResult', src, authId, nil, false, reason or 'cancelled')
    end)
end
