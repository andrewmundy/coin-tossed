# Flipper - Style Guide

This document explains how to use the centralized style configuration system for consistent design throughout the game.

## Overview

The `style.lua` file contains all design tokens (colors, fonts, spacing, etc.) in one centralized location. This ensures consistency and makes global style changes easy.

## Quick Start

### Importing Style

```lua
local Style = require("style")
```

Or use the global `Style` variable (automatically loaded in `main.lua`):

```lua
-- Available globally
Style.Colors.PRIMARY
Style.Typography.Sizes.LARGE
Style.Spacing.MD
```

## Colors

### Using Colors

```lua
-- Old way (still works for backward compatibility)
love.graphics.setColor(DOS.BRIGHT_GREEN)

-- New way (recommended)
love.graphics.setColor(Style.Colors.BRIGHT_GREEN)

-- Semantic colors (best practice)
love.graphics.setColor(Style.Colors.SUCCESS)    -- For success states
love.graphics.setColor(Style.Colors.DANGER)     -- For errors/damage
love.graphics.setColor(Style.Colors.PRIMARY)    -- For main accent color
```

### Color Palette

**Base Colors:**
- `BLACK`, `BLUE`, `GREEN`, `CYAN`, `RED`, `MAGENTA`, `BROWN`
- `LIGHT_GRAY`, `DARK_GRAY`

**Bright Colors:**
- `BRIGHT_BLUE`, `BRIGHT_GREEN`, `BRIGHT_CYAN`, `BRIGHT_RED`
- `BRIGHT_MAGENTA`, `YELLOW`, `WHITE`

**Semantic Colors:**
- `PRIMARY` - Yellow (main accent)
- `SUCCESS` - Bright Green (health, success states)
- `DANGER` - Bright Red (damage, errors)
- `WARNING` - Yellow (warnings)
- `INFO` - Bright Blue (informational)

**UI Colors:**
- `BACKGROUND`, `SURFACE`, `BORDER`
- `TEXT_PRIMARY`, `TEXT_SECONDARY`, `TEXT_DISABLED`

**Battle-Specific:**
- `HEALTH`, `STAMINA`, `SOULS`
- `DAMAGE_PLAYER`, `DAMAGE_ENEMY`

### Color Helpers

```lua
-- Add transparency to a color
local transparentRed = Style.colorWithAlpha(Style.Colors.RED, 0.5)

-- Lighten a color
local lightGreen = Style.lightenColor(Style.Colors.GREEN, 0.3)

-- Darken a color
local darkBlue = Style.darkenColor(Style.Colors.BLUE, 0.2)

-- Mix two colors
local mixed = Style.mixColors(Style.Colors.RED, Style.Colors.BLUE, 0.5)
```

## Typography

### Font Sizes

```lua
-- Access font size constants
local titleSize = Style.Typography.Sizes.TITLE    -- 40
local xlargeSize = Style.Typography.Sizes.XLARGE  -- 20
local mediumSize = Style.Typography.Sizes.MEDIUM  -- 14
local smallSize = Style.Typography.Sizes.SMALL    -- 10

-- Use pre-loaded fonts (via global Fonts table)
love.graphics.setFont(Fonts.title)    -- 40px
love.graphics.setFont(Fonts.xlarge)   -- 20px
love.graphics.setFont(Fonts.medium)   -- 14px
love.graphics.setFont(Fonts.small)    -- 10px
```

### Font Hierarchy

- **TITLE** (40px) - Main title screens, large headings
- **XLARGE** (20px) - Combat messages, damage numbers, section headers
- **MEDIUM** (14px) - Body text, descriptions, most UI text
- **SMALL** (10px) - Small labels, supporting text, metadata

## Spacing

### Using Spacing

```lua
-- Use predefined spacing values
local padding = Style.Spacing.MD        -- 20
local margin = Style.Spacing.LG         -- 25
local gap = Style.Spacing.SM            -- 15

-- Or use the spacing helper for custom multiples
local customSpacing = Style.spacing(3)  -- 15 (3 * base unit of 5)
```

### Spacing Scale

- `XXS` = 5px (1x base)
- `XS` = 10px (2x base)
- `SM` = 15px (3x base)
- `MD` = 20px (4x base)
- `LG` = 25px (5x base)
- `XL` = 30px (6x base)
- `XXL` = 40px (8x base)
- `XXXL` = 50px (10x base)

### Semantic Spacing

```lua
-- Padding inside components
Style.Spacing.PADDING_SMALL    -- 5px
Style.Spacing.PADDING_MEDIUM   -- 10px
Style.Spacing.PADDING_LARGE    -- 20px

-- Margins between components
Style.Spacing.MARGIN_SMALL     -- 10px
Style.Spacing.MARGIN_MEDIUM    -- 20px
Style.Spacing.MARGIN_LARGE     -- 30px

-- Gaps between items
Style.Spacing.GAP_SMALL        -- 10px
Style.Spacing.GAP_MEDIUM       -- 15px
Style.Spacing.GAP_LARGE        -- 20px
```

## Borders

```lua
-- Border widths
love.graphics.setLineWidth(Style.Borders.Width.THIN)    -- 1
love.graphics.setLineWidth(Style.Borders.Width.MEDIUM)  -- 2
love.graphics.setLineWidth(Style.Borders.Width.THICK)   -- 3

-- Border radius (for rounded corners)
local radius = Style.Borders.Radius.MEDIUM  -- 4
```

## Components

### Cards & Boxes

