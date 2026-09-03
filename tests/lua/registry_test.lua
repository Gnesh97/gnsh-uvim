local TestLib = require("tests.lua.testlib")
require("shared.constants")
require("config.shared")
require("config.objects")
require("shared.slots")
require("shared.weighted")
require("server.generation")
require("server.registry")
require("server.ownership")

local test = TestLib.test
local assertEqual = TestLib.assertEqual
local assertTrue = TestLib.assertTrue
local assertFalse = TestLib.assertFalse

test("registry stores are independent and keyed properly", function()
    local npcCtx = {
        kind = 'npc',
        netId = 10,
        entitySessionKey = 'entity_10_abc',
        persistentId = nil
    }

    local unknownCtx = {
        kind = 'unknown',
        netId = 20,
        entitySessionKey = 'entity_20_xyz',
        persistentId = nil
    }

    local playerCtx = {
        kind = 'player',
        netId = 30,
        entitySessionKey = 'entity_30_foo',
        persistentId = 'veh_garage_1'
    }

    -- Fixed rng to produce 0 objects
    local zeroRng = function() return 0.99 end
    local s1 = UVIM.Registry.getOrCreate(npcCtx, 1000, zeroRng)
    local s2 = UVIM.Registry.getOrCreate(unknownCtx, 1000, zeroRng)
    local s3 = UVIM.Registry.getOrCreate(playerCtx, 1000, zeroRng)

    assertTrue(s1 ~= s2 and s2 ~= s3)
    assertTrue(s1.generatedAmbient)
    assertTrue(s2.generatedAmbient)
    assertTrue(s3.generatedAmbient)
end)

