# Style Configuration System

A centralized design system for Flipper that ensures consistent styling across the entire game.

## 📁 Files Created

1. **`style.lua`** - Main style configuration with all design tokens
2. **`STYLE_GUIDE.md`** - Comprehensive documentation and best practices
3. **`STYLE_EXAMPLE.lua`** - Practical code examples showing how to use the style system

## 🎨 What's Included

### Colors
- **16 DOS color palette** (maintained for compatibility)
- **Semantic colors** (PRIMARY, SUCCESS, DANGER, etc.)
- **UI-specific colors** (BACKGROUND, SURFACE, BORDER, etc.)
- **Battle colors** (HEALTH, STAMINA, SOULS, damage colors)
- **Helper functions** (lighten, darken, mix colors, add alpha)

### Typography
- **4 font sizes** (SMALL, MEDIUM, XLARGE, TITLE)
- **Centralized font loading** from config
- **Simplified hierarchy** for consistent text scaling

### Spacing
- **Base unit system** (5px base, all spacing is multiples)
- **8 predefined sizes** (XXS to XXXL)
- **Semantic spacing** (padding, margin, gap presets)
- **Helper function** for custom multiples

### Borders
- **Width presets** (THIN, MEDIUM, THICK)
- **Radius options** (for rounded corners)

### Components
- **Card/Box dimensions** (shop items, equipment cards)
- **Button sizes** (small, medium, large with padding)
- **Bars** (health, stamina dimensions)
- **Meters** (defense bar, power meter)
- **Modals** (dialog dimensions)

### Layout
- **Screen padding** (safe areas)
- **Section spacing** (between major sections)
- **Header/Footer heights**
- **Content width presets**

### Other
- **Opacity presets** (transparent to opaque, UI states)
- **Animation durations** (fast, normal, slow)
- **Z-index layers** (for rendering order)

## 🚀 Quick Start

### Using in Your Code

```lua
local Style = require("style")

-- Colors
love.graphics.setColor(Style.Colors.PRIMARY)

-- Spacing
local padding = Style.Spacing.MD  -- 20px

-- Components
local cardWidth = Style.Components.Card.SHOP_ITEM_WIDTH
```

### Backward Compatibility

The existing `DOS` and `Fonts` globals still work:

```lua
-- Old way (still works)
love.graphics.setColor(DOS.BRIGHT_GREEN)
love.graphics.setFont(Fonts.large)

-- New way (recommended)
love.graphics.setColor(Style.Colors.BRIGHT_GREEN)
love.graphics.setFont(Fonts.large)  -- Loaded from Style.Typography.Sizes
```

## 📚 Documentation

- **Full Guide**: See `STYLE_GUIDE.md` for complete documentation
- **Examples**: See `STYLE_EXAMPLE.lua` for practical code examples
- **Configuration**: Edit `style.lua` to customize the design system

## ✨ Benefits

1. **Consistency** - All styling in one place
2. **Easy Updates** - Change `style.lua` to update the entire game
3. **Better Code** - Semantic naming (SUCCESS vs hardcoded green)
4. **Maintainability** - No more magic numbers scattered everywhere
5. **Scalability** - Easy to add new design tokens
6. **Documentation** - Self-documenting code with semantic names

## 🎯 Next Steps

1. **Review** `STYLE_GUIDE.md` for full documentation
2. **Check** `STYLE_EXAMPLE.lua` for code examples
3. **Customize** `style.lua` to match your preferred aesthetic
4. **Migrate** existing code gradually (old code still works!)
5. **Enjoy** consistent, maintainable styling!

## 🔧 Customization

To change the overall look and feel:

1. Open `style.lua`
2. Modify values in any section
3. All code using style constants will automatically update

**Examples:**
- Change `Style.Spacing.BASE` from 5 to 8 to scale all spacing
- Modify `Style.Colors.PRIMARY` to change the main accent color
- Update `Style.Typography.Sizes` to adjust all font sizes
- Edit `Style.Components` values to resize UI elements

## 📝 Migration Guide

**Before:**
```lua
love.graphics.setColor(0.333, 1, 0.333)
local width = 140  -- Magic number
local padding = 20  -- Magic number
```

**After:**
```lua
love.graphics.setColor(Style.Colors.SUCCESS)
local width = Style.Components.Card.SHOP_ITEM_WIDTH
local padding = Style.Spacing.MD
```

---

**Pro Tip:** Start using the style system in new code, and gradually migrate existing code as you touch it. The old `DOS` and `Fonts` globals still work, so there's no rush to migrate everything at once!

