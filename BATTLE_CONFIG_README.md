# Battle Mode Configuration Guide

## Defense Meter Configuration (`config.lua`)

You can now easily configure the defense meter sections in `config.lua`:

```lua
Config.DEFENSE_METER = {
    zones = {
        {
            type = "dodge",       -- Defense type: dodge, block, parry, fail
            position = 0.0,       -- Start position (0-1), nil = auto-calculated
            size = 8,             -- Size in percentage points (0-100)
            color = "heads",      -- Color type: "heads" (yellow), "edge" (yellow), "tails" (red), "custom"
            custom_color = nil,   -- Optional: {R, G, B} for custom colors
            glow = true,          -- Enable/disable glow effect
            label = "DODGE"       -- Label text, nil = no label
        },
        -- Add more zones...
    },
    
    -- Passive bonuses affect zone sizes
    bonus_scaling = {
        parry = 100,   -- parry_bonus * 100 added to parry size
        block = 50,    -- block_bonus * 50 added to block size
        dodge = 50     -- dodge_bonus * 50 added to dodge size
    },
    
    -- Size limits (min, max percentages)
    size_limits = {
        parry = {min = 3, max = 15},
        block = {min = 10, max = 30},
        dodge = {min = 5, max = 15},
        fail = {min = 2, max = 6}
    }
}
```

###Colors Available:
- `"heads"` - Yellow (bright blue for level 2+)
- `"edge"` - Yellow (golden glow)
- `"tails"` - Red
- `"custom"` - Use `custom_color` field with {R, G, B} values (0-1)

### Example: Adding a Custom Blue Block Zone

```lua
{
    type = "block",
    position = nil,      -- Auto-calculated after previous zone
    size = 15,           -- 15% of the bar
    color = "custom",    -- Use custom color
    custom_color = {0.3, 0.7, 1.0},  -- Bright blue (RGB)
    glow = true,
    label = "BLOCK"
}
```

## Action Sequence Timing (`config.lua`)

Control the timing of battle actions:

```lua
Config.BATTLE_SEQUENCES = {
    defense_result_duration = 0.8,    -- Time to show "PARRY SUCCESS!" etc
    defense_effect_duration = 1.2,    -- Time to show damage from defense
    player_attack_duration = 1.2,     -- Time to show player attack damage
    enemy_attack_duration = 1.2,      -- Time to show enemy attack damage
    sequence_delay = 0.3              -- Delay between each action
}
```

### Action Sequence Flow

1. **Defense Result** (`defense_result_duration`)
   - Show message: "PARRY SUCCESS!", "BLOCKED!", "DODGED!", or "FAILED DEFENSE!"

2. **Defense Effect** (`defense_effect_duration`)
   - Parry: Show counter-attack damage over enemy ("-10hp Parried with Sword")
   - Block: Show small damage over player ("-5hp Blocked")
   - Dodge: No damage (just delay)
   - Fail: Show full damage over player ("-15hp Failed Defense")

3. **Delay** (`sequence_delay`)
   - Brief pause before player attack

4. **Player Attack** (`player_attack_duration`)
   - Show player attack damage over enemy ("-30hp Sword Attack")

5. **Delay** (`sequence_delay`)
   - Brief pause before enemy attack

6. **Enemy Attack** (`enemy_attack_duration`)
   - Show enemy attack damage over player ("-10hp Skeleton Attack")

7. **Reset**
   - Clear displays and prepare for next round

### Adjusting Speed

- **Faster combat**: Reduce all durations (e.g., 0.4s, 0.8s, 0.8s, 0.8s, 0.1s)
- **Slower, tactical**: Increase durations (e.g., 1.5s, 2.0s, 2.0s, 2.0s, 0.5s)
- **Rapid fire**: Set all to minimum (e.g., 0.3s, 0.5s, 0.5s, 0.5s, 0.1s)

### Example Configurations

#### Fast-Paced Action
```lua
Config.BATTLE_SEQUENCES = {
    defense_result_duration = 0.5,
    defense_effect_duration = 0.8,
    player_attack_duration = 0.8,
    enemy_attack_duration = 0.8,
    sequence_delay = 0.2
}
```

#### Slow & Tactical
```lua
Config.BATTLE_SEQUENCES = {
    defense_result_duration = 1.5,
    defense_effect_duration = 2.0,
    player_attack_duration = 2.0,
    enemy_attack_duration = 2.0,
    sequence_delay = 0.5
}
```

## Implementation Notes

- Action sequences are managed by `ActionSequence` class
- Sequences automatically cancel if player/enemy dies
- Damage display automatically positions based on `target_is_enemy` flag
- All timing is configurable without code changes
- Defense meter zones rebuild when stats change (passives, consumables)



