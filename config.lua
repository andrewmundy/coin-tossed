-- Game Configuration
-- Centralized balance values for easy tweaking

local Config = {}

-- ============================================================================
-- COIN UPGRADE COSTS (in souls)
-- ============================================================================
Config.COIN_UPGRADE_COSTS = {
    level_1_to_2 = 5000,  -- Level 1 -> Level 2
    level_2_to_3 = 12000, -- Level 2 -> Level 3 (reduced from 20000)
    level_3_to_4 = 60000, -- Level 3 -> Level 4
    level_4_to_5 = 200000 -- Level 4 -> Level 5
}

-- ============================================================================
-- POWER METER SETTINGS
-- ============================================================================
Config.POWER_METER = {
    base_speed = 2.1,              -- Base cycles per second (reduced from 2.3)
    return_speed_multiplier = 4.0, -- Return speed multiplier (5x faster)

    -- Zone positions and sizes (positions are 0.0-1.0, sizes are percentage points 0-100)
    -- Arrays allow multiple zones of each type
    -- Heads zones can have levels (1-3) with multipliers:
    --   Level 1: 1.0x multiplier (default if not specified)
    --   Level 2: 1.25x multiplier
    --   Level 3: 1.5x multiplier
    heads = {
        {
            position = 0.15,
            size = 10, -- Size in percentage points
            level = 2
        },
        {
            position = 0.6,
            size = 25,
            level = 1
        },
    },
    edge = {
        {
            position = 0.05, -- Position along the meter (58%)
            size = 2         -- Size in percentage points (XXS size)
        }
        -- Add more edge zones here as needed:
        -- { position = 0.8, size = 1.5 },
    }
}

-- ============================================================================
-- BATTLE MODE DEFENSE METER
-- ============================================================================
Config.DEFENSE_METER = {
    -- Zone definitions: position (0-1), size (percentage points), type, color, glow
    zones = {
        {
            type = "dodge",
            position = 0.05, -- Start at beginning
            size = 20,       -- 12% of bar (increased from 8%)
            color = "heads", -- Uses heads color (yellow)
            glow = false,    -- Enable glow effect
            label = "DODGE"
        },
        {
            type = "fail",
            position = nil,  -- Auto-calculated (after dodge)
            size = 5,        -- Larger gap (increased from 4%)
            color = "tails", -- Red
            glow = false,
            label = nil      -- No label for fail zones
        },
        {
            type = "block",
            position = nil,                   -- Auto-calculated
            size = 30,                        -- 20% of bar (increased from 15%)
            color = "custom",                 -- Custom color (blue)
            custom_color = { 0.3, 0.7, 1.0 }, -- Bright blue
            glow = false,
            label = "BLOCK"
        },
        {
            type = "fail",
            position = nil,
            size = 5, -- Larger gap (increased from 4%)
            color = "tails",
            glow = false,
            label = nil
        },
        {
            type = "parry",
            position = nil,
            size = 15,      -- 15% of bar (increased from 10%)
            color = "edge", -- Uses edge color (yellow)
            glow = true,
            label = "PARRY"
        },
        {
            type = "fail",
            position = nil, -- Remaining space
            size = nil,     -- Auto-fill
            color = "tails",
            glow = false,
            label = nil
        }
    },

    -- Passive bonuses affect zone sizes (multipliers)
    bonus_scaling = {
        parry = 100, -- parry_bonus * 100 added to parry size
        block = 50,  -- block_bonus * 50 added to block size
        dodge = 50   -- dodge_bonus * 50 added to dodge size
    },

    -- Size clamps (min, max percentages)
    size_limits = {
        parry = { min = 5, max = 20 },  -- Increased from min=3, max=15
        block = { min = 15, max = 35 }, -- Increased from min=10, max=30
        dodge = { min = 8, max = 20 },  -- Increased from min=5, max=15
        fail = { min = 5, max = 12 }    -- Increased from min=2, max=6
    }
}

-- ============================================================================
-- BATTLE ACTION SEQUENCE TIMING
-- ============================================================================
Config.BATTLE_SEQUENCES = {
    -- Display durations (how long to show each action)
    defense_result_duration = 0.8, -- Time to show defense result message ("BLOCKED!", etc)
    defense_effect_duration = 1.2, -- Time to show defense damage (parry counter, block damage, etc)
    player_attack_duration = 1.2,  -- Time to show player attack damage
    enemy_attack_duration = 1.2,   -- Time to show enemy attack damage

    -- Delays between actions (pauses between sequences)
    delay_after_defense_result = 0.5, -- Delay after showing defense message
    delay_after_defense_effect = 1.0, -- Delay after showing defense damage (before player attack)
    delay_after_player_attack = 1.0,  -- Delay after player attack (before enemy attack)
    delay_after_enemy_attack = 1.0,   -- Delay after enemy attack (before bar appears)

    -- Enemy death animation
    enemy_death_message_duration = 1.0, -- Time to show "ENEMY DEFEATED!" message
    enemy_death_fade_duration = 0.8,    -- Time for enemy to fade out
    delay_after_enemy_death = 0.5       -- Delay before transitioning to shop
}

-- ============================================================================
-- CARD COSTS (optional - can be added here if needed)
-- ============================================================================
-- Config.CARD_COSTS = {
--     level_1 = { common = 500, uncommon = 700, rare = 1000, legendary = 1500 },
--     level_2 = 5000,
--     level_3 = { common = 10000, uncommon = 15000, rare = 20000, legendary = 30000 }
-- }

return Config
