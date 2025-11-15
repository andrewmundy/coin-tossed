-- ============================================================================
-- FLIPPER - STYLE CONFIGURATION
-- Design system for consistent fonts, colors, spacing, and visual elements
-- ============================================================================

local Style = {}

-- ============================================================================
-- COLORS
-- ============================================================================

-- DOS Color Palette (16 colors)
Style.Colors = {
    -- Base Colors
    BLACK = { 0, 0, 0 },
    BLUE = { 0, 0, 0.667 },
    GREEN = { 0, 0.667, 0 },
    CYAN = { 0, 0.667, 0.667 },
    RED = { 0.667, 0, 0 },
    MAGENTA = { 0.667, 0, 0.667 },
    BROWN = { 0.667, 0.333, 0 },
    LIGHT_GRAY = { 0.667, 0.667, 0.667 },
    DARK_GRAY = { 0.333, 0.333, 0.333 },
    
    -- Bright Colors
    BRIGHT_BLUE = { 0.333, 0.333, 1 },
    BRIGHT_GREEN = { 0.333, 1, 0.333 },
    BRIGHT_CYAN = { 0.333, 1, 1 },
    BRIGHT_RED = { 1, 0.333, 0.333 },
    BRIGHT_MAGENTA = { 1, 0.333, 1 },
    YELLOW = { 1, 1, 0.333 },
    WHITE = { 1, 1, 1 },
    
    -- Semantic Colors (for specific uses)
    PRIMARY = { 1, 1, 0.333 },      -- Yellow (main accent)
    SECONDARY = { 0.333, 1, 1 },    -- Bright Cyan
    SUCCESS = { 0.333, 1, 0.333 },  -- Bright Green
    DANGER = { 1, 0.333, 0.333 },   -- Bright Red
    WARNING = { 1, 1, 0.333 },      -- Yellow
    INFO = { 0.333, 0.333, 1 },     -- Bright Blue
    
    -- UI Colors
    BACKGROUND = { 0, 0, 0 },
    SURFACE = { 0.1, 0.1, 0.1 },
    BORDER = { 0.667, 0.667, 0.667 },
    TEXT_PRIMARY = { 1, 1, 1 },
    TEXT_SECONDARY = { 0.667, 0.667, 0.667 },
    TEXT_DISABLED = { 0.333, 0.333, 0.333 },
    
    -- Battle-specific colors
    HEALTH = { 0.333, 1, 0.333 },   -- Bright Green
    STAMINA = { 0.333, 1, 1 },      -- Bright Cyan
    SOULS = { 1, 1, 0.333 },        -- Yellow
    DAMAGE_PLAYER = { 0.333, 1, 0.333 }, -- Green (player damage)
    DAMAGE_ENEMY = { 1, 0.333, 0.333 },  -- Red (enemy damage)
}

-- ============================================================================
-- TYPOGRAPHY
-- ============================================================================

Style.Typography = {
    -- Font family path
    FONT_PATH = "assets/fonts/MorePerfectDOSVGA.ttf",
    
    -- Font sizes
    Sizes = {
        SMALL = 10,
        MEDIUM = 14,
        XLARGE = 20,
        TITLE = 40
    },
    
    -- Font weights (not used in DOS VGA font, but kept for consistency)
    Weights = {
        NORMAL = "normal",
        BOLD = "bold"
    }
}

-- ============================================================================
-- SPACING
-- ============================================================================

Style.Spacing = {
    -- Base spacing unit (all spacing should be multiples of this)
    BASE = 5,
    
    -- Spacing scale (multiples of BASE)
    XXS = 5,    -- 1x base
    XS = 10,    -- 2x base
    SM = 15,    -- 3x base
    MD = 20,    -- 4x base
    LG = 25,    -- 5x base
    XL = 30,    -- 6x base
    XXL = 40,   -- 8x base
    XXXL = 50,  -- 10x base
    
    -- Semantic spacing (for specific uses)
    PADDING_SMALL = 5,
    PADDING_MEDIUM = 10,
    PADDING_LARGE = 20,
    
    MARGIN_SMALL = 10,
    MARGIN_MEDIUM = 20,
    MARGIN_LARGE = 30,
    
    GAP_SMALL = 10,
    GAP_MEDIUM = 15,
    GAP_LARGE = 20,
}

-- ============================================================================
-- BORDERS
-- ============================================================================

Style.Borders = {
    -- Border widths
    Width = {
        THIN = 1,
        MEDIUM = 2,
        THICK = 3,
    },
    
    -- Border radius (for rounded corners, if used)
    Radius = {
        NONE = 0,
        SMALL = 2,
        MEDIUM = 4,
        LARGE = 8,
    },
}

