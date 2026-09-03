Config = Config or {}

local ALL_SLOTS = {
    'front_left', 'front_center', 'front_right',
    'mid_left', 'mid_center', 'mid_right',
    'rear_left', 'rear_center', 'rear_right'
}

Config.Objects = {
    loose_undertray = {
        id = 'loose_undertray',
        category = 'common',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = false,
        visualId = 'loose_undertray',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 2000,
        requiredTool = nil,
        ttlPolicy = 'common_ambient',
        examination = {
            heading = 'LOOSE UNDERBODY PANEL',
            lines = {
                'A plastic underbody panel appears partially detached.',
                'No obvious threat indicators are visible.'
            },
            warning = nil
        }
    },

    road_debris = {
        id = 'road_debris',
        category = 'common',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = false,
        visualId = 'road_debris',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 2000,
        requiredTool = nil,
        ttlPolicy = 'common_ambient',
        examination = {
            heading = 'ROAD DEBRIS',
            lines = {
                'A piece of asphalt road debris is wedged against the subframe.',
                'No fixtures or wiring attached.'
            },
            warning = nil
        }
    },

    heat_shield_fragment = {
        id = 'heat_shield_fragment',
        category = 'common',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = false,
        visualId = 'heat_shield_fragment',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 2000,
        requiredTool = nil,
        ttlPolicy = 'common_ambient',
        examination = {
            heading = 'DAMAGED HEAT SHIELD',
            lines = {
                'A thin metallic heat shield section is rattling loose near the exhaust tunnel.'
            },
            warning = nil
        }
    },

    loose_cable_clip = {
        id = 'loose_cable_clip',
        category = 'common',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = false,
        visualId = 'loose_cable_clip',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 2000,
        requiredTool = nil,
        ttlPolicy = 'common_ambient',
        examination = {
            heading = 'LOOSE WIRING HARNESS CLIP',
            lines = {
                'A factory harness retainer has slipped from its chassis slot.',
                'OEM loom intact.'
            },
            warning = nil
        }
    },

    old_service_tag = {
        id = 'old_service_tag',
        category = 'common',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = false,
        visualId = 'old_service_tag',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 2000,
        requiredTool = nil,
        ttlPolicy = 'common_ambient',
        examination = {
            heading = 'WEATHERED SERVICE TAG',
            lines = {
                'A faded oil-change/inspection tag is wired around an undercarriage brace.'
            },
            warning = nil
        }
    },

    harmless_electronic_junk = {
        id = 'harmless_electronic_junk',
        category = 'common',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = false,
        visualId = 'harmless_electronic_junk',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 2000,
        requiredTool = nil,
        ttlPolicy = 'common_ambient',
        examination = {
            heading = 'DISCARDED ELECTRONIC SCRAP',
            lines = {
                'An inert piece of road scrap or damaged connector with no power source.'
            },
            warning = nil
        }
    },

    magnetic_electronic_module = {
        id = 'magnetic_electronic_module',
        category = 'suspicious',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = true,
        visualId = 'magnetic_electronic_module',
        allowedSlots = ALL_SLOTS,
        renderScale = 0.9,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 5000,
        requiredTool = nil,
        ttlPolicy = 'none',
        examination = {
            heading = 'SMALL ATTACHED OBJECT',
            lines = {
                'A compact rectangular device is attached to the chassis by a magnetic mount.',
                'Visible features:',
                '• sealed casing',
                '• small antenna',
                '• indicator aperture'
            },
            warning = nil
        }
    },

    unknown_wired_module = {
        id = 'unknown_wired_module',
        category = 'suspicious',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = true,
        visualId = 'unknown_wired_module',
        allowedSlots = ALL_SLOTS,
        renderScale = 0.9,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 5000,
        requiredTool = nil,
        ttlPolicy = 'none',
        examination = {
            heading = 'AFTERMARKET WIRED MODULE',
            lines = {
                'A small non-OEM module spliced into vehicle power cabling.',
                'Housing is sealed with black silicone.'
            },
            warning = nil
        }
    },

    sealed_small_package = {
        id = 'sealed_small_package',
        category = 'suspicious',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = true,
        visualId = 'sealed_small_package',
        allowedSlots = ALL_SLOTS,
        renderScale = 0.9,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 5000,
        requiredTool = nil,
        ttlPolicy = 'none',
        examination = {
            heading = 'CONCEALED WRAPPED BUNDLE',
            lines = {
                'A small bundle wrapped tightly in waterproof tape, wedged above a frame rail.'
            },
            warning = nil
        }
    },

    concealed_contraband_pack = {
        id = 'concealed_contraband_pack',
        category = 'illegal',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = true,
        visualId = 'concealed_contraband_pack',
        allowedSlots = ALL_SLOTS,
        renderScale = 0.95,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 5000,
        requiredTool = nil,
        ttlPolicy = 'none',
        examination = {
            heading = 'SUSPICIOUS TAPED CONTAINER',
            lines = {
                'A heavy waterproof plastic cylinder strapped to the underbody rail with zip ties.'
            },
            warning = nil
        }
    },

    concealed_narcotics_pack = {
        id = 'concealed_narcotics_pack',
        category = 'illegal',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = true,
        visualId = 'concealed_narcotics_pack',
        allowedSlots = ALL_SLOTS,
        renderScale = 0.95,
        discoveryHoldMs = 1200,
        removable = true,
        removalDurationMs = 5000,
        requiredTool = nil,
        ttlPolicy = 'none',
        examination = {
            heading = 'MAGNETIC CONTRABAND POUCH',
            lines = {
                'A rubberized magnetic pouch tucked against the fuel tank heat shield.'
            },
            warning = nil
        }
    },

    hazardous_wired_assembly = {
        id = 'hazardous_wired_assembly',
        category = 'critical',
        ambientWeight = 1.0,
        ambientEnabled = true,
        playerPlaceable = true,
        visualId = 'hazardous_wired_assembly',
        allowedSlots = ALL_SLOTS,
        renderScale = 1.0,
        discoveryHoldMs = 1200,
        removable = false,
        removalDurationMs = 0,
        requiredTool = nil,
        ttlPolicy = 'none',
        examination = {
            heading = 'COMPLEX ELECTRONIC ASSEMBLY',
            lines = {
                'Multiple wires are visible.',
                'A compact power source appears attached.',
                'The assembly is secured directly to the chassis.',
                'Further handling may be unsafe.'
            },
            warning = 'UNSAFE TO REMOVE'
        }
    }
}
