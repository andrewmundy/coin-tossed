-- Health bar UI component for Battle Mode
local HealthBar = {}
HealthBar.__index = HealthBar

function HealthBar.new(x, y, width, height)
    local self = setmetatable({}, HealthBar)
    
    self.x = x or 0
    self.y = y or 0
    self.width = width or 200
    self.height = height or 20
    
    return self
end

function HealthBar:draw(current_health, max_health)
    -- Background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", self.x, self.y, self.width, self.height)
    
    -- Health fill
    local health_percent = math.max(0, math.min(1, current_health / max_health))
    local fill_width = self.width * health_percent
    
    -- Color based on health percentage
    if health_percent > 0.6 then
        love.graphics.setColor(DOS.BRIGHT_GREEN)
    elseif health_percent > 0.3 then
        love.graphics.setColor(DOS.YELLOW)
    else
        love.graphics.setColor(DOS.BRIGHT_RED)
    end
    
    love.graphics.rectangle("fill", self.x, self.y, fill_width, self.height)
    
    -- Border
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", self.x, self.y, self.width, self.height)
    
    -- Health text
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setFont(Fonts.small)
    local health_text = math.ceil(current_health) .. "/" .. max_health
    love.graphics.printf(health_text, self.x, self.y + 2, self.width, "center")
    
    love.graphics.setColor(1, 1, 1, 1)
end

return HealthBar
