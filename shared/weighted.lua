UVIM = UVIM or {}
UVIM.Weighted = {}

function UVIM.Weighted.choose(weights, roll, orderedKeys)
    if not weights then return nil end
    local keys = orderedKeys
    if not keys then
        keys = {}
        for k in pairs(weights) do
            table.insert(keys, k)
        end
        table.sort(keys)
    end

    local total = 0
    for _, k in ipairs(keys) do
        local w = weights[k]
        if type(w) == "number" and w > 0 then
            total = total + w
        end
    end

    if total <= 0 then return nil end

    local currentRoll = roll
    if type(currentRoll) ~= "number" then
        currentRoll = math.random()
    end
    -- Clamp roll to [0, 1)
    if currentRoll < 0 then currentRoll = 0 end
    if currentRoll >= 1 then currentRoll = 0.9999999999 end

    local target = currentRoll * total
    local running = 0
    local lastPositiveKey = nil

    for _, k in ipairs(keys) do
        local w = weights[k]
        if type(w) == "number" and w > 0 then
            lastPositiveKey = k
            if target < (running + w) then
                return k
            end
            running = running + w
        end
    end

    return lastPositiveKey
end
