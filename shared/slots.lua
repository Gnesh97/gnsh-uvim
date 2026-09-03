UVIM = UVIM or {}
UVIM.Slots = {}

local BASE_POSITIONS = {
    front_left   = { x = 0.25, y = 0.20 },
    front_center = { x = 0.50, y = 0.20 },
    front_right  = { x = 0.75, y = 0.20 },
    mid_left     = { x = 0.25, y = 0.50 },
    mid_center   = { x = 0.50, y = 0.50 },
    mid_right    = { x = 0.75, y = 0.50 },
    rear_left    = { x = 0.25, y = 0.80 },
    rear_center  = { x = 0.50, y = 0.80 },
    rear_right   = { x = 0.75, y = 0.80 }
}

function UVIM.Slots.fromNormalizedLocal(nx, ny)
    local lateral = "center"
    if nx < -0.25 then
        lateral = "left"
    elseif nx > 0.25 then
        lateral = "right"
    end

    local longitudinal = "mid"
    if ny > 0.25 then
        longitudinal = "front"
    elseif ny < -0.25 then
        longitudinal = "rear"
    end

    return string.format("%s_%s", longitudinal, lateral)
end

function UVIM.Slots.basePosition(slot)
    local pos = BASE_POSITIONS[slot]
    if not pos then
        return 0.50, 0.50
    end
    return pos.x, pos.y
end

function UVIM.Slots.withJitter(slot, jitterX, jitterY)
    local bx, by = UVIM.Slots.basePosition(slot)
    local jx = jitterX or 0
    local jy = jitterY or 0
    local x = bx + jx
    local y = by + jy

    if x < 0.08 then x = 0.08 end
    if x > 0.92 then x = 0.92 end
    if y < 0.08 then y = 0.08 end
    if y > 0.92 then y = 0.92 end

    return x, y
end