-- ============================================================================
-- UI COMPONENTS
-- ============================================================================

Style.Components = {
    -- Card/Box dimensions
    Card = {
        -- Shop item cards
        SHOP_ITEM_WIDTH = 140,
        SHOP_ITEM_HEIGHT = 200,
        SHOP_ITEM_SPACING = 15,
        
        -- Equipment cards (smaller)
        EQUIPMENT_WIDTH = 150,
        EQUIPMENT_HEIGHT = 45,
        EQUIPMENT_SPACING = 10,
        
        -- Padding inside cards
        PADDING = 10,
    },
    
    -- Buttons
    Button = {
        HEIGHT_SMALL = 30,
        HEIGHT_MEDIUM = 40,
        HEIGHT_LARGE = 50,
        
        PADDING_X = 20,
        PADDING_Y = 10,
        
        BORDER_WIDTH = 2,
    },
    
    -- Bars (health, stamina, etc.)
    Bar = {
        HEIGHT = 20,
        WIDTH_SMALL = 200,
        WIDTH_MEDIUM = 300,
        WIDTH_LARGE = 400,
        
        BORDER_WIDTH = 2,
        PADDING = 2,
    },
    
    -- Power Meter / Defense Meter
    Meter = {
        WIDTH = 400,
        HEIGHT = 40,
        BORDER_WIDTH = 2,
    },
    
    -- Modal/Dialog
    Modal = {
        MIN_WIDTH = 400,
        MIN_HEIGHT = 300,
        PADDING = 30,
        BORDER_WIDTH = 3,
    },
}

-- ============================================================================
-- LAYOUT
-- ============================================================================

Style.Layout = {
    -- Screen padding (safe area around edges)
    SCREEN_PADDING = 20,
    
    -- Section spacing
    SECTION_SPACING = 40,
    
    -- Header heights
    HEADER_HEIGHT = 60,
    FOOTER_HEIGHT = 80,
    
    -- Content widths
    CONTENT_WIDTH_NARROW = 600,
    CONTENT_WIDTH_MEDIUM = 800,
    CONTENT_WIDTH_WIDE = 1000,
}

-- ============================================================================
-- ANIMATIONS
-- ============================================================================

Style.Animations = {
    -- Duration presets (in seconds)
    INSTANT = 0.0,
    FAST = 0.2,
    NORMAL = 0.3,
    SLOW = 0.5,
    VERY_SLOW = 1.0,
    
    -- Easing functions (can be used with tweening libraries)
    EASE_IN = "in",
    EASE_OUT = "out",
    EASE_IN_OUT = "in-out",
    LINEAR = "linear",
}

-- ============================================================================
-- OPACITY / ALPHA
-- ============================================================================

Style.Opacity = {
    TRANSPARENT = 0.0,
    SUBTLE = 0.2,
    LIGHT = 0.4,
    MEDIUM = 0.6,
    HEAVY = 0.8,
    OPAQUE = 1.0,
    
    -- UI-specific opacity
    DISABLED = 0.5,
    HOVER = 0.8,
    ACTIVE = 1.0,
    
    -- Background overlays
    OVERLAY_LIGHT = 0.3,
    OVERLAY_MEDIUM = 0.5,
    OVERLAY_HEAVY = 0.7,
}

-- ============================================================================
-- Z-INDEX / LAYERS
-- ============================================================================

Style.ZIndex = {
    BACKGROUND = 0,
    CONTENT = 10,
    UI = 20,
    OVERLAY = 30,
    MODAL = 40,
    TOOLTIP = 50,
    DEBUG = 100,
}

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Get color with alpha
function Style.colorWithAlpha(color, alpha)
    return {color[1], color[2], color[3], alpha}
end

-- Get spacing by multiplier
function Style.spacing(multiplier)
    return Style.Spacing.BASE * multiplier
end

-- Mix two colors
function Style.mixColors(color1, color2, ratio)
    ratio = ratio or 0.5
    return {
        color1[1] * (1 - ratio) + color2[1] * ratio,
        color1[2] * (1 - ratio) + color2[2] * ratio,
        color1[3] * (1 - ratio) + color2[3] * ratio
    }
end

-- Lighten color
function Style.lightenColor(color, amount)
    amount = amount or 0.2
    return Style.mixColors(color, Style.Colors.WHITE, amount)
end

-- Darken color
function Style.darkenColor(color, amount)
    amount = amount or 0.2
    return Style.mixColors(color, Style.Colors.BLACK, amount)
end

return Style

