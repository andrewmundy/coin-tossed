-- Stamina bar UI component for Battle Mode
local StaminaBar = {}
StaminaBar.__index = StaminaBar

function StaminaBar.new(x, y, width, height)
    local self = setmetatable({}, StaminaBar)
    
    self.x = x or 0
    self.y = y or 0
    self.width = width or 200
    self.height = height or 20
    
    return self
end

function StaminaBar:draw(current_stamina, max_stamina)
    -- Background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", self.x, self.y, self.width, self.height)
    
    -- Stamina fill
    local stamina_percent = math.max(0, math.min(1, current_stamina / max_stamina))
    local fill_width = self.width * stamina_percent
    
    -- Cyan color for stamina
    love.graphics.setColor(DOS.BRIGHT_CYAN)
    love.graphics.rectangle("fill", self.x, self.y, fill_width, self.height)
    
    -- Border
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", self.x, self.y, self.width, self.height)
    
    -- Stamina text
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setFont(Fonts.small)
    local stamina_text = math.ceil(current_stamina) .. "/" .. max_stamina
    love.graphics.printf(stamina_text, self.x, self.y + 2, self.width, "center")
    
    love.graphics.setColor(1, 1, 1, 1)
end

return StaminaBar
