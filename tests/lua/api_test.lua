local TestLib = require("tests.lua.testlib")
require("shared.constants")
require("config.shared")
require("config.objects")
require("shared.slots")
require("shared.weighted")
require("shared.sanitize")
require("server.generation")
require("server.registry")
require("server.ownership")
require("server.security")
require("server.api")

local test = TestLib.test
local assertEqual = TestLib.assertEqual
local assertTrue = TestLib.assertTrue
local assertFalse = TestLib.assertFalse

test("api exports ResetAmbient clears ambient and resets flag", function()
    local pId = 'veh_api_reset'
    local ctx = {
        kind = 'player',
        netId = 888,
        persistentId = pId
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)
    local store = UVIM.Registry.getRawPersistentStore()
    table.insert(store[pId].objects, {
        instanceId = 'amb_api',
        definitionId = 'road_debris',
        source = 'ambient'
    })

    exports.uvim.ResetAmbient(pId)
    assertFalse(store[pId].generatedAmbient)
    assertEqual(#store[pId].objects, 0)
end)

test("api exports ClearVehicleObjects validates mode and executes", function()
    local pId = 'veh_api_clear'
    local ctx = {
        kind = 'player',
        netId = 889,
        persistentId = pId
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)
    local store = UVIM.Registry.getRawPersistentStore()
    table.insert(store[pId].objects, {
        instanceId = 'c_api',
        definitionId = 'loose_undertray',
        source = 'ambient'
    })

    -- Invalid mode must be rejected
    local badOk, badReason = exports.uvim.ClearVehicleObjects(pId, 'invalid_mode')
    assertFalse(badOk)
    assertEqual(badReason, 'invalid_mode')

    -- Valid mode
    local ok = exports.uvim.ClearVehicleObjects(pId, 'all')
    assertTrue(ok)
    assertEqual(#store[pId].objects, 0)
end)

test("api exports ServiceVehicle cleans common ambient by default", function()
    local pId = 'veh_api_service'
    local ctx = {
        kind = 'player',
        netId = 890,
        persistentId = pId
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)
    local store = UVIM.Registry.getRawPersistentStore()
    table.insert(store[pId].objects, {
        instanceId = 'c_srv',
        definitionId = 'loose_undertray',
        source = 'ambient'
    })
    table.insert(store[pId].objects, {
        instanceId = 'p_srv',
        definitionId = 'magnetic_electronic_module',
        source = 'player_placed'
    })

    exports.uvim.ServiceVehicle(pId)
    assertEqual(#store[pId].objects, 1)
    assertEqual(store[pId].objects[1].instanceId, 'p_srv')
end)

test("api exports GetVehicleState returns deep copy of vehicle state", function()
    local pId = 'veh_api_copy'
    local ctx = {
        kind = 'player',
        netId = 891,
        persistentId = pId
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)
    local store = UVIM.Registry.getRawPersistentStore()
    table.insert(store[pId].objects, {
        instanceId = 'copy_obj_1',
        definitionId = 'road_debris',
        source = 'ambient',
        slot = 'front_center'
    })

    local copy = exports.uvim.GetVehicleState(pId)
    assertTrue(copy ~= nil)
    assertEqual(#copy.objects, 1)
    assertEqual(copy.objects[1].instanceId, 'copy_obj_1')

    -- Modifying copy does not alter store
    copy.objects[1].instanceId = 'tampered'
    assertEqual(store[pId].objects[1].instanceId, 'copy_obj_1')
end)

test("api exports RequestPlacement validates input and creates authorization", function()
    -- Invalid source
    local ok1, err1 = exports.uvim.RequestPlacement(nil, 'magnetic_electronic_module')
    assertFalse(ok1)
    assertEqual(err1, 'invalid_source')

    -- Invalid definition
    local ok2, err2 = exports.uvim.RequestPlacement(1, 'non_existent_item')
    assertFalse(ok2)
    assertEqual(err2, 'definition_invalid')

    -- Non-placeable definition
    local ok3, err3 = exports.uvim.RequestPlacement(1, 'loose_undertray')
    assertFalse(ok3)
    assertEqual(err3, 'not_player_placeable')

    -- Valid placement
    local ok4, authId = exports.uvim.RequestPlacement(1, 'magnetic_electronic_module')
    assertTrue(ok4)
    assertTrue(type(authId) == 'string')
    assertTrue(authId:find('pl_') ~= nil)
end)

test("api checkTool resolves tool availability safely", function()
    -- No tool required always passes
    local ok1 = UVIM.API.checkTool(1, nil)
    assertTrue(ok1)

    local ok2 = UVIM.API.checkTool(1, '')
    assertTrue(ok2)

    -- Tool required but no integration configured
    Config.ToolCheck.resource = nil
    local ok3, err3 = UVIM.API.checkTool(1, 'screwdriver')
    assertFalse(ok3)
    assertEqual(err3, 'tool_check_unavailable')
end)
