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
-- Real-time Attack Bar Configuration
Config.ATTACK_BAR = {
    -- Bar position and size (4px grid aligned)
    -- Position is relative to screen: 0.5 = center, positive offset moves right/down
    position = {
        x_center = 0.5,      -- Horizontal center position (0.5 = screen center)
        x_offset = 0,        -- Additional horizontal offset in pixels
        y_from_bottom = 140, -- Distance from bottom of screen in pixels (35 * 4)
        width = 260,         -- Bar width in pixels (65 * 4) - matches column_width
        height = 28          -- Bar height in pixels (7 * 4) - changed from 30
    },

    -- Bar movement (always oscillating)
    speed = 2.5, -- Base oscillation speed (default: 2.5)

    -- Speed variation (prevents muscle memory)
    -- Alternates between slow and fast ranges after each attack
    speed_variation = {
        slow_min = 0.8, -- Minimum speed multiplier for slow phase
        slow_max = 1.0, -- Maximum speed multiplier for slow phase
        fast_min = 1.0, -- Minimum speed multiplier for fast phase
        fast_max = 1.2  -- Maximum speed multiplier for fast phase
    },

    -- Attack zone sizes (as decimals, must sum to 1.0)
    -- Layout: Regular -> Heavy -> Regular -> Special -> Miss
    zones = {
        regular_start = 0.35, -- 35% - Safe start zone (1.0x damage)
        heavy = 0.35,         -- 25% - Heavy attack zone (1.5x damage)
        regular_middle = 0.1, -- 10% - Buffer between heavy and special (1.0x damage)
        special = 0.1,        -- 10% - Special attack zone (2.5x damage)
        miss = 0.2            -- 20% - Miss zone (no attack, wasted turn)
    },

    -- Zone labels (set to "" to hide a label)
    labels = {
        regular_start = "1x",
        heavy = "1.5x",
        regular_middle = "1x", -- Hidden - no label for middle regular zone
        special = "2x",
        miss = "0"
    },

    -- Damage multipliers for each attack type
    damage_multipliers = {
        regular = 1.0,
        heavy = 1.5,
        special = 2,
        miss = 0.0
    },

    -- Animation settings
    hop_duration = 0.3 -- How long the hop animation lasts when hitting a zone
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
-- BATTLE UI LAYOUT
-- ============================================================================
Config.BATTLE_UI = {
    -- 4px Grid System: All values are multiples of 4 for visual consistency

    -- UI Image Settings
    use_image = true, -- Use the gameui.png image for UI
    image_scale = 4,  -- Scale factor for the UI image (4x for pixel art)

    -- Central column (all elements centered in this width)
    column_width = 260, -- 65 * 4

    -- Spacing between elements
    spacing = {
        top_margin = 300,              -- 75 * 4 (not used with new layout)
        enemy_health_to_attack = 40,   -- 10 * 4
        attack_to_player_health = 12,  -- 3 * 4 (changed from 10)
        player_health_to_buttons = 12, -- 3 * 4 (changed from 10)
        buttons_to_equipment = 28      -- 7 * 4 (changed from 30)
    },

    -- UI Image Mapping (pixel coordinates in the original image, will be scaled)
    ui_map = {
        -- Attack bar (top colored bar)
        attack_bar = {
            x = 0,      -- Left edge
            y = 0,      -- Top edge
            width = 64, -- Full width of image
            height = 6  -- Height of the bar
        },

        -- Health bar (green bar) - ABOVE the circular buttons
        health_bar = {
            x = 0,
            y = 12, -- Immediately below attack bar
            width = 64,
            height = 8
        },

        -- Circular action buttons (coordinates are CENTER of circle)
        potion_button = {
            x = 18,     -- Left circle center x
            y = 41,     -- Circle center y (below health bar)
            radius = 15 -- Circle radius
        },

        weapon_button = {
            x = 54,     -- Right circle center x
            y = 41,     -- Circle center y (same as potion)
            radius = 15 -- Circle radius
        },

        -- Equipment slots (4 squares at bottom of UI image)
        equipment_slots = {
            x_start = 0,
            y = 62, -- Y position of the bottom row in the UI image
            slot_size = 10,
            spacing = 5,
            count = 5
        }
    },

    -- Action buttons (circular buttons for potion and weapon)
    action_buttons = {
        size = 80,     -- 20 * 4
        spacing = 20,  -- 5 * 4
        icon_size = 20 -- 10 * 4
    },

    -- Equipment slots at bottom
    equipment = {
        slot_size = 48,     -- 12 * 4 (changed from 50)
        spacing = 12,       -- 3 * 4 (changed from 10)
        bottom_margin = 20, -- 5 * 4
        visible_slots = 4   -- Number of slots to show (out of 5 total)
    },

    -- Health bars
    health_bars = {
        height = 24 -- 6 * 4
    }
}

-- ============================================================================
-- HEALTH POTION SETTINGS
-- ============================================================================
Config.HEALTH_POTION = {
    base_cooldown = 8.0,                -- Base cooldown in seconds
    cooldown_reduction_per_level = 1.0, -- Cooldown reduction per upgrade level
    heal_amount_base = 30,              -- Base heal amount
    heal_amount_per_level = 10,         -- Additional heal per level
    max_level = 5                       -- Maximum upgrade level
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
