UVIM = UVIM or {}

UVIM.Constants = {
    OwnershipKind = {
        NPC = 'npc',
        PLAYER = 'player',
        UNKNOWN = 'unknown'
    },

    Source = {
        AMBIENT_NPC = 'ambient_npc',
        AMBIENT_PLAYER = 'ambient_player',
        AMBIENT_UNKNOWN = 'ambient_unknown',
        PLAYER_PLACED = 'player_placed'
    },

    Category = {
        COMMON = 'common',
        SUSPICIOUS = 'suspicious',
        ILLEGAL = 'illegal',
        CRITICAL = 'critical'
    },

    CategoryOrder = {
        'common',
        'suspicious',
        'illegal',
        'critical'
    },

    Slots = {
        'front_left',
        'front_center',
        'front_right',
        'mid_left',
        'mid_center',
        'mid_right',
        'rear_left',
        'rear_center',
        'rear_right'
    },

    ZoomLevels = { 1.0, 1.5, 2.0 },

    SchemaVersion = 1
}
