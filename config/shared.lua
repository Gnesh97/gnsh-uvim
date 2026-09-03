Config = Config or {}

Config.StartDistance = 3.0
Config.AbortDistance = 4.0
Config.MaxStartSpeed = 0.25
Config.MaxInspectionSpeed = 0.50
Config.SessionMonitorMs = 250

-- =============================================================================
-- PROCEDURAL AMBIENT OBJECT GENERATION CONFIGURATION
-- =============================================================================
-- Araçların altına rastgele obje spawn olma oranları ve kategori ağırlıkları.
-- Test modunda obje bulmayı kolaylaştırmak için oranlar artırılmıştır.
-- 
-- ORİJİNAL / VARSAYILAN PROD DEĞERLERİ:
--   npc.objectPresentChance = 0.18 (%18)
--   npc.categoryWeights = { common = 75.00, suspicious = 19.00, illegal = 5.00, critical = 1.00 }
--   player.objectPresentChance = 0.06 (%6)
--   player.categoryWeights = { common = 97.00, suspicious = 2.50, illegal = 0.45, critical = 0.05 }
--   unknown.objectPresentChance = 0.06 (%6)
--   unknown.categoryWeights = { common = 97.00, suspicious = 2.50, illegal = 0.45, critical = 0.05 }
-- =============================================================================
Config.Generation = {
    -- NPC Araçları (Park halindeki veya trafikteki NPC araçları)
    npc = {
        objectPresentChance = 0.18,
        categoryWeights = {
            common = 75.00,
            suspicious = 19.00,
            illegal = 5.00,
            critical = 1.00
        }
    },

    -- Oyuncuya Ait Araçlar (Veritabanında kayıtlı / player-owned)
    player = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    },

    -- Sahipliği Tespit Edilemeyen Diğer Araçlar
    unknown = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    }
}

Config.CommonTtlHours = { min = 72, max = 168 }
Config.DiscoveryHoldMs = 1200
Config.RemovalTokenTtlMs = 60000
Config.PersistenceDebounceMs = 2000
Config.CleanupIntervalMs = 60000

Config.RemovalDurations = {
    common = 2000,
    suspicious = 5000,
    illegal = 5000
}

Config.ToolCheck = {
    resource = nil,
    export = nil
}

Config.InspectionPropModel = nil

Config.Target = {
    enabled = true,
    type = 'auto', -- 'auto' (ox_target veya qb-target algılar), 'qb-target', 'ox_target', veya 'none'
    inspectLabel = 'Araç Altını İncele (UVIM)',
    removeLabel = 'Tespit Edilen Parçayı Sök (UVIM)'
}

Config.Debug = {
    enabled = true
}
