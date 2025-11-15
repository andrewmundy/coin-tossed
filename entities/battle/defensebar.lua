-- Defense Bar for Battle Mode
-- Similar to power meter but for selecting defense type (parry, block, dodge, fail)

local DefenseBar = {}
DefenseBar.__index = DefenseBar

function DefenseBar.new(x, y, width, height)
    local self = setmetatable({}, DefenseBar)
    self.x = x
    self.y = y
    self.width = width or 400
    self.height = height or 40

    -- Bar state
    self.raw_position = 0 -- 0 to 1, linear position
    self.position = 0     -- 0 to 1, eased position for display
    self.base_speed = 2.0
    self.speed = self.base_speed
    self.direction = 1 -- 1 = forward, -1 = returning
    self.return_speed_multiplier = 4.0
    self.active = true

    -- Zone definitions (will be rebuilt with passive bonuses)
    self.zones = {}

    -- Rebuild zones with default values
    self:rebuildZones()

    -- Hit state
    self.last_hit_zone = nil
    self.hit_timer = 0
    self.hit_display_time = 0.5

    return self
end

function DefenseBar:update(dt)
    if self.active then
        if self.direction == 1 then
            -- Moving forward
            self.raw_position = self.raw_position + self.speed * dt

            if self.raw_position >= 1 then
                self.raw_position = 1
                self.direction = -1 -- Start returning
            end
        else
            -- Moving backward (much faster)
            self.raw_position = self.raw_position - (self.speed * self.return_speed_multiplier * dt)

            if self.raw_position <= 0 then
                self.raw_position = 0
                self.direction = 1 -- Start moving forward again
            end
        end

        -- Apply easing curve (cubic ease-in) only when moving forward
        if self.direction == 1 then
            local t = self.raw_position
            self.position = t * t * t -- Cubic curve
        else
            -- Linear return (but fast)
            self.position = self.raw_position
        end
    end

    -- Update hit display timer
    if self.hit_timer > 0 then
        self.hit_timer = self.hit_timer - dt
    end
end

function DefenseBar:rebuildZones(player_stats)
    player_stats = player_stats or {}

    -- Ensure all required fields exist with defaults
    local parry_bonus = (player_stats.parry_window_bonus or 0)
    local block_bonus = (player_stats.block_window_bonus or 0)
    local dodge_bonus = (player_stats.dodge_window_bonus or 0)
    local all_bonus = (player_stats.all_defense_window_bonus or 0)

    -- Base zone sizes (as percentages of bar)
    local parry_size = 0.10 -- 10% (smallest)
    local block_size = 0.40 -- 40% (largest)
    local dodge_size = 0.20 -- 20% (medium)
    local fail_size = 0.30  -- 30% (remaining)

    -- Apply bonuses
    parry_size = parry_size + parry_bonus + all_bonus
    block_size = block_size + block_bonus + all_bonus
    dodge_size = dodge_size + dodge_bonus + all_bonus

    -- Clamp sizes
    parry_size = math.max(0.05, math.min(0.30, parry_size))
    block_size = math.max(0.20, math.min(0.60, block_size))
    dodge_size = math.max(0.10, math.min(0.40, dodge_size))

    -- Calculate positions
    local current_pos = 0.0

    -- Parry zone (smallest, first)
    local parry_start = current_pos
    local parry_stop = current_pos + parry_size
    table.insert(self.zones, {
        type = "parry",
        start = parry_start,
        stop = parry_stop,
        color = DOS.YELLOW -- Gold for parry
    })
    current_pos = parry_stop

    -- Block zone (largest)
    local block_start = current_pos
    local block_stop = current_pos + block_size
    table.insert(self.zones, {
        type = "block",
        start = block_start,
        stop = block_stop,
        color = DOS.BRIGHT_BLUE -- Blue for block
    })
    current_pos = block_stop

    -- Dodge zone (medium)
    local dodge_start = current_pos
    local dodge_stop = current_pos + dodge_size
    table.insert(self.zones, {
        type = "dodge",
        start = dodge_start,
        stop = dodge_stop,
        color = DOS.BRIGHT_GREEN -- Green for dodge
    })
    current_pos = dodge_stop

    -- Fail zone (remaining)
    local fail_start = current_pos
    local fail_stop = 1.0
    table.insert(self.zones, {
        type = "fail",
        start = fail_start,
        stop = fail_stop,
        color = DOS.RED -- Red for fail
    })
end

function DefenseBar:draw()
    -- Draw base bar
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", self.x, self.y, self.width, self.height)

    -- Draw bar outline
    love.graphics.setColor(DOS.LIGHT_GRAY)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", self.x, self.y, self.width, self.height)

    -- Draw zones
    for _, zone in ipairs(self.zones) do
        local zone_x = self.x + zone.start * self.width
        local zone_width = (zone.stop - zone.start) * self.width

        -- Draw zone background
        love.graphics.setColor(zone.color)
        love.graphics.rectangle("fill", zone_x, self.y + 2, zone_width, self.height - 4)

        -- Draw zone border
        love.graphics.setColor(DOS.BLACK)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle("line", zone_x, self.y + 2, zone_width, self.height - 4)

        -- Draw zone label
        love.graphics.setColor(DOS.BLACK)
        love.graphics.setFont(Fonts.small)
        local label = zone.type:upper()
        love.graphics.printf(label, zone_x, self.y + self.height / 2 - 6, zone_width, "center")
    end

    -- Draw moving indicator
    if self.active then
        local indicator_x = self.x + self.position * self.width

        -- Draw indicator line
        love.graphics.setColor(DOS.WHITE)
        love.graphics.setLineWidth(3)
        love.graphics.line(indicator_x, self.y, indicator_x, self.y + self.height)

        -- Draw indicator triangle
        local triangle_size = 8
        love.graphics.setColor(DOS.WHITE)
        love.graphics.polygon("fill",
            indicator_x, self.y - triangle_size,
            indicator_x - triangle_size, self.y,
            indicator_x + triangle_size, self.y
        )
    end

    -- Draw hit feedback
    if self.hit_timer > 0 and self.last_hit_zone then
        local alpha = math.min(1, self.hit_timer / 0.2)
        local zone_x = self.x + self.last_hit_zone.start * self.width
        local zone_width = (self.last_hit_zone.stop - self.last_hit_zone.start) * self.width

        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.setLineWidth(4)
        love.graphics.rectangle("line", zone_x, self.y, zone_width, self.height)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

function DefenseBar:hit()
    -- Determine which zone was hit
    for _, zone in ipairs(self.zones) do
        if self.position >= zone.start and self.position < zone.stop then
            self.last_hit_zone = zone
            self.hit_timer = self.hit_display_time
            return zone
        end
    end

    -- Fallback (shouldn't happen)
    return self.zones[#self.zones] -- Fail zone
end

function DefenseBar:reset()
    self.raw_position = 0
    self.position = 0
    self.direction = 1
    self.active = true
end

function DefenseBar:pause()
    self.active = false
end

function DefenseBar:resume()
    self.active = true
end

return DefenseBar
