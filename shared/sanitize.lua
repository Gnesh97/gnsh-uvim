UVIM = UVIM or {}
UVIM.Sanitize = {}

function UVIM.Sanitize.forNUI(instance, definition)
    if not instance then return nil end
    local def = definition or (Config and Config.Objects and Config.Objects[instance.definitionId]) or {}

    return {
        instanceId = instance.instanceId,
        visualId = def.visualId or instance.definitionId,
        x = instance.x,
        y = instance.y,
        rotation = instance.rotation or 0,
        scale = instance.scale or def.renderScale or 1.0,
        discoveryHoldMs = def.discoveryHoldMs or 1200
    }
end

function UVIM.Sanitize.listForNUI(instances, objectDefinitions)
    local list = {}
    if not instances then return list end
    local defs = objectDefinitions or (Config and Config.Objects) or {}

    for _, inst in ipairs(instances) do
        local def = defs[inst.definitionId]
        table.insert(list, UVIM.Sanitize.forNUI(inst, def))
    end
    return list
end
