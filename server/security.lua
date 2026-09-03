UVIM = UVIM or {}
UVIM.Security = {}

local activeInspections = {}
local removalTokens = {}
local rateLimits = {}
local placementAuthorizations = {}

local RATE_CONFIG = {
    start_inspection = { windowMs = 3000, max = 3 },
    examine          = { windowMs = 2000, max = 8 },
    place            = { windowMs = 5000, max = 4 },
    remove           = { windowMs = 5000, max = 4 }
}

local function currentMs()
    if GetGameTimer then
        return GetGameTimer()
    end
    return math.floor(os.clock() * 1000)
end

function UVIM.Security.allow(src, action, nowMs)
    local n = nowMs or currentMs()
    local cfg = RATE_CONFIG[action]
    if not cfg then return true end

    rateLimits[src] = rateLimits[src] or {}
    local record = rateLimits[src][action]
    if not record then
        rateLimits[src][action] = { count = 1, resetAt = n + cfg.windowMs }
        return true
    end

    if n > record.resetAt then
        record.count = 1
        record.resetAt = n + cfg.windowMs
        return true
    end

    if record.count >= cfg.max then
        return false
    end

    record.count = record.count + 1
    return true
end

function UVIM.Security.beginInspection(src, netId, sessionId, nowMs)
    local n = nowMs or currentMs()
    local sid = sessionId or string.format("inspect_%x_%x", src, n)
    activeInspections[src] = {
        sessionId = sid,
        netId = netId,
        startedAt = n
    }
    return sid
end

function UVIM.Security.endInspection(src)
    if not src then return end
    activeInspections[src] = nil
end

function UVIM.Security.getInspection(src)
    return activeInspections[src]
end

function UVIM.Security.issueRemovalToken(src, vehicleKey, instanceId, slot, nowMs)
    local n = nowMs or currentMs()
    local ttl = (Config and Config.RemovalTokenTtlMs) or 60000
    local token = string.format("rm_%x_%x_%x", src, n, math.random(1, 0xffff))

    removalTokens[token] = {
        token = token,
        source = src,
        vehicleKey = vehicleKey,
        instanceId = instanceId,
        slot = slot,
        expiresAt = n + ttl,
        consumed = false
    }

    return token, removalTokens[token].expiresAt
end

function UVIM.Security.consumeRemovalToken(src, token, nowMs)
    local n = nowMs or currentMs()
    local record = removalTokens[token]
    if not record then
        return false, 'invalid_token'
    end

    if record.source ~= src then
        return false, 'source_mismatch'
    end

    if record.consumed then
        return false, 'token_already_consumed'
    end

    if n > record.expiresAt then
        removalTokens[token] = nil
        return false, 'token_expired'
    end

    record.consumed = true
    removalTokens[token] = nil
    return true, record
end

function UVIM.Security.invalidateObjectTokens(instanceId)
    if not instanceId then return end
    for token, record in pairs(removalTokens) do
        if record.instanceId == instanceId then
            removalTokens[token] = nil
        end
    end
end

-- Placement authorizations
function UVIM.Security.createPlacementAuth(src, definitionId, nowMs)
    local n = nowMs or currentMs()
    local authId = string.format("pl_%x_%x_%x", src, n, math.random(1, 0xffff))
    placementAuthorizations[authId] = {
        authorizationId = authId,
        source = src,
        definitionId = definitionId,
        expiresAt = n + 30000,
        consumed = false
    }
    return authId
end

function UVIM.Security.consumePlacementAuth(src, authId, nowMs)
    local n = nowMs or currentMs()
    local record = placementAuthorizations[authId]
    if not record then
        return false, 'invalid_auth'
    end

    if record.source ~= src then
        return false, 'source_mismatch'
    end

    if record.consumed then
        return false, 'auth_already_consumed'
    end

    if n > record.expiresAt then
        placementAuthorizations[authId] = nil
        return false, 'auth_expired'
    end

    record.consumed = true
    placementAuthorizations[authId] = nil
    return true, record
end

function UVIM.Security.cleanupPlayer(src)
    activeInspections[src] = nil
    rateLimits[src] = nil
    for token, rec in pairs(removalTokens) do
        if rec.source == src then
            removalTokens[token] = nil
        end
    end
    for authId, rec in pairs(placementAuthorizations) do
        if rec.source == src then
            placementAuthorizations[authId] = nil
        end
    end
end

if AddEventHandler then
    AddEventHandler('playerDropped', function()
        local src = source
        UVIM.Security.cleanupPlayer(src)
    end)
end
