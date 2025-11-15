-- ============================================================================
-- STYLE SYSTEM - PRACTICAL EXAMPLES
-- This file demonstrates how to use the style configuration system
-- ============================================================================

local Style = require("style")

-- ============================================================================
-- EXAMPLE 1: Drawing a Styled Card
-- ============================================================================

local function drawStyledCard(x, y, title, content, status)
    -- Get component dimensions from style
    local width = Style.Components.Card.SHOP_ITEM_WIDTH
    local height = Style.Components.Card.SHOP_ITEM_HEIGHT
    local padding = Style.Components.Card.PADDING
    
    -- Draw card background
    love.graphics.setColor(Style.Colors.SURFACE)
    love.graphics.rectangle("fill", x, y, width, height)
    
    -- Draw border based on status
    local borderColor = Style.Colors.BORDER
    if status == "success" then
        borderColor = Style.Colors.SUCCESS
    elseif status == "danger" then
        borderColor = Style.Colors.DANGER
    end
    
    love.graphics.setColor(borderColor)
    love.graphics.setLineWidth(Style.Borders.Width.MEDIUM)
    love.graphics.rectangle("line", x, y, width, height)
    
    -- Draw title
    love.graphics.setColor(Style.Colors.PRIMARY)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf(title, x + padding, y + padding, width - padding * 2, "center")
    
    -- Draw content
    love.graphics.setColor(Style.Colors.TEXT_PRIMARY)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf(content, x + padding, y + padding + 30, width - padding * 2, "left")
end

-- ============================================================================
-- EXAMPLE 2: Creating a Button with Hover State
-- ============================================================================

local function drawStyledButton(x, y, text, isHovered, isDisabled)
    local width = 200
    local height = Style.Components.Button.HEIGHT_MEDIUM
    local paddingX = Style.Components.Button.PADDING_X
    local paddingY = Style.Components.Button.PADDING_Y
    
    -- Determine button color based on state
    local bgColor = Style.Colors.PRIMARY
    local textColor = Style.Colors.BLACK
    local alpha = Style.Opacity.OPAQUE
    
    if isDisabled then
        bgColor = Style.Colors.DARK_GRAY
        textColor = Style.Colors.TEXT_DISABLED
        alpha = Style.Opacity.DISABLED
    elseif isHovered then
        bgColor = Style.lightenColor(Style.Colors.PRIMARY, 0.2)
        alpha = Style.Opacity.HOVER
    end
    
    -- Draw button background
    love.graphics.setColor(Style.colorWithAlpha(bgColor, alpha))
    love.graphics.rectangle("fill", x, y, width, height)
    
    -- Draw button border
    love.graphics.setColor(Style.colorWithAlpha(textColor, alpha))
    love.graphics.setLineWidth(Style.Borders.Width.MEDIUM)
    love.graphics.rectangle("line", x, y, width, height)
    
    -- Draw button text (centered)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf(text, x, y + height / 2 - 7, width, "center")
end

-- ============================================================================
-- EXAMPLE 3: Creating a Health Bar
-- ============================================================================

local function drawStyledHealthBar(x, y, current, maximum)
    local width = Style.Components.Bar.WIDTH_MEDIUM
    local height = Style.Components.Bar.HEIGHT
    local borderWidth = Style.Components.Bar.BORDER_WIDTH
    local padding = Style.Components.Bar.PADDING
    
    -- Calculate fill percentage
    local fillPercent = current / maximum
    local fillWidth = (width - padding * 2) * fillPercent
    
    -- Draw background
    love.graphics.setColor(Style.Colors.DARK_GRAY)
    love.graphics.rectangle("fill", x, y, width, height)
    
    -- Draw health fill
    love.graphics.setColor(Style.Colors.HEALTH)
    love.graphics.rectangle("fill", x + padding, y + padding, fillWidth, height - padding * 2)
    
    -- Draw border
    love.graphics.setColor(Style.Colors.BORDER)
    love.graphics.setLineWidth(borderWidth)
    love.graphics.rectangle("line", x, y, width, height)
    
    -- Draw text
    love.graphics.setColor(Style.Colors.TEXT_PRIMARY)
    love.graphics.setFont(Fonts.medium)
    local text = string.format("%d/%d", current, maximum)
    love.graphics.printf(text, x, y + height / 2 - 7, width, "center")
end

-- ============================================================================
-- EXAMPLE 4: Creating a Modal Dialog
-- ============================================================================

local function drawStyledModal(title, message, buttons)
    local w, h = love.graphics.getDimensions()
    
    -- Modal dimensions
    local modalWidth = Style.Components.Modal.MIN_WIDTH
    local modalHeight = Style.Components.Modal.MIN_HEIGHT
    local modalPadding = Style.Components.Modal.PADDING
    local modalX = (w - modalWidth) / 2
    local modalY = (h - modalHeight) / 2
    
    -- Draw overlay (semi-transparent background)
    love.graphics.setColor(Style.colorWithAlpha(Style.Colors.BLACK, Style.Opacity.OVERLAY_HEAVY))
    love.graphics.rectangle("fill", 0, 0, w, h)
    
    -- Draw modal background
    love.graphics.setColor(Style.Colors.SURFACE)
    love.graphics.rectangle("fill", modalX, modalY, modalWidth, modalHeight)
    
    -- Draw modal border
    love.graphics.setColor(Style.Colors.BORDER)
    love.graphics.setLineWidth(Style.Components.Modal.BORDER_WIDTH)
    love.graphics.rectangle("line", modalX, modalY, modalWidth, modalHeight)
    
    -- Draw title
    love.graphics.setColor(Style.Colors.PRIMARY)
    love.graphics.setFont(Fonts.xlarge)
    love.graphics.printf(title, modalX + modalPadding, modalY + modalPadding, 
                        modalWidth - modalPadding * 2, "center")
    
    -- Draw message
    love.graphics.setColor(Style.Colors.TEXT_PRIMARY)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf(message, modalX + modalPadding, modalY + modalPadding + 50, 
                        modalWidth - modalPadding * 2, "center")
    
    -- Draw buttons (simplified)
    local buttonY = modalY + modalHeight - modalPadding - Style.Components.Button.HEIGHT_MEDIUM
    local buttonSpacing = Style.Spacing.MD
    local totalButtonWidth = #buttons * 150 + (#buttons - 1) * buttonSpacing
    local startX = modalX + (modalWidth - totalButtonWidth) / 2
    
    for i, button in ipairs(buttons) do
        local buttonX = startX + (i - 1) * (150 + buttonSpacing)
        drawStyledButton(buttonX, buttonY, button.text, false, false)
    end
