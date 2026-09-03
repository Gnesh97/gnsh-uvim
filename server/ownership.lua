UVIM = UVIM or {}
UVIM.Ownership = {}

local vehicleIdentities = {}

function UVIM.Ownership.resolve(netId)
    if not netId or type(netId) ~= "number" or netId <= 0 then
        return { kind = 'unknown', persistentId = nil }
    end

    local record = vehicleIdentities[netId]
    if not record then
        return { kind = 'unknown', persistentId = nil }
    end

    return {
        kind = record.kind or 'unknown',
        persistentId = record.persistentId
    }
end

function UVIM.Ownership.setIdentity(netId, kind, persistentId)
    if not netId or type(netId) ~= "number" or netId <= 0 then
        return false, 'invalid_net_id'
    end

    local validKinds = { npc = true, player = true, unknown = true }
    if not kind or not validKinds[kind] then
        return false, 'invalid_kind'
    end

    if kind == 'player' then
        if not persistentId or type(persistentId) ~= "string" or persistentId == "" then
            return false, 'missing_persistent_id'
        end
        vehicleIdentities[netId] = {
            kind = 'player',
            persistentId = persistentId
        }
    else
        vehicleIdentities[netId] = {
            kind = kind,
            persistentId = nil
        }
    end

    return true
end

function UVIM.Ownership.clearIdentity(netId)
    if not netId then return end
    vehicleIdentities[netId] = nil
end

function UVIM.Ownership.cleanupEntity(netId)
    UVIM.Ownership.clearIdentity(netId)
end
