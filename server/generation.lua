UVIM = UVIM or {}
UVIM.Generation = {}

local idCounter = 0

local function defaultRng()
    return math.random()
end

function UVIM.Generation.profileFor(kind)
    if kind and Config.Generation and Config.Generation[kind] then
        return Config.Generation[kind]
    end
    return Config.Generation.unknown
end

function UVIM.Generation.createInstance(definition, source, slot, rng, now)
    local r = rng or defaultRng
    local n = now or os.time()

    local jitterX = (r() - 0.5) * 0.08
    local jitterY = (r() - 0.5) * 0.08
    local x, y = UVIM.Slots.withJitter(slot, jitterX, jitterY)

    local rotation = math.floor((r() - 0.5) * 30)
    local scale = definition.renderScale or 1.0

    local expiresAt = nil
    if definition.ttlPolicy == 'common_ambient' then
        local minH = (Config.CommonTtlHours and Config.CommonTtlHours.min) or 72
        local maxH = (Config.CommonTtlHours and Config.CommonTtlHours.max) or 168
        local hours = minH + r() * (maxH - minH)
        expiresAt = n + math.floor(hours * 3600)
    end

    idCounter = (idCounter + 1) % 0xffff
    local instanceId = string.format("uvim_%x%04x%04x", n, math.floor(r() * 0xffff), idCounter)

    return {
        instanceId = instanceId,
        definitionId = definition.id,
        source = source,
        slot = slot,
        x = x,
        y = y,
        rotation = rotation,
        scale = scale,
        createdAt = n,
        expiresAt = expiresAt
    }
end

function UVIM.Generation.generateAmbient(kind, rng, now)
    local r = rng or defaultRng
    local n = now or os.time()
    local profile = UVIM.Generation.profileFor(kind)

    local state = {
        generatedAmbient = true,
        generatedAt = n,
        objects = {}
    }

    local presenceRoll = r()
    if presenceRoll < profile.objectPresentChance then
        local category = UVIM.Weighted.choose(profile.categoryWeights, r(), UVIM.Constants.CategoryOrder)
        if category then
            local candidates = {}
            local candidateKeys = {}
            for id, def in pairs(Config.Objects) do
                if def.category == category and def.ambientEnabled then
                    candidates[id] = def.ambientWeight or 1.0
                    table.insert(candidateKeys, id)
                end
            end
            table.sort(candidateKeys)

            local chosenId = UVIM.Weighted.choose(candidates, r(), candidateKeys)
            if chosenId and Config.Objects[chosenId] then
                local def = Config.Objects[chosenId]
                local slots = def.allowedSlots or UVIM.Constants.Slots
                local slotIndex = math.floor(r() * #slots) + 1
                local slot = slots[slotIndex] or 'mid_center'

                local source = 'ambient_unknown'
                if kind == 'npc' then
                    source = 'ambient_npc'
                elseif kind == 'player' then
                    source = 'ambient_player'
                end

                local instance = UVIM.Generation.createInstance(def, source, slot, r, n)
                table.insert(state.objects, instance)
            end
        end
    end

    return state
end