end

-- ============================================================================
-- EXAMPLE 5: Creating a Damage Popup
-- ============================================================================

local function drawStyledDamagePopup(x, y, damage, isPlayerDamage, alpha)
    alpha = alpha or 1.0
    
    -- Choose color based on who dealt the damage
    local color = isPlayerDamage and Style.Colors.DAMAGE_PLAYER or Style.Colors.DAMAGE_ENEMY
    
    -- Background box for readability
    local text = "-" .. damage
    love.graphics.setFont(Fonts.xlarge)
    local textWidth = Fonts.xlarge:getWidth(text)
    local textHeight = Fonts.xlarge:getHeight()
    local padding = Style.Spacing.SM
    
    -- Draw background
    love.graphics.setColor(Style.colorWithAlpha(Style.Colors.BLACK, alpha * 0.8))
    love.graphics.rectangle("fill", x - textWidth / 2 - padding, y - padding, 
                           textWidth + padding * 2, textHeight + padding * 2)
    
    -- Draw border
    love.graphics.setColor(Style.colorWithAlpha(color, alpha * 0.6))
    love.graphics.setLineWidth(Style.Borders.Width.MEDIUM)
    love.graphics.rectangle("line", x - textWidth / 2 - padding, y - padding, 
                           textWidth + padding * 2, textHeight + padding * 2)
    
    -- Draw damage number
    love.graphics.setColor(Style.colorWithAlpha(color, alpha))
    love.graphics.printf(text, x - textWidth / 2, y, textWidth, "center")
end

-- ============================================================================
-- EXAMPLE 6: Creating a Consistent Layout
-- ============================================================================

local function drawStyledLayout()
    local w, h = love.graphics.getDimensions()
    local padding = Style.Layout.SCREEN_PADDING
    local sectionSpacing = Style.Layout.SECTION_SPACING
    
    -- Background
    love.graphics.setColor(Style.Colors.BACKGROUND)
    love.graphics.rectangle("fill", 0, 0, w, h)
    
    -- Header
    love.graphics.setColor(Style.Colors.SURFACE)
    love.graphics.rectangle("fill", padding, padding, 
                           w - padding * 2, Style.Layout.HEADER_HEIGHT)
    
    love.graphics.setColor(Style.Colors.PRIMARY)
    love.graphics.setFont(Fonts.title)
    love.graphics.printf("GAME TITLE", padding, padding + 10, w - padding * 2, "center")
    
    -- Content area
    local contentY = padding + Style.Layout.HEADER_HEIGHT + sectionSpacing
    local contentHeight = h - contentY - padding - Style.Layout.FOOTER_HEIGHT - sectionSpacing
    
    love.graphics.setColor(Style.Colors.TEXT_PRIMARY)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf("Content goes here...", padding, contentY, w - padding * 2, "left")
    
    -- Footer
    local footerY = h - padding - Style.Layout.FOOTER_HEIGHT
    love.graphics.setColor(Style.Colors.SURFACE)
    love.graphics.rectangle("fill", padding, footerY, 
                           w - padding * 2, Style.Layout.FOOTER_HEIGHT)
end

-- ============================================================================
-- EXAMPLE 7: Using Spacing Consistently
-- ============================================================================

local function drawStyledGrid()
    local w, h = love.graphics.getDimensions()
    local padding = Style.Layout.SCREEN_PADDING
    local gap = Style.Spacing.GAP_LARGE  -- Consistent gap between items
    
    -- Draw a grid of items with consistent spacing
    local itemSize = 100
    local cols = 5
    local rows = 3
    
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            local x = padding + col * (itemSize + gap)
            local y = padding + row * (itemSize + gap)
            
            -- Draw grid item
            love.graphics.setColor(Style.Colors.SURFACE)
            love.graphics.rectangle("fill", x, y, itemSize, itemSize)
            
            love.graphics.setColor(Style.Colors.BORDER)
            love.graphics.setLineWidth(Style.Borders.Width.THIN)
            love.graphics.rectangle("line", x, y, itemSize, itemSize)
        end
    end
end

-- ============================================================================
-- RETURN MODULE (optional - this file is just for reference)
-- ============================================================================

return {
    drawStyledCard = drawStyledCard,
    drawStyledButton = drawStyledButton,
    drawStyledHealthBar = drawStyledHealthBar,
    drawStyledModal = drawStyledModal,
    drawStyledDamagePopup = drawStyledDamagePopup,
    drawStyledLayout = drawStyledLayout,
    drawStyledGrid = drawStyledGrid,
}

