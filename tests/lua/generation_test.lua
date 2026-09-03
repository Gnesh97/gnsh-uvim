local TestLib = require("tests.lua.testlib")
require("shared.constants")
require("config.shared")
require("config.objects")
require("shared.slots")
require("shared.weighted")
require("shared.sanitize")
require("server.generation")

local test = TestLib.test
local assertEqual = TestLib.assertEqual
local assertTrue = TestLib.assertTrue
local assertFalse = TestLib.assertFalse
local assertNear = TestLib.assertNear

test("sanitize for NUI strips sensitive fields", function()
    local instance = {
        instanceId = 'uvim_12345',
        definitionId = 'magnetic_electronic_module',
        source = 'ambient_npc',
        slot = 'rear_left',
        x = 0.68,
        y = 0.44,
        rotation = 12,
        scale = 0.9,
        createdAt = 1000,
        expiresAt = nil
    }

    local sanitized = UVIM.Sanitize.forNUI(instance)
    assertEqual(sanitized.instanceId, 'uvim_12345')
    assertEqual(sanitized.visualId, 'magnetic_electronic_module')
    assertNear(sanitized.x, 0.68, 1e-4)
    assertNear(sanitized.y, 0.44, 1e-4)
    assertEqual(sanitized.rotation, 12)
    assertNear(sanitized.scale, 0.9, 1e-4)
    assertEqual(sanitized.discoveryHoldMs, 1200)

    -- Must NOT contain category, source, slot, createdAt, expiresAt
    assertEqual(sanitized.category, nil)
    assertEqual(sanitized.source, nil)
    assertEqual(sanitized.slot, nil)
    assertEqual(sanitized.createdAt, nil)
    assertEqual(sanitized.expiresAt, nil)
end)

test("generation profile selection fallback", function()
    local npcProfile = UVIM.Generation.profileFor('npc')
    assertEqual(npcProfile.objectPresentChance, Config.Generation.npc.objectPresentChance)

    local playerProfile = UVIM.Generation.profileFor('player')
    assertEqual(playerProfile.objectPresentChance, Config.Generation.player.objectPresentChance)

    -- Unknown / invalid fallback to conservative player profile
    local unknownProfile = UVIM.Generation.profileFor('unknown')
    assertEqual(unknownProfile.objectPresentChance, Config.Generation.unknown.objectPresentChance)

    local fallbackProfile = UVIM.Generation.profileFor('invalid_garbage')
    assertEqual(fallbackProfile.objectPresentChance, Config.Generation.unknown.objectPresentChance)
end)

test("generation presence boundaries", function()
    local npcChance = Config.Generation.npc.objectPresentChance
    local playerChance = Config.Generation.player.objectPresentChance

    -- NPC roll below threshold => present
    local seq = { npcChance - 0.001, 0.1, 0.1, 0.1, 0.5, 0.5, 0.5 }
    local i = 0
    local rng = function()
        i = i + 1
        return seq[i] or 0.5
    end
    local state = UVIM.Generation.generateAmbient('npc', rng, 1000)
    assertTrue(state.generatedAmbient)
    assertEqual(#state.objects, 1)

    -- NPC roll at threshold => absent
    i = 0
    local rng2 = function() return npcChance end
    local state2 = UVIM.Generation.generateAmbient('npc', rng2, 1000)
    assertTrue(state2.generatedAmbient)
    assertEqual(#state2.objects, 0)

    -- Player roll below threshold => present
    local seqPlayer = { playerChance - 0.001, 0.1, 0.1, 0.1, 0.5, 0.5, 0.5 }
    local iPlayer = 0
    local rng3 = function()
        iPlayer = iPlayer + 1
        return seqPlayer[iPlayer] or 0.5
    end
    local state3 = UVIM.Generation.generateAmbient('player', rng3, 1000)
    assertTrue(state3.generatedAmbient)
    assertEqual(#state3.objects, 1)

    -- Player roll at threshold => absent
    local rng4 = function() return playerChance end
    local state4 = UVIM.Generation.generateAmbient('player', rng4, 1000)
    assertTrue(state4.generatedAmbient)
    assertEqual(#state4.objects, 0)
end)

test("generation category selection and instance properties", function()
    -- Force roll into critical category for NPC
    -- Category roll: 0.995 (critical is highest order)
    local seq = { 0.01, 0.995, 0.5, 0.5, 0.5, 0.5 }
    local idx = 0
    local rng = function()
        idx = idx + 1
        return seq[idx] or 0.5
    end

    local state = UVIM.Generation.generateAmbient('npc', rng, 2000)
    assertEqual(#state.objects, 1)
    local obj = state.objects[1]
    assertEqual(obj.definitionId, 'hazardous_wired_assembly')
    assertEqual(obj.source, 'ambient_npc')
    assertEqual(obj.expiresAt, nil, "critical has no ttl")
    assertTrue(obj.x >= 0.08 and obj.x <= 0.92)
    assertTrue(obj.y >= 0.08 and obj.y <= 0.92)
end)

test("statistical smoke check with deterministic pseudo-rng", function()
    -- Linear congruential pseudo-rng
    local seed = 123456789
    local function lcg()
        seed = (1103515245 * seed + 12345) % 2147483648
        return seed / 2147483648
    end

    local samples = 10000
    local npcPresent = 0
    for _ = 1, samples do
        local state = UVIM.Generation.generateAmbient('npc', lcg, 1000)
        if #state.objects > 0 then
            npcPresent = npcPresent + 1
        end
    end

    local rate = npcPresent / samples
    local expectedRate = Config.Generation.npc.objectPresentChance
    -- Expected +- 0.03 for 10,000 samples
    assertTrue(rate >= (expectedRate - 0.03) and rate <= (expectedRate + 0.03), string.format("NPC ambient rate %.4f outside sanity band for expected %.4f", rate, expectedRate))
end)
