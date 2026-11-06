-- Attack Bar for Battle Mode
-- Oscillating bar for selecting attack type (special, heavy, regular)

local Config = require("config")

local AttackBar = {}
AttackBar.__index = AttackBar

function AttackBar.new(x, y, width, height)
    local self = setmetatable({}, AttackBar)
    self.x = x
    self.y = y
    self.width = width or 400
    self.height = height or 40

    -- Bar state (always oscillating)
    self.raw_position = 0 -- 0 to 1, linear position
    self.position = 0     -- 0 to 1, eased position for display
    self.base_speed = Config.ATTACK_BAR.speed
    self.speed = self.base_speed
    self.direction = 1 -- 1 = forward, -1 = backward
    self.active = true -- Always true for real-time combat

    -- Speed variation (to prevent muscle memory)
    self.last_speed_was_fast = false -- Track alternating speed pattern

    -- Zone definitions
    self.zones = {}
    self:buildZones()

    -- Hit state
    self.last_hit_zone = nil
    self.hit_timer = 0
    self.hit_display_time = 0.3

    -- Hop animation for zones
    self.zone_hop_offset = 0
    self.hop_timer = 0
    self.hop_duration = Config.ATTACK_BAR.hop_duration

    return self
end

function AttackBar:update(dt)
    -- Always oscillating (real-time combat)
    if self.direction == 1 then
        -- Moving forward
        self.raw_position = self.raw_position + self.speed * dt

        if self.raw_position >= 1 then
            self.raw_position = 1
            self.direction = -1 -- Reverse
        end
    else
        -- Moving backward
        self.raw_position = self.raw_position - self.speed * dt

        if self.raw_position <= 0 then
            self.raw_position = 0
            self.direction = 1 -- Reverse
        end
    end

    -- Direct mapping (no easing for better player control)
    self.position = self.raw_position

    -- Update hit display timer
    if self.hit_timer > 0 then
        self.hit_timer = self.hit_timer - dt
    end

    -- Update hop animation
    if self.hop_timer > 0 then
        self.hop_timer = self.hop_timer - dt
        -- Ease out bounce
        local progress = 1 - (self.hop_timer / self.hop_duration)
        self.zone_hop_offset = math.sin(progress * math.pi) * 8 -- 8 pixel hop
    else
        self.zone_hop_offset = 0
    end
end

function AttackBar:buildZones()
    self.zones = {}

    -- Load zone sizes from config (tunable in config.lua)
    local zones_config = Config.ATTACK_BAR.zones
    local damage_mults = Config.ATTACK_BAR.damage_multipliers

    local regular_start_size = zones_config.regular_start
    local heavy_size = zones_config.heavy
    local regular_middle_size = zones_config.regular_middle
    local special_size = zones_config.special
    local miss_size = zones_config.miss

    local current_pos = 0.0

    -- Load zone labels from config
    local labels = Config.ATTACK_BAR.labels

    -- Zone 1: Regular attack (start)
    table.insert(self.zones, {
        type = "regular",
        start = current_pos,
        stop = current_pos + regular_start_size,
        color = DOS.LIGHT_GRAY,
        damage_mult = damage_mults.regular,
        label = labels.regular_start
    })
    current_pos = current_pos + regular_start_size

    -- Zone 2: Heavy attack
    table.insert(self.zones, {
        type = "heavy",
        start = current_pos,
        stop = current_pos + heavy_size,
        color = DOS.BRIGHT_BLUE,
        damage_mult = damage_mults.heavy,
        label = labels.heavy
    })
    current_pos = current_pos + heavy_size

    -- Zone 3: Regular attack (middle)
    table.insert(self.zones, {
        type = "regular",
        start = current_pos,
        stop = current_pos + regular_middle_size,
        color = DOS.LIGHT_GRAY,
        damage_mult = damage_mults.regular,
        label = labels.regular_middle
    })
    current_pos = current_pos + regular_middle_size

    -- Zone 4: Special attack
    table.insert(self.zones, {
        type = "special",
        start = current_pos,
        stop = current_pos + special_size,
        color = DOS.YELLOW,
        damage_mult = damage_mults.special,
        label = labels.special
    })
    current_pos = current_pos + special_size

    -- Zone 5: Miss zone (end)
    table.insert(self.zones, {
        type = "miss",
        start = current_pos,
        stop = 1.0,
        color = DOS.RED,
        damage_mult = damage_mults.miss,
        label = labels.miss
    })
end

function AttackBar:draw(show_indicator)
    -- show_indicator defaults to true if not provided
    if show_indicator == nil then show_indicator = true end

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

        -- Apply hop offset if this zone was just hit
        local y_offset = 0
        if zone == self.last_hit_zone and self.hop_timer > 0 then
            y_offset = -self.zone_hop_offset
        end

        -- Draw zone background
        love.graphics.setColor(zone.color)
        love.graphics.rectangle("fill", zone_x, self.y + 2 + y_offset, zone_width, self.height - 4)

        -- Draw zone border
        love.graphics.setColor(DOS.BLACK)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle("line", zone_x, self.y + 2 + y_offset, zone_width, self.height - 4)

        -- Draw zone label
        love.graphics.setColor(DOS.BLACK)
        love.graphics.setFont(Fonts.small)
        local label = zone.label
        love.graphics.printf(label, zone_x, self.y + self.height / 2 - 6 + y_offset, zone_width, "center")
    end

    -- Draw moving indicator (only if show_indicator is true)
    if self.active and show_indicator then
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

function AttackBar:randomizeSpeed()
    -- Alternate between slow and fast speeds to prevent muscle memory
    -- Similar to coin flip power meter mechanism
    local speed_config = Config.ATTACK_BAR.speed_variation

    if self.last_speed_was_fast then
        -- Generate a slow speed (0.8x to 1.0x)
        local random_factor = speed_config.slow_min +
            (love.math.random() * (speed_config.slow_max - speed_config.slow_min))
        self.speed = self.base_speed * random_factor
        self.last_speed_was_fast = false
    else
        -- Generate a fast speed (1.0x to 1.2x)
        local random_factor = speed_config.fast_min +
            (love.math.random() * (speed_config.fast_max - speed_config.fast_min))
        self.speed = self.base_speed * random_factor
        self.last_speed_was_fast = true
    end
end

function AttackBar:getAttackType()
    -- Determine which zone was hit
    for _, zone in ipairs(self.zones) do
        if self.position >= zone.start and self.position < zone.stop then
            self.last_hit_zone = zone
            self.hit_timer = self.hit_display_time
            -- Trigger hop animation
            self.hop_timer = self.hop_duration
            -- Randomize speed for next attack to prevent muscle memory
            self:randomizeSpeed()
            return zone
        end
    end

    -- Fallback (shouldn't happen)
    local zone = self.zones[#self.zones]
    self.last_hit_zone = zone
    self.hit_timer = self.hit_display_time
    self.hop_timer = self.hop_duration
    -- Randomize speed for next attack
    self:randomizeSpeed()
    return zone
end

function AttackBar:reset()
    self.raw_position = 0
    self.position = 0
    self.direction = 1
end

return AttackBar
