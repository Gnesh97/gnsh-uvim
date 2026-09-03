local TestLib = require("tests.lua.testlib")
require("shared.constants")
require("config.shared")
require("config.objects")
require("shared.slots")
require("shared.weighted")
require("server.generation")
require("server.registry")
require("server.persistence")

local test = TestLib.test
local assertEqual = TestLib.assertEqual
local assertTrue = TestLib.assertTrue
local assertFalse = TestLib.assertFalse

test("persistence load valid primary", function()
    local mem = {
        ["data/player_vehicle_state.json"] = '{"schemaVersion":1,"vehicles":{"veh_1":{"generatedAmbient":true,"generatedAt":1000,"objects":[]}}}'
    }
    local adapter = {
        read = function(path) return mem[path] end,
        write = function(path, content) mem[path] = content; return true end
    }

    UVIM.Persistence.setAdapter(adapter)
    local ok = UVIM.Persistence.load()
    assertTrue(ok)

    local store = UVIM.Registry.getRawPersistentStore()
    assertTrue(store["veh_1"] ~= nil)
    assertTrue(store["veh_1"].generatedAmbient)
end)

test("persistence recover from backup when primary corrupted", function()
    local mem = {
        ["data/player_vehicle_state.json"] = '{ invalid_json ...',
        ["data/player_vehicle_state.backup.json"] = '{"schemaVersion":1,"vehicles":{"veh_backup":{"generatedAmbient":true,"generatedAt":2000,"objects":[]}}}'
    }
    local adapter = {
        read = function(path) return mem[path] end,
        write = function(path, content) mem[path] = content; return true end
    }

    UVIM.Persistence.setAdapter(adapter)
    local ok = UVIM.Persistence.load()
    assertTrue(ok)

    local store = UVIM.Registry.getRawPersistentStore()
    assertTrue(store["veh_backup"] ~= nil)
end)

test("persistence both invalid defaults to empty schema", function()
    local mem = {
        ["data/player_vehicle_state.json"] = 'broken',
        ["data/player_vehicle_state.backup.json"] = 'also broken'
    }
    local adapter = {
        read = function(path) return mem[path] end,
        write = function(path, content) mem[path] = content; return true end
    }

    UVIM.Persistence.setAdapter(adapter)
    local ok = UVIM.Persistence.load()
    assertTrue(ok)

    local store = UVIM.Registry.getRawPersistentStore()
    assertEqual(next(store), nil)
end)

test("persistence backup-first flush and dirty tracking", function()
    local mem = {
        ["data/player_vehicle_state.json"] = '{"schemaVersion":1,"vehicles":{}}'
    }
    local adapter = {
        read = function(path) return mem[path] end,
        write = function(path, content) mem[path] = content; return true end
    }

    UVIM.Persistence.setAdapter(adapter)
    UVIM.Persistence.load()

    local playerCtx = {
        kind = 'player',
        netId = 55,
        persistentId = 'veh_dirty_test'
    }
    UVIM.Registry.getOrCreate(playerCtx, 1000, function() return 0.99 end)

    assertTrue(UVIM.Persistence.isDirty())
    UVIM.Persistence.flush(true)
    assertFalse(UVIM.Persistence.isDirty())

    -- Primary must now contain veh_dirty_test
    assertTrue(mem["data/player_vehicle_state.json"]:find("veh_dirty_test") ~= nil)
    -- Backup must exist
    assertTrue(mem["data/player_vehicle_state.backup.json"] ~= nil)
end)

test("persistence cleanup expired common objects without resetting ambient flag", function()
    local mem = {
        ["data/player_vehicle_state.json"] = '{"schemaVersion":1,"vehicles":{}}'
    }
    local adapter = {
        read = function(path) return mem[path] end,
        write = function(path, content) mem[path] = content; return true end
    }

    UVIM.Persistence.setAdapter(adapter)
    UVIM.Persistence.load()

    local playerCtx = {
        kind = 'player',
        netId = 56,
        persistentId = 'veh_ttl_test'
    }
    local state = UVIM.Registry.getOrCreate(playerCtx, 1000, function() return 0.99 end)
    -- Insert an expired common object (expires at 1500)
    table.insert(state.objects, {
        instanceId = 'uvim_exp_1',
        definitionId = 'road_debris',
        source = 'ambient_player',
        slot = 'front_left',
        x = 0.25,
        y = 0.20,
        createdAt = 1000,
        expiresAt = 1500
    })
    -- Insert a player placed object (expiresAt is nil)
    table.insert(state.objects, {
        instanceId = 'uvim_placed_1',
        definitionId = 'magnetic_electronic_module',
        source = 'player_placed',
        slot = 'mid_center',
        x = 0.50,
        y = 0.50,
        createdAt = 1000,
        expiresAt = nil
    })

    assertEqual(#state.objects, 2)
    UVIM.Persistence.cleanupExpired(2000) -- Current time 2000 > 1500

    assertEqual(#state.objects, 1)
    assertEqual(state.objects[1].instanceId, 'uvim_placed_1')
    assertTrue(state.generatedAmbient, "generatedAmbient must stay true")
end)