test("registry no reroll when generatedAmbient is true", function()
    local ctx = {
        kind = 'npc',
        netId = 11,
        entitySessionKey = 'entity_11_abc',
        persistentId = nil
    }

    local called = 0
    local rng = function()
        called = called + 1
        return 0.99 -- no object
    end

    local state1 = UVIM.Registry.getOrCreate(ctx, 1000, rng)
    assertEqual(#state1.objects, 0)
    assertTrue(state1.generatedAmbient)

    -- Second call must NOT re-roll even if objects is empty
    local state2 = UVIM.Registry.getOrCreate(ctx, 1001, function()
        error("RNG should not be called again!")
    end)

    assertEqual(state1, state2)
    assertEqual(#state2.objects, 0)
end)

test("player persistentId returns same state across different netIds", function()
    local ctx1 = {
        kind = 'player',
        netId = 100,
        entitySessionKey = 'entity_100_aaa',
        persistentId = 'veh_stable_99'
    }

    local ctx2 = {
        kind = 'player',
        netId = 200, -- different netId
        entitySessionKey = 'entity_200_bbb',
        persistentId = 'veh_stable_99' -- same persistentId
    }

    local zeroRng = function() return 0.99 end
    local s1 = UVIM.Registry.getOrCreate(ctx1, 1000, zeroRng)
    local s2 = UVIM.Registry.getOrCreate(ctx2, 1001, zeroRng)

    assertEqual(s1, s2)
end)

test("player placement adds valid object with player_placed source", function()
    local ctx = {
        kind = 'player',
        netId = 105,
        entitySessionKey = 'entity_105_aaa',
        persistentId = 'veh_placement_1'
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)

    local ok, inst = UVIM.Registry.addPlayerPlaced(ctx, 'magnetic_electronic_module', 'mid_center', 1050, function() return 0.5 end)
    assertTrue(ok)
    assertEqual(inst.definitionId, 'magnetic_electronic_module')
    assertEqual(inst.source, 'player_placed')
    assertEqual(inst.slot, 'mid_center')

    local fetched = UVIM.Registry.getObject(ctx, inst.instanceId)
    assertEqual(fetched, inst)

    -- Placement of non-placeable object should fail
    local badOk, badReason = UVIM.Registry.addPlayerPlaced(ctx, 'loose_undertray', 'mid_center', 1050)
    assertFalse(badOk)
    assertEqual(badReason, 'not_player_placeable')
end)

test("registry remove object", function()
    local ctx = {
        kind = 'npc',
        netId = 120,
        entitySessionKey = 'entity_120_rem',
        persistentId = nil
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)
    local ok, inst = UVIM.Registry.addPlayerPlaced(ctx, 'magnetic_electronic_module', 'rear_left', 1050)
    assertTrue(ok)

    local rmOk, rmInst = UVIM.Registry.removeObject(ctx, inst.instanceId)
    assertTrue(rmOk)
    assertEqual(rmInst.instanceId, inst.instanceId)

    local fetched = UVIM.Registry.getObject(ctx, inst.instanceId)
    assertEqual(fetched, nil)

    local rmFail, failReason = UVIM.Registry.removeObject(ctx, inst.instanceId)
    assertFalse(rmFail)
    assertEqual(failReason, 'not_found')
end)

test("ownership resolution defaults to unknown", function()
    local res = UVIM.Ownership.resolve(9999)
    assertEqual(res.kind, 'unknown')
    assertEqual(res.persistentId, nil)

    -- Register valid player identity
    UVIM.Ownership.setIdentity(123, 'player', 'garage_123')
    local pRes = UVIM.Ownership.resolve(123)
    assertEqual(pRes.kind, 'player')
    assertEqual(pRes.persistentId, 'garage_123')

    -- Clear identity
    UVIM.Ownership.clearIdentity(123)
    local cRes = UVIM.Ownership.resolve(123)
    assertEqual(cRes.kind, 'unknown')
end)

test("registry clearPersistentVehicle with different modes", function()
    local pId = 'veh_clear_test'
    local ctx = {
        kind = 'player',
        netId = 555,
        entitySessionKey = 'entity_555',
        persistentId = pId
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)

    -- Add common ambient, illegal ambient, and player placed
    local store = UVIM.Registry.getRawPersistentStore()
    table.insert(store[pId].objects, {
        instanceId = 'c1',
        definitionId = 'loose_undertray',
        source = 'ambient'
    })
    table.insert(store[pId].objects, {
        instanceId = 'i1',
        definitionId = 'concealed_contraband_pack',
        source = 'ambient'
    })
    table.insert(store[pId].objects, {
        instanceId = 'p1',
        definitionId = 'magnetic_electronic_module',
        source = 'player_placed'
    })

    assertEqual(#store[pId].objects, 3)

    -- Mode: common_ambient_only (should remove loose_undertray, keep others)
    UVIM.Registry.clearPersistentVehicle(pId, 'common_ambient_only')
    assertEqual(#store[pId].objects, 2)
    assertEqual(store[pId].objects[1].instanceId, 'i1')
    assertEqual(store[pId].objects[2].instanceId, 'p1')

    -- Mode: ambient_only (should remove i1, keep p1)
    UVIM.Registry.clearPersistentVehicle(pId, 'ambient_only')
    assertEqual(#store[pId].objects, 1)
    assertEqual(store[pId].objects[1].instanceId, 'p1')

    -- Mode: all (should clear everything)
    UVIM.Registry.clearPersistentVehicle(pId, 'all')
    assertEqual(#store[pId].objects, 0)
end)

test("registry resetAmbient clears ambient and resets generatedAmbient flag", function()
    local pId = 'veh_reset_test'
    local ctx = {
        kind = 'player',
        netId = 777,
        entitySessionKey = 'entity_777',
        persistentId = pId
    }

    UVIM.Registry.getOrCreate(ctx, 1000, function() return 0.99 end)
    local store = UVIM.Registry.getRawPersistentStore()
    table.insert(store[pId].objects, {
        instanceId = 'amb_1',
        definitionId = 'road_debris',
        source = 'ambient'
    })
    assertTrue(store[pId].generatedAmbient)

    UVIM.Registry.resetAmbient(pId)
    assertFalse(store[pId].generatedAmbient)
    assertEqual(#store[pId].objects, 0)
end)

