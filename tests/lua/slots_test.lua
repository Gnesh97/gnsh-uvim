local TestLib = require("tests.lua.testlib")
require("shared.constants")
require("shared.slots")

local test = TestLib.test
local assertEqual = TestLib.assertEqual
local assertNear = TestLib.assertNear

test("slot from normalized local coordinates - all 9 slots", function()
    -- front_left
    assertEqual(UVIM.Slots.fromNormalizedLocal(-0.5, 0.5), "front_left")
    -- front_center
    assertEqual(UVIM.Slots.fromNormalizedLocal(0.0, 0.5), "front_center")
    -- front_right
    assertEqual(UVIM.Slots.fromNormalizedLocal(0.5, 0.5), "front_right")
    -- mid_left
    assertEqual(UVIM.Slots.fromNormalizedLocal(-0.5, 0.0), "mid_left")
    -- mid_center
    assertEqual(UVIM.Slots.fromNormalizedLocal(0.0, 0.0), "mid_center")
    -- mid_right
    assertEqual(UVIM.Slots.fromNormalizedLocal(0.5, 0.0), "mid_right")
    -- rear_left
    assertEqual(UVIM.Slots.fromNormalizedLocal(-0.5, -0.5), "rear_left")
    -- rear_center
    assertEqual(UVIM.Slots.fromNormalizedLocal(0.0, -0.5), "rear_center")
    -- rear_right
    assertEqual(UVIM.Slots.fromNormalizedLocal(0.5, -0.5), "rear_right")
end)

test("slot base positions", function()
    local x, y = UVIM.Slots.basePosition("front_left")
    assertNear(x, 0.25, 1e-4)
    assertNear(y, 0.20, 1e-4)

    local mx, my = UVIM.Slots.basePosition("mid_center")
    assertNear(mx, 0.50, 1e-4)
    assertNear(my, 0.50, 1e-4)

    local rx, ry = UVIM.Slots.basePosition("rear_right")
    assertNear(rx, 0.75, 1e-4)
    assertNear(ry, 0.80, 1e-4)
end)

test("slot with jitter and boundary clamping", function()
    local x, y = UVIM.Slots.withJitter("front_left", 0.02, -0.01)
    assertNear(x, 0.27, 1e-4)
    assertNear(y, 0.19, 1e-4)

    -- Extreme clamp test
    local cx, cy = UVIM.Slots.withJitter("front_left", -0.9, -0.9)
    assertNear(cx, 0.08, 1e-4, "should clamp to 0.08")
    assertNear(cy, 0.08, 1e-4, "should clamp to 0.08")

    local hx, hy = UVIM.Slots.withJitter("rear_right", 0.9, 0.9)
    assertNear(hx, 0.92, 1e-4, "should clamp to 0.92")
    assertNear(hy, 0.92, 1e-4, "should clamp to 0.92")
end)