```lua
-- Shop item cards
local itemWidth = Style.Components.Card.SHOP_ITEM_WIDTH    -- 140
local itemHeight = Style.Components.Card.SHOP_ITEM_HEIGHT  -- 200
local itemSpacing = Style.Components.Card.SHOP_ITEM_SPACING -- 15

-- Equipment cards
local equipWidth = Style.Components.Card.EQUIPMENT_WIDTH   -- 150
local equipHeight = Style.Components.Card.EQUIPMENT_HEIGHT -- 45

-- Card padding
local cardPadding = Style.Components.Card.PADDING  -- 10
```

### Buttons

```lua
local buttonHeight = Style.Components.Button.HEIGHT_MEDIUM  -- 40
local buttonPaddingX = Style.Components.Button.PADDING_X    -- 20
local buttonPaddingY = Style.Components.Button.PADDING_Y    -- 10
```

### Bars (Health, Stamina, etc.)

```lua
local barHeight = Style.Components.Bar.HEIGHT           -- 20
local barWidth = Style.Components.Bar.WIDTH_MEDIUM      -- 300
local barBorder = Style.Components.Bar.BORDER_WIDTH     -- 2
```

### Meters (Defense Bar, Power Meter)

```lua
local meterWidth = Style.Components.Meter.WIDTH         -- 400
local meterHeight = Style.Components.Meter.HEIGHT       -- 40
```

## Opacity

```lua
-- Preset opacity values
love.graphics.setColor(1, 1, 1, Style.Opacity.SUBTLE)   -- 0.2
love.graphics.setColor(1, 1, 1, Style.Opacity.MEDIUM)   -- 0.6
love.graphics.setColor(1, 1, 1, Style.Opacity.OPAQUE)   -- 1.0

-- UI-specific
local disabledAlpha = Style.Opacity.DISABLED  -- 0.5
local hoverAlpha = Style.Opacity.HOVER        -- 0.8
```

## Layout

```lua
-- Screen padding (safe area)
local screenPadding = Style.Layout.SCREEN_PADDING  -- 20

-- Section spacing
local sectionGap = Style.Layout.SECTION_SPACING    -- 40

-- Header/Footer heights
local headerHeight = Style.Layout.HEADER_HEIGHT    -- 60
local footerHeight = Style.Layout.FOOTER_HEIGHT    -- 80
```

## Animations

```lua
-- Animation durations
local fastDuration = Style.Animations.FAST         -- 0.2s
local normalDuration = Style.Animations.NORMAL     -- 0.3s
local slowDuration = Style.Animations.SLOW         -- 0.5s
```

## Best Practices

### 1. Always Use Style Constants

❌ **Don't:**
```lua
love.graphics.setColor(0.333, 1, 0.333)
local padding = 20
love.graphics.setFont(Fonts.medium)  -- OK but not semantic
```

✅ **Do:**
```lua
love.graphics.setColor(Style.Colors.SUCCESS)
local padding = Style.Spacing.MD
love.graphics.setFont(Fonts.medium)  -- OK
```

### 2. Use Semantic Names

❌ **Don't:**
```lua
love.graphics.setColor(Style.Colors.BRIGHT_GREEN)  -- OK but not semantic
```

✅ **Do:**
```lua
love.graphics.setColor(Style.Colors.HEALTH)  -- More meaningful
```

### 3. Use Spacing Consistently

❌ **Don't:**
```lua
local x = 15  -- Magic number
local y = 23  -- Magic number
```

✅ **Do:**
```lua
local x = Style.Spacing.SM  -- 15
local y = Style.Spacing.LG  -- 25 (or closest standard value)
```

### 4. Component-Specific Sizes

❌ **Don't:**
```lua
local cardWidth = 140   -- Hardcoded
local cardHeight = 200  -- Hardcoded
```

✅ **Do:**
```lua
local cardWidth = Style.Components.Card.SHOP_ITEM_WIDTH
local cardHeight = Style.Components.Card.SHOP_ITEM_HEIGHT
```

## Migrating Existing Code

To migrate existing code to use the style system:

1. Replace hardcoded colors with `Style.Colors.*`
2. Replace hardcoded sizes with `Style.Spacing.*`
3. Replace magic numbers with component-specific values from `Style.Components.*`
4. Use semantic color names when possible

### Example Migration

**Before:**
```lua
local function drawCard(x, y)
    love.graphics.setColor(0.1, 0.1, 0.1)
    love.graphics.rectangle("fill", x, y, 140, 200)
    love.graphics.setColor(0.667, 0.667, 0.667)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, 140, 200)
end
```

**After:**
```lua
local function drawCard(x, y)
    love.graphics.setColor(Style.Colors.SURFACE)
    local w = Style.Components.Card.SHOP_ITEM_WIDTH
    local h = Style.Components.Card.SHOP_ITEM_HEIGHT
    love.graphics.rectangle("fill", x, y, w, h)
    
    love.graphics.setColor(Style.Colors.BORDER)
    love.graphics.setLineWidth(Style.Borders.Width.MEDIUM)
    love.graphics.rectangle("line", x, y, w, h)
end
```

## Customizing the Style

To change the look and feel of the entire game, edit `style.lua`:

- **Adjust spacing scale**: Change `Style.Spacing.BASE` to scale all spacing
- **Modify colors**: Edit values in `Style.Colors`
- **Adjust font sizes**: Modify `Style.Typography.Sizes`
- **Update component sizes**: Edit values in `Style.Components`

All changes will automatically apply throughout the game wherever style constants are used.

