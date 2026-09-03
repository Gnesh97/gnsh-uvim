UVIM = UVIM or {}
UVIM.Registry = {}

local npcStates = {}
local unknownStates = {}
local persistentStates = {}

local function getStoreAndKey(context)
    if not context then return nil, nil end
    local kind = context.kind or 'unknown'

    if kind == 'player' then
        if not context.persistentId or context.persistentId == '' then
            return nil, nil
        end
        return persistentStates, context.persistentId
    elseif kind == 'npc' then
        local key = context.entitySessionKey or (context.netId and tostring(context.netId))
        return npcStates, key
    else
        local key = context.entitySessionKey or (context.netId and tostring(context.netId))
        return unknownStates, key
    end
end

function UVIM.Registry.getOrCreate(vehicleContext, now, rng)
    local store, key = getStoreAndKey(vehicleContext)
    if not store or not key then
        return { generatedAmbient = false, objects = {} }
    end

    if store[key] then
        return store[key]
    end

    local kind = vehicleContext.kind or 'unknown'
    local generated = UVIM.Generation.generateAmbient(kind, rng, now)
    store[key] = generated

    if kind == 'player' and UVIM.Persistence and UVIM.Persistence.markDirty then
        UVIM.Persistence.markDirty()
    end

    return generated
end

function UVIM.Registry.getObject(vehicleContext, instanceId)
    local store, key = getStoreAndKey(vehicleContext)
    if not store or not key or not store[key] then return nil end

    local objects = store[key].objects or {}
    for _, obj in ipairs(objects) do
        if obj.instanceId == instanceId then
            return obj
        end
    end
    return nil
end

function UVIM.Registry.addPlayerPlaced(vehicleContext, definitionId, slot, now, rng)
    local def = Config.Objects and Config.Objects[definitionId]
    if not def then
        return false, 'invalid_definition'
    end

    if not def.playerPlaceable then
        return false, 'not_player_placeable'
    end

    local store, key = getStoreAndKey(vehicleContext)
    if not store or not key then
        return false, 'invalid_context'
    end

    local state = UVIM.Registry.getOrCreate(vehicleContext, now, rng)
    local targetSlot = slot or 'mid_center'
    local instance = UVIM.Generation.createInstance(def, 'player_placed', targetSlot, rng, now)

    table.insert(state.objects, instance)

    if vehicleContext.kind == 'player' and UVIM.Persistence and UVIM.Persistence.markDirty then
        UVIM.Persistence.markDirty()
    end

    return true, instance
end

function UVIM.Registry.removeObject(vehicleContext, instanceId)
    local store, key = getStoreAndKey(vehicleContext)
    if not store or not key or not store[key] then
        return false, 'not_found'
    end

    local objects = store[key].objects or {}
    for idx, obj in ipairs(objects) do
        if obj.instanceId == instanceId then
            local removed = table.remove(objects, idx)
            if vehicleContext.kind == 'player' and UVIM.Persistence and UVIM.Persistence.markDirty then
                UVIM.Persistence.markDirty()
            end
            return true, removed
        end
    end

    return false, 'not_found'
end

function UVIM.Registry.cleanupEntity(sessionKey)
    if not sessionKey then return end
    npcStates[sessionKey] = nil
    unknownStates[sessionKey] = nil
end

function UVIM.Registry.resetAmbient(persistentId)
    if not persistentId or not persistentStates[persistentId] then return end
    local state = persistentStates[persistentId]
    local kept = {}
    for _, obj in ipairs(state.objects or {}) do
        if obj.source == 'player_placed' then
            table.insert(kept, obj)
        end
    end
    state.objects = kept
    state.generatedAmbient = false
    if UVIM.Persistence and UVIM.Persistence.markDirty then
        UVIM.Persistence.markDirty()
    end
end

function UVIM.Registry.clearPersistentVehicle(persistentId, mode)
    if not persistentId or not persistentStates[persistentId] then return false, 'not_found' end
    local state = persistentStates[persistentId]
    if mode == 'all' then
        state.objects = {}
        state.generatedAmbient = false
    elseif mode == 'ambient_only' then
        local kept = {}
        for _, obj in ipairs(state.objects or {}) do
            if obj.source == 'player_placed' then
                table.insert(kept, obj)
            end
        end
        state.objects = kept
        state.generatedAmbient = false
    elseif mode == 'common_ambient_only' or mode == 'service' then
        local kept = {}
        for _, obj in ipairs(state.objects or {}) do
            local def = Config.Objects and Config.Objects[obj.definitionId]
            local isCommonAmbient = (obj.source ~= 'player_placed') and (def and def.category == 'common')
            if not isCommonAmbient then
                table.insert(kept, obj)
            end
        end
        state.objects = kept
    else
        return false, 'invalid_mode'
    end

    if UVIM.Persistence and UVIM.Persistence.markDirty then
        UVIM.Persistence.markDirty()
    end
    return true
end

function UVIM.Registry.loadPersistentData(vehiclesData)
    persistentStates = {}
    if type(vehiclesData) == 'table' then
        for k, v in pairs(vehiclesData) do
            persistentStates[k] = v
        end
    end
end

function UVIM.Registry.dumpPersistentData()
    local copy = {}
    for k, v in pairs(persistentStates) do
        copy[k] = v
    end
    return copy
end

function UVIM.Registry.getRawPersistentStore()
    return persistentStates
end
