local TestLib = require("tests.lua.testlib")
require("shared.constants")
require("shared.weighted")

local test = TestLib.test
local assertEqual = TestLib.assertEqual
local assertTrue = TestLib.assertTrue

local keys = { 'common', 'suspicious', 'illegal', 'critical' }
local weights = {
    common = 75.0,
    suspicious = 19.0,
    illegal = 5.0,
    critical = 1.0
}

test("weighted choose first range", function()
    local res = UVIM.Weighted.choose(weights, 0.0, keys)
    assertEqual(res, 'common', "0.0 should be common")
    local res2 = UVIM.Weighted.choose(weights, 0.749, keys)
    assertEqual(res2, 'common', "0.749 should be common")
end)

test("weighted choose middle ranges", function()
    local res = UVIM.Weighted.choose(weights, 0.75, keys)
    assertEqual(res, 'suspicious', "0.75 should be suspicious")
    local res2 = UVIM.Weighted.choose(weights, 0.939, keys)
    assertEqual(res2, 'suspicious', "0.939 should be suspicious")
    local res3 = UVIM.Weighted.choose(weights, 0.94, keys)
    assertEqual(res3, 'illegal', "0.94 should be illegal")
end)

test("weighted choose last range", function()
    local res = UVIM.Weighted.choose(weights, 0.99, keys)
    assertEqual(res, 'critical', "0.99 should be critical")
    local res2 = UVIM.Weighted.choose(weights, 0.9999, keys)
    assertEqual(res2, 'critical', "0.9999 should be critical")
end)

test("weighted choose non-100 total", function()
    local customWeights = { a = 10, b = 30 }
    local customKeys = { 'a', 'b' }
    -- total 40: a is [0, 10) -> [0, 0.25), b is [10, 40) -> [0.25, 1.0)
    assertEqual(UVIM.Weighted.choose(customWeights, 0.1, customKeys), 'a', "0.1 should be a")
    assertEqual(UVIM.Weighted.choose(customWeights, 0.26, customKeys), 'b', "0.26 should be b")
end)

test("weighted choose empty or zero weights", function()
    assertEqual(UVIM.Weighted.choose({}, 0.5, {}), nil, "empty should return nil")
    assertEqual(UVIM.Weighted.choose({ a = 0, b = 0 }, 0.5, { 'a', 'b' }), nil, "zero total should return nil")
end)

test("weighted choose ignores non-positive weights", function()
    local badWeights = { a = -5, b = 10, c = 0 }
    local badKeys = { 'a', 'b', 'c' }
    assertEqual(UVIM.Weighted.choose(badWeights, 0.5, badKeys), 'b', "only positive should be selected")
end)

test("weighted choose deterministic key order", function()
    local equalWeights = { x = 50, y = 50 }
    assertEqual(UVIM.Weighted.choose(equalWeights, 0.1, { 'x', 'y' }), 'x')
    assertEqual(UVIM.Weighted.choose(equalWeights, 0.1, { 'y', 'x' }), 'y')
end)
