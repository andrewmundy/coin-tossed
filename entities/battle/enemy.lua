-- Enemy entity for Battle Mode
local Enemy = {}
Enemy.__index = Enemy

-- Enemy type definitions
Enemy.TYPES = {
    -- Low level enemies
    bandit = {
        name = "Bandit",
        health = 50,
        damage = 5,
        attack_speed = 2.5, -- seconds between attacks (increased for more manageable combat)
        image = "Skeleton_GBC.png" -- Using skeleton as placeholder
    },
    warrior = {
        name = "Warrior",
        health = 100,
        damage = 10,
        attack_speed = 3.0,
        image = "Goldman_GBC.png"
    },
    mage = {
        name = "Mage",
        health = 40,
        damage = 20,
        attack_speed = 3.5,
        image = "Wraith_GBC.png"
    },
    -- Bosses
    boss1 = {
        name = "Boss 1",
        health = 150,
        damage = 25,
        attack_speed = 4.0,
        image = "Dragonlord_DQ_GBC.png",
        is_boss = true
    },
    boss2 = {
        name = "Boss 2",
        health = 300,
        damage = 15,
        attack_speed = 2.8,
        image = "Chimaera_DQ_GBC.png",
        is_boss = true
    },
    boss3 = {
        name = "Boss 3",
        health = 400,
        damage = 30,
        attack_speed = 2.5,
        image = "120px-Malroth_IandII_gbc.png",
        is_boss = true
    },
    wolf = {
        name = "Wolf",
        health = 60,
        damage = 8,
        attack_speed = 2.2,
        image = "Wolf_GBC.png"
    }
}

function Enemy.new(x, y, enemy_type)
    local self = setmetatable({}, Enemy)
    
    self.x = x or 0
    self.y = y or 0
    self.type = enemy_type or "bandit"
    
    local type_def = Enemy.TYPES[self.type]
    if not type_def then
        type_def = Enemy.TYPES.bandit -- Fallback
    end
    
    self.name = type_def.name
    self.max_health = type_def.health
    self.health = self.max_health
    self.damage = type_def.damage
    self.attack_speed = type_def.attack_speed
    self.is_boss = type_def.is_boss or false
    self.image_name = type_def.image
    
    -- Load image if available
    self.image = nil
    if Images and Images.battle_enemies and Images.battle_enemies[type_def.image] then
        self.image = Images.battle_enemies[type_def.image]
    end
    
    -- Attack timing
    self.attack_timer = 0
    self.is_attacking = false
    self.attack_animation_timer = 0
    
    return self
end

function Enemy:update(dt)
    -- Update attack timer
    if not self.is_attacking then
        self.attack_timer = self.attack_timer + dt
    else
        -- Attack animation
        self.attack_animation_timer = self.attack_animation_timer + dt
        if self.attack_animation_timer >= 0.3 then
            self.is_attacking = false
            self.attack_animation_timer = 0
        end
    end
end

function Enemy:canAttack()
    return self.attack_timer >= self.attack_speed and not self.is_attacking
end

function Enemy:attack()
    if self:canAttack() then
        self.attack_timer = 0
        self.is_attacking = true
        return self.damage
    end
    return 0
end

function Enemy:takeDamage(amount)
    self.health = math.max(0, self.health - amount)
    return self.health <= 0
end

function Enemy:isDead()
    return self.health <= 0
end

function Enemy:draw()
    local w, h = love.graphics.getDimensions()
    
    -- Draw enemy sprite (centered on screen for portrait layout)
    local enemy_x = w * 0.5
    local enemy_y = h * 0.35
    
    -- Scale based on screen size
    local scale = 2.0
    
    if self.image then
        love.graphics.setColor(1, 1, 1, 1)
        local img_w = self.image:getWidth()
        local img_h = self.image:getHeight()
        love.graphics.draw(self.image, enemy_x, enemy_y, 0, scale, scale, img_w/2, img_h/2)
    else
        -- Fallback: draw placeholder rectangle
        love.graphics.setColor(DOS.RED)
        love.graphics.rectangle("fill", enemy_x - 40, enemy_y - 40, 80, 80)
        love.graphics.setColor(DOS.WHITE)
        love.graphics.setFont(Fonts.medium)
        love.graphics.printf(self.name, enemy_x - 40, enemy_y - 10, 80, "center")
    end
    
    -- Draw health bar above enemy (adjusted for portrait centered layout)
    local bar_width = 300
    local bar_height = 25
    local bar_x = enemy_x - bar_width / 2
    local bar_y = enemy_y - 120
    
    -- Background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", bar_x, bar_y, bar_width, bar_height)
    
    -- Health fill
    local health_percent = self.health / self.max_health
    local fill_width = bar_width * health_percent
    love.graphics.setColor(DOS.RED)
    love.graphics.rectangle("fill", bar_x, bar_y, fill_width, bar_height)
    
    -- Border
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", bar_x, bar_y, bar_width, bar_height)
    
    -- Health text
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setFont(Fonts.small)
    local health_text = math.ceil(self.health) .. "/" .. self.max_health
    love.graphics.printf(health_text, bar_x, bar_y + 2, bar_width, "center")
    
    -- Boss indicator
    if self.is_boss then
        love.graphics.setColor(DOS.YELLOW)
        love.graphics.setFont(Fonts.medium)
        love.graphics.printf("BOSS", enemy_x - 50, enemy_y - 100, 100, "center")
    end
    
    love.graphics.setColor(1, 1, 1, 1)
end

return Enemy
