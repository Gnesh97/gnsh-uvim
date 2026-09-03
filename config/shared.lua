Config = Config or {}

Config.StartDistance = 3.0
Config.AbortDistance = 4.0
Config.MaxStartSpeed = 0.25
Config.MaxInspectionSpeed = 0.50
Config.SessionMonitorMs = 250

Config.Generation = {
    npc = {
        objectPresentChance = 0.18,
        categoryWeights = {
            common = 75.00,
            suspicious = 19.00,
            illegal = 5.00,
            critical = 1.00
        }
    },

    player = {
        objectPresentChance = 0.06,
        categoryWeights = {
            common = 97.00,
            suspicious = 2.50,
            illegal = 0.45,
            critical = 0.05
        }
    },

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

Config.Debug = {
    enabled = false
}
