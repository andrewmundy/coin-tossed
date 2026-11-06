-- Playing state - Battle Mode (Real-Time Combat)
local Player = require("entities.battle.player")
local Enemy = require("entities.battle.enemy")
local AttackBar = require("entities.battle.attackbar")
local HealthBar = require("ui.battle.healthbar")
local Items = require("systems.battle.items")
local ActionSequence = require("states.battle.actionsequence")
local Config = require("config")

local Playing = {}

-- Enemy wave definitions
local ENEMY_WAVES = {
    { type = "bandit" },
    { type = "warrior" },
    { type = "mage" },
    { type = "wolf" }
}

local BOSS_TYPES = {
    "boss1",
    "boss2",
    "boss3"
}

function Playing:enter(previous_state, game_data)
    -- Store game mode
    -- Determine if we're returning from shop
    local shop_data = nil
    if previous_state and previous_state.game_data then
        -- Previous state is Shop, get game_data from it
        shop_data = previous_state.game_data
    elseif game_data and game_data.souls ~= nil then
        -- game_data was passed directly
        shop_data = game_data
    end

    if shop_data then
        -- Returning from shop - restore all state
        self.game_mode = shop_data.game_mode or "battle"
        self.souls = shop_data.souls or 0
        print(string.format("Returning from shop with %d souls", self.souls))
        self.boss_level = shop_data.boss_level or 1
        self.enemy_wave = shop_data.enemy_wave or 1
        self.enemy_index = shop_data.enemy_index or 1
        -- Load equipment (new unified system)
        self.player_equipment = shop_data.player_equipment or {}
        -- Load health potion (separate, always equipped)
        self.health_potion = shop_data.health_potion or {
            id = "health_potion",
            type = "consumable",
            level = 1,
            rarity = Items.RARITY.COMMON
        }
        self.health_potion_cooldown = 0
        -- Legacy support (for old saves)
        self.player_weapon = shop_data.player_weapon
        self.player_passives = shop_data.player_passives or {}
        self.player_consumables = shop_data.player_consumables or {}
    else
        -- New game
        self.game_mode = game_data and game_data.game_mode or "battle"
        -- New game - give starting equipment
        self.souls = 0
        self.boss_level = 1
        self.enemy_wave = 1
        self.enemy_index = 1
        -- Initialize with starting equipment (unified system)
        self.player_equipment = {
            {
                id = "sword",
                type = "weapon",
                level = 1,
                rarity = Items.RARITY.COMMON
            },
            {
                id = "armor",
                type = "passive",
                level = 1,
                rarity = Items.RARITY.COMMON
            },
            {
                id = "boots",
                type = "passive",
                level = 1,
                rarity = Items.RARITY.COMMON
            }
        }
        -- Health potion is separate (always equipped, reusable)
        self.health_potion = {
            id = "health_potion",
            type = "consumable",
            level = 1,
            rarity = Items.RARITY.COMMON
        }
        self.health_potion_cooldown = 0
        -- Legacy support (for old save files)
        self.player_weapon = nil
        self.player_passives = {}
        self.player_consumables = {}
    end

    -- Create player
    local w, h = love.graphics.getDimensions()
    self.player = Player.new(w * 0.25, h * 0.4)

    -- Restore player equipment (new unified system)
    print(string.format("Loading %d equipment items", #self.player_equipment))
    for _, item in ipairs(self.player_equipment) do
        print(string.format("  Equipping %s (type: %s, level: %d)", item.id, item.type, item.level))
        self.player:equipItem(item.id, item.type, item.level, item.rarity)
    end

    -- Legacy support for old save data
    if self.player_weapon then
        print(string.format("  Legacy weapon: %s", self.player_weapon.id))
        self.player:equipWeapon(self.player_weapon.id, self.player_weapon.level, self.player_weapon.rarity)
    end

    for _, passive in ipairs(self.player_passives) do
        print(string.format("  Legacy passive: %s", passive.id))
        self.player:equipPassive(passive.id, passive.level, passive.rarity)
    end

    -- Use consumables from shop
    for _, consumable in ipairs(self.player_consumables) do
        self.player:useConsumable(consumable.id, consumable.level, consumable.rarity)
    end
    self.player_consumables = {} -- Clear after using

    -- Recalculate stats to ensure calculated_stats is initialized
    self.player:recalculateStats()

    -- Create attack bar (always oscillating for real-time combat)
    -- Position at bottom for portrait footer layout
    -- Create attack bar with position/size from config
    local bar_config = Config.ATTACK_BAR.position
    local bar_x = (w * bar_config.x_center) - (bar_config.width / 2) + bar_config.x_offset
    local bar_y = h - bar_config.y_from_bottom
    self.attack_bar = AttackBar.new(bar_x, bar_y, bar_config.width, bar_config.height)

    -- Spawn next enemy (always spawn when entering from shop)
    self:spawnNextEnemy()

    -- Create health bar below attack bar (centered)
    self.health_bar = HealthBar.new(w / 2 - 200, h - 100, 400, 20)

    -- Real-time combat state
    self.player_attack_cooldown = 0     -- Time until player can attack again
    -- enemy_attack_timer is set by resetEnemyAttackTimer (called in spawnNextEnemy)
    self.enemy_telegraph_active = false -- Visual warning before enemy attack
    self.enemy_telegraph_timer = 0

    -- Shake animations
    self.player_shake_timer = 0
    self.player_shake_intensity = 0
    self.enemy_shake_timer = 0
    self.enemy_shake_intensity = 0

    -- Enemy death animation
    self.enemy_death_timer = 0
    self.enemy_death_fade = 0

    -- Action sequence manager
    self.action_sequence = ActionSequence.new()

    -- Game state
    self.paused = false
    self.settings_button_hovered = false
    self.hovered_action_button = nil -- Track which action button is hovered ("potion", "weapon", or nil)
end

function Playing:spawnNextEnemy()
    local w, h = love.graphics.getDimensions()

    -- Determine enemy type
    local enemy_type
    if self.enemy_index <= 3 then
        -- Regular enemy wave (randomize from available enemies)
        local random_enemy = ENEMY_WAVES[love.math.random(#ENEMY_WAVES)]
        enemy_type = random_enemy.type
    else
        -- Boss
        local boss_index = ((self.boss_level - 1) % #BOSS_TYPES) + 1
        enemy_type = BOSS_TYPES[boss_index]
    end

    self.current_enemy = Enemy.new(w * 0.75, h * 0.4, enemy_type)

    -- Reset enemy attack timer
    self:resetEnemyAttackTimer()

    -- Resume attack bar when new enemy spawns
    self.attack_bar.active = true
end

function Playing:resetEnemyAttackTimer()
    if not self.current_enemy then return end
    -- Enemy attacks based on their attack speed
    local attack_interval = self.current_enemy.attack_speed or 3.0
    self.enemy_attack_timer = attack_interval
    self.enemy_telegraph_active = false
    self.enemy_telegraph_timer = 0
end

function Playing:getPlayerAttackCooldown()
    local weapon = self.player:getWeapon()
    if not weapon then
        return 1.0 -- Default cooldown if no weapon
    end

    local weapon_def = Items.getWeapon(weapon.id)
    if not weapon_def then return 1.0 end

    -- Map attack speed to cooldown duration
    local speed_map = {
        fast = 0.5,
        medium = 1.0,
        slow = 1.5
    }

    return speed_map[weapon_def.attack_speed] or 1.0
end

function Playing:update(dt)
    if self.paused then return end

    -- Update entities
    self.player:update(dt)
    self.current_enemy:update(dt)
    self.attack_bar:update(dt) -- Always oscillating

    -- Update shake timers
    if self.player_shake_timer > 0 then
        self.player_shake_timer = self.player_shake_timer - dt
    end

    if self.enemy_shake_timer > 0 then
        self.enemy_shake_timer = self.enemy_shake_timer - dt
    end

    -- Update enemy death fade animation
    if self.enemy_death_timer > 0 then
        self.enemy_death_timer = self.enemy_death_timer - dt
        local timing = Config.BATTLE_SEQUENCES
        self.enemy_death_fade = 1.0 - (self.enemy_death_timer / timing.enemy_death_fade_duration)
        self.enemy_death_fade = math.max(0, math.min(1, self.enemy_death_fade))
    end

    -- Update action sequence
    self.action_sequence:update(dt)

    -- Real-time combat updates (only when not in action sequence)
    if not self.action_sequence:isActive() then
        -- Update player attack cooldown
        if self.player_attack_cooldown > 0 then
            self.player_attack_cooldown = self.player_attack_cooldown - dt
        end

        -- Update health potion cooldown
        if self.health_potion_cooldown > 0 then
            self.health_potion_cooldown = self.health_potion_cooldown - dt
        end

        -- Update enemy attack timer
        if self.enemy_attack_timer > 0 then
            self.enemy_attack_timer = self.enemy_attack_timer - dt

            -- Activate telegraph when 0.5s remaining
            if self.enemy_attack_timer <= 0.5 and not self.enemy_telegraph_active then
                self.enemy_telegraph_active = true
                self.enemy_telegraph_timer = 0
            end

            -- Update telegraph timer
            if self.enemy_telegraph_active then
                self.enemy_telegraph_timer = self.enemy_telegraph_timer + dt
            end

            -- Enemy attacks when timer reaches zero
            if self.enemy_attack_timer <= 0 then
                self:enemyAttack()
            end
        end
    end
end

-- Player initiates attack (called when spacebar pressed)
function Playing:playerAttack()
    print("Playing:playerAttack() called")

    -- Check if player can attack (cooldown must be 0)
    if self.player_attack_cooldown > 0 then
        print("  Attack blocked: cooldown active (" .. self.player_attack_cooldown .. "s remaining)")
        return -- Still on cooldown
    end

    local weapon = self.player:getWeapon()
    print("  Weapon check: " .. (weapon and weapon.id or "NONE"))
    if not weapon then
        print("  Attack blocked: no weapon equipped")
        print("  Player equipment slots: " .. #self.player.equipment)
        for i, item in ipairs(self.player.equipment) do
            print("    Slot " .. i .. ": " .. item.id .. " (" .. item.type .. ")")
        end
        return -- No weapon equipped
    end

    -- Check if enemy is already dead or dying
    if not self.current_enemy or self.current_enemy.health <= 0 or self.enemy_death_timer > 0 then
        return -- Enemy is dead or dying
    end

    -- Get attack type from current bar position
    local attack_zone = self.attack_bar:getAttackType()
    local attack_type = attack_zone.type
    local damage_mult = attack_zone.damage_mult

    -- Calculate damage with multiplier
    local base_damage = self.player:attack()
    local damage = math.floor(base_damage * damage_mult)

    -- Deal damage to enemy
    local killed = self.current_enemy:takeDamage(damage)
    if killed then
        self:onEnemyKilled()
        return
    end

    -- Trigger enemy shake animation
    self.enemy_shake_timer = 0.3
    self.enemy_shake_intensity = 4

    -- Set attack cooldown
    self.player_attack_cooldown = self:getPlayerAttackCooldown()
end

-- Use health potion
function Playing:useHealthPotion()
    -- Check if potion is on cooldown
    if self.health_potion_cooldown > 0 then
        return -- Still on cooldown
    end

    -- Check if player is at full health
    if self.player.health >= self.player.max_health then
        return -- No need to heal
    end

    -- Get attack bar zone to determine healing multiplier
    local zone = self.attack_bar:getAttackType()
    local heal_mult = zone.damage_mult -- Use same multiplier as attacks (1x, 1.5x, 2x, or 0x for miss)

    -- Get potion definition and base heal amount
    local potion_def = Items.getConsumable(self.health_potion.id)
    if not potion_def then return end

    local rarity_mult = self.health_potion.rarity.price_multiplier or 1
    local effect = potion_def.effect(self.health_potion.level, rarity_mult)

    -- Apply multiplier from attack bar
    local base_heal = effect.instant_heal
    local heal_amount = math.floor(base_heal * heal_mult)

    -- Set cooldown regardless of hit/miss
    if potion_def.get_cooldown then
        self.health_potion_cooldown = potion_def.get_cooldown(self.health_potion.level)
    else
        self.health_potion_cooldown = Config.HEALTH_POTION.base_cooldown
    end

    -- Heal player (even if 0 from miss)
    if heal_amount > 0 then
        self.player.health = math.min(self.player.health + heal_amount, self.player.max_health)
        print(string.format("Used health potion! Healed %d HP (%.1fx multiplier). Cooldown: %.1fs",
            heal_amount, heal_mult, self.health_potion_cooldown))
    else
        print("Health potion MISSED! No healing.")
    end
end

-- Enemy attacks player (called automatically by timer)
function Playing:enemyAttack()
    local enemy_damage = self.current_enemy.damage

    -- Deal damage to player
    local killed = self.player:takeDamage(enemy_damage, "normal")
    if killed then
        self:onPlayerDeath()
        return
    end

    -- Trigger player shake animation
    self.player_shake_timer = 0.3
    self.player_shake_intensity = 4

    -- Reset enemy attack timer and telegraph
    self:resetEnemyAttackTimer()
end

-- OLD triggerEnemyAttack function removed - using real-time combat now

function Playing:onEnemyKilled()
    self.player:onKill()

    -- Pause attack bar during enemy death sequence
    self.attack_bar.active = false

    -- Award souls
    local souls_earned = 100 -- Base souls for first enemy
    -- Check if this is the very first enemy (enemy_index = 1, enemy_wave = 1, boss_level = 1)
    if not (self.enemy_index == 1 and self.enemy_wave == 1 and self.boss_level == 1) then
        -- Subsequent enemies get more souls
        souls_earned = 50 + (self.boss_level * 25)
    end
    if self.current_enemy.is_boss then
        souls_earned = souls_earned * 3
    end

    -- Apply soul bonus from passives
    local soul_bonus = 1.0 + (self.player.calculated_stats.max_souls_bonus or 0)
    souls_earned = math.floor(souls_earned * soul_bonus)

    -- Apply soul potion bonus
    if self.player.active_effects.soul_potion then
        souls_earned = math.floor(souls_earned * (1.0 + self.player.active_effects.soul_potion.souls_bonus))
    end

    -- Debug: print souls before and after
    local souls_before = self.souls
    self.souls = self.souls + souls_earned
    print(string.format("Enemy killed! Earned %d souls (before: %d, after: %d)", souls_earned, souls_before, self.souls))

    -- Move to next enemy
    if self.current_enemy.is_boss then
        -- Boss defeated, move to next boss level
        self.boss_level = self.boss_level + 1
        self.enemy_wave = 1
        self.enemy_index = 1
    else
        -- Regular enemy defeated
        self.enemy_index = self.enemy_index + 1

        if self.enemy_index > 3 then
            -- Wave complete, spawn boss
            -- Don't spawn yet, shop will handle progression
        else
            -- Next enemy in wave
            -- Don't spawn yet, shop will handle progression
        end
    end

    -- Start death animation sequence
    local timing = Config.BATTLE_SEQUENCES
    local death_sequence = {}

    -- Step 1: Show death message
    table.insert(death_sequence, {
        duration = timing.enemy_death_message_duration,
        action = function()
            self.combat_message = self.current_enemy.name .. " DEFEATED!"
            self.combat_message_timer = timing.enemy_death_message_duration
            self.damage_display = nil
        end
    })

    -- Step 2: Fade out enemy
    table.insert(death_sequence, {
        duration = timing.enemy_death_fade_duration,
        action = function()
            self.combat_message = nil
            self.enemy_death_timer = timing.enemy_death_fade_duration
            self.enemy_death_fade = 0
        end
    })

    -- Step 3: Delay before shop
    table.insert(death_sequence, {
        duration = timing.delay_after_enemy_death,
        action = function()
            self.enemy_death_timer = 0
            self.enemy_death_fade = 0
        end
    })

    -- Start sequence and open shop when complete
    self.action_sequence:start(death_sequence, function()
        self:openShop()
    end)
end

function Playing:onPlayerDeath()
    local Gamestate = require("utils.gamestate")
    local GameOver = require("states.shared.gameover")

    GameOver.final_souls = self.souls
    GameOver.final_flips = 0 -- Not applicable for battle mode
    GameOver.flip_history = {}

    Gamestate.switch(GameOver)
end

function Playing:draw()
    local w, h = love.graphics.getDimensions()
    local ui = Config.BATTLE_UI

    -- Draw background
    if Shaders and Shaders.background then
        pcall(function()
            Shaders.background:send("resolution", { w, h })
        end)
        love.graphics.setShader(Shaders.background)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.rectangle("fill", 0, 0, w, h)
        love.graphics.setShader()
    else
        love.graphics.setColor(DOS.BLACK)
        love.graphics.rectangle("fill", 0, 0, w, h)
    end

    -- Calculate centered column position
    local center_x = w / 2
    local column_left = center_x - ui.column_width / 2

    -- Calculate vertical positions for UI elements (4px grid system)
    -- 1. Enemy health bar at very top with small margin
    local enemy_health_y = 32 -- 8 * 4 (aligned to 4px grid)
    local enemy_health_bar_x = column_left

    -- 2. Enemy sprite below health bar (needs space for the sprite)
    local enemy_sprite_y = enemy_health_y + ui.health_bars.height + 120 -- 120 = 30 * 4

    -- 3. Continue layout from below enemy sprite (enemy sprite is ~100px tall at scale 3)
    local current_y = enemy_sprite_y + 100 + ui.spacing.enemy_health_to_attack -- 100 = 25 * 4

    -- 3. Attack bar
    local attack_bar_y = current_y
    current_y = current_y + Config.ATTACK_BAR.position.height + ui.spacing.attack_to_player_health

    -- 4. Player health bar
    local player_health_y = current_y
    current_y = current_y + ui.health_bars.height + ui.spacing.player_health_to_buttons

    -- 5. Action buttons (centered horizontally in column)
    local button_y = current_y
    local button_size = ui.action_buttons.size
    local button_spacing = ui.action_buttons.spacing
    local total_button_width = (button_size * 2) + button_spacing
    local buttons_left = center_x - total_button_width / 2
    local potion_button_x = buttons_left
    local weapon_button_x = buttons_left + button_size + button_spacing
    current_y = current_y + button_size + ui.spacing.buttons_to_equipment

    -- 6. Equipment slots at bottom
    local equipment_slot_size = ui.equipment.slot_size
    local equipment_spacing = ui.equipment.spacing
    local num_slots = ui.equipment.visible_slots
    local total_equipment_width = (equipment_slot_size * num_slots) + (equipment_spacing * (num_slots - 1))
    local equipment_left = center_x - total_equipment_width / 2
    local equipment_y = h - ui.equipment.bottom_margin - equipment_slot_size

    -- ========== Draw Enemy ==========
    love.graphics.push()

    -- Apply shake effect when taking damage
    if self.enemy_shake_timer > 0 then
        local shake_x = (math.random() - 0.5) * self.enemy_shake_intensity
        local shake_y = (math.random() - 0.5) * self.enemy_shake_intensity
        love.graphics.translate(shake_x, shake_y)
    end

    -- Apply death fade effect
    if self.enemy_death_fade > 0 then
        -- Flash effect (makes enemy flash white before fading)
        if self.enemy_death_fade < 0.3 then
            love.graphics.setColor(1, 1, 1, 1)
        else
            local alpha = 1.0 - self.enemy_death_fade
            love.graphics.setColor(1, 1, 1, alpha)
        end

        -- Scale enemy down slightly as it fades
        local scale = 1.0 - (self.enemy_death_fade * 0.3)
        love.graphics.translate(center_x, enemy_sprite_y)
        love.graphics.scale(scale, scale)
        love.graphics.translate(-center_x, -enemy_sprite_y)

        self:drawEnemySprite(center_x, enemy_sprite_y)
        love.graphics.setColor(1, 1, 1, 1)
    else
        self:drawEnemySprite(center_x, enemy_sprite_y)
    end

    love.graphics.pop()

    -- ========== Draw Enemy Health Bar ==========
    love.graphics.push()
    if self.enemy_shake_timer > 0 then
        local shake_x = (math.random() - 0.5) * self.enemy_shake_intensity
        local shake_y = (math.random() - 0.5) * self.enemy_shake_intensity
        love.graphics.translate(shake_x, shake_y)
    end
    self:drawHealthBar(enemy_health_bar_x, enemy_health_y, ui.column_width, ui.health_bars.height,
        self.current_enemy.health, self.current_enemy.max_health, DOS.RED)
    love.graphics.pop()

    -- Draw wave/boss info at very top above enemy health bar
    love.graphics.setColor(DOS.LIGHT_GRAY)
    love.graphics.setFont(Fonts.small)
    if self.current_enemy.is_boss then
        love.graphics.printf("Wave " .. self.enemy_wave .. " - Enemy " .. self.enemy_index,
            column_left, 8, ui.column_width, "center")
    else
        love.graphics.printf("Wave " .. self.enemy_wave .. " - Enemy " .. self.enemy_index,
            column_left, 8, ui.column_width, "center")
    end

    -- ========== Draw Player UI ==========
    if ui.use_image and Images.battle_ui then
        self:drawImageBasedUI(center_x, attack_bar_y)
    else
        -- Fallback to programmatic UI
        -- ========== Draw Attack Bar ==========
        local can_attack = self.player_attack_cooldown <= 0
        -- Temporarily update attack bar position for drawing
        local original_attack_x = self.attack_bar.x
        local original_attack_y = self.attack_bar.y
        self.attack_bar.x = column_left
        self.attack_bar.y = attack_bar_y
        self.attack_bar.width = ui.column_width
        self.attack_bar:draw(can_attack)
        -- Restore original position
        self.attack_bar.x = original_attack_x
        self.attack_bar.y = original_attack_y

        -- ========== Draw Player Health Bar ==========
        love.graphics.push()
        if self.player_shake_timer > 0 then
            local shake_x = (math.random() - 0.5) * self.player_shake_intensity
            local shake_y = (math.random() - 0.5) * self.player_shake_intensity
            love.graphics.translate(shake_x, shake_y)
        end
        self:drawHealthBar(column_left, player_health_y, ui.column_width, ui.health_bars.height,
            self.player.health, self.player.max_health, DOS.BRIGHT_GREEN)
        love.graphics.pop()

        -- ========== Draw Action Buttons ==========
        -- Health Potion Button (left)
        self:drawActionButton(potion_button_x, button_y, button_size, "potion")

        -- Weapon Button (right)
        self:drawActionButton(weapon_button_x, button_y, button_size, "weapon")

        -- ========== Draw Equipment Slots ==========
        self:drawEquipmentSlots(equipment_left, equipment_y, equipment_slot_size, equipment_spacing)

        -- ========== Draw Souls Display ==========
        love.graphics.setColor(DOS.GREEN)
        love.graphics.setFont(Fonts.small)
        love.graphics.printf("SOULS: " .. math.floor(self.souls),
            column_left, equipment_y - 25, ui.column_width, "center")
    end

    love.graphics.setColor(1, 1, 1, 1)
end

-- Helper function to draw enemy sprite (centered)
function Playing:drawEnemySprite(x, y)
    if self.current_enemy and self.current_enemy.image then
        local img = self.current_enemy.image
        local img_w = img:getWidth()
        local img_h = img:getHeight()
        local scale = 3 -- Standard scale for enemies
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, x, y, 0, scale, scale, img_w / 2, img_h / 2)
    end
end

-- Helper function to draw health bars
function Playing:drawHealthBar(x, y, width, height, current_health, max_health, fill_color)
    -- Background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", x, y, width, height)

    -- Health fill
    local health_percent = math.max(0, current_health / max_health)
    love.graphics.setColor(fill_color)
    love.graphics.rectangle("fill", x + 2, y + 2, (width - 4) * health_percent, height - 4)

    -- Border
    love.graphics.setColor(DOS.BORDER)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, width, height)

    -- Health text
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setFont(Fonts.small)
    love.graphics.printf(math.floor(current_health) .. "/" .. max_health, x, y + 4, width, "center")
end

-- Helper function to draw action buttons (circular)
function Playing:drawActionButton(x, y, size, button_type)
    local center_x = x + size / 2
    local center_y = y + size / 2
    local radius = size / 2

    -- Check hover state
    local is_hovered = self.hovered_action_button == button_type
    local is_disabled = false
    local cooldown_percent = 0

    if button_type == "potion" then
        is_disabled = self.health_potion_cooldown > 0 or self.player.health >= self.player.max_health
        if self.health_potion_cooldown > 0 then
            local potion_def = Items.getConsumable("health_potion")
            local max_cooldown = potion_def.get_cooldown(self.health_potion.level)
            cooldown_percent = 1 - (self.health_potion_cooldown / max_cooldown)
        end
    elseif button_type == "weapon" then
        is_disabled = self.player_attack_cooldown > 0
        if self.player_attack_cooldown > 0 then
            local max_cooldown = self:getPlayerAttackCooldown()
            cooldown_percent = 1 - (self.player_attack_cooldown / max_cooldown)
        end
    end

    -- Draw circular background
    if is_disabled then
        love.graphics.setColor(DOS.DARK_GRAY)
    elseif is_hovered then
        love.graphics.setColor(DOS.BRIGHT_CYAN)
    else
        love.graphics.setColor(DOS.LIGHT_GRAY)
    end
    love.graphics.circle("fill", center_x, center_y, radius)

    -- Draw cooldown overlay (arc)
    if cooldown_percent > 0 and cooldown_percent < 1 then
        love.graphics.setColor(0, 0, 0, 0.7)
        -- Draw partial arc to show cooldown
        local segments = 32
        local angle_start = -math.pi / 2 -- Start at top
        local angle_end = angle_start + (2 * math.pi * (1 - cooldown_percent))
        love.graphics.arc("fill", center_x, center_y, radius, angle_start, angle_end, segments)
    end

    -- Draw border
    love.graphics.setColor(DOS.BLACK)
    love.graphics.setLineWidth(3)
    love.graphics.circle("line", center_x, center_y, radius)

    -- Draw icon
    local icon_size = Config.BATTLE_UI.action_buttons.icon_size
    if button_type == "potion" then
        -- Draw health potion icon (simple flask shape)
        love.graphics.setColor(DOS.RED)
        love.graphics.rectangle("fill", center_x - 8, center_y - 6, 16, 16)
        love.graphics.setColor(DOS.WHITE)
        love.graphics.rectangle("fill", center_x - 4, center_y - 10, 8, 4)
    elseif button_type == "weapon" then
        -- Draw weapon icon
        local weapon = self.player:getWeapon()
        if weapon then
            local weapon_def = Items.getWeapon(weapon.id)
            if weapon_def and weapon_def.image and Images.battle_weapons and Images.battle_weapons[weapon_def.image] then
                love.graphics.setColor(1, 1, 1, 1)
                local weapon_img = Images.battle_weapons[weapon_def.image]
                local img_w = weapon_img:getWidth()
                local img_h = weapon_img:getHeight()
                local scale = math.min(icon_size / img_w, icon_size / img_h)
                love.graphics.draw(weapon_img, center_x, center_y, 0, scale, scale, img_w / 2, img_h / 2)
            end
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
end

-- Helper function to draw equipment slots
function Playing:drawEquipmentSlots(x, y, slot_size, spacing)
    local num_slots = Config.BATTLE_UI.equipment.visible_slots

    for i = 1, num_slots do
        local slot_x = x + (i - 1) * (slot_size + spacing)
        local equipment_item = self.player.equipment[i]

        -- Draw slot background
        if equipment_item then
            love.graphics.setColor(DOS.DARK_GRAY)
        else
            love.graphics.setColor(0.2, 0.2, 0.2, 1)
        end
        love.graphics.rectangle("fill", slot_x, y, slot_size, slot_size)

        -- Draw slot border
        love.graphics.setColor(DOS.BORDER)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", slot_x, y, slot_size, slot_size)

        -- Draw equipment item if present
        if equipment_item then
            -- Draw item icon (simplified - just show first letter)
            love.graphics.setColor(DOS.BRIGHT_CYAN)
            love.graphics.setFont(Fonts.small)
            local item_name = ""
            if equipment_item.type == "weapon" then
                local weapon_def = Items.getWeapon(equipment_item.id)
                if weapon_def then item_name = weapon_def.name:sub(1, 1) end
            elseif equipment_item.type == "passive" then
                local passive_def = Items.getPassive(equipment_item.id)
                if passive_def then item_name = passive_def.name:sub(1, 1) end
            end
            love.graphics.printf(item_name, slot_x, y + slot_size / 2 - 6, slot_size, "center")
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
end

-- Draw dynamic attack/power bar with chunky pixel art styling
function Playing:drawDynamicAttackBar(x, y, width, height, show_indicator)
    -- Drop shadow (bottom/right offset for 3D depth)
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.rectangle("fill", x + 4, y + 4, width, height)

    -- Main background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", x, y, width, height)

    -- Draw zones with chunky styling
    for _, zone in ipairs(self.attack_bar.zones) do
        local zone_x = x + zone.start * width
        local zone_width = (zone.stop - zone.start) * width

        -- Apply hop offset if this zone was just hit
        local y_offset = 0
        if zone == self.attack_bar.last_hit_zone and self.attack_bar.hop_timer > 0 then
            y_offset = -self.attack_bar.zone_hop_offset
        end

        -- Zone background
        love.graphics.setColor(zone.color)
        love.graphics.rectangle("fill", zone_x + 3, y + 3 + y_offset, zone_width - 6, height - 6)

        -- Top highlight (for 3D bevel effect)
        love.graphics.setColor(1, 1, 1, 0.4)
        love.graphics.rectangle("fill", zone_x + 3, y + 3 + y_offset, zone_width - 6, 3)

        -- Left highlight
        love.graphics.rectangle("fill", zone_x + 3, y + 3 + y_offset, 3, height - 6)

        -- Bottom shadow (for 3D bevel effect)
        love.graphics.setColor(0, 0, 0, 0.4)
        love.graphics.rectangle("fill", zone_x + 3, y + height - 6 + y_offset, zone_width - 6, 3)

        -- Right shadow
        love.graphics.rectangle("fill", zone_x + zone_width - 6, y + 3 + y_offset, 3, height - 6)

        -- Zone border
        love.graphics.setColor(DOS.BLACK)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle("line", zone_x + 3, y + 3 + y_offset, zone_width - 6, height - 6)

        -- Zone label
        if zone.label and zone.label ~= "" then
            love.graphics.setColor(DOS.BLACK)
            love.graphics.setFont(Fonts.small)
            love.graphics.printf(zone.label, zone_x + 3, y + height / 2 - 6 + y_offset, zone_width - 6, "center")
        end
    end

    -- Chunky outer border (3px thick)
    love.graphics.setColor(DOS.BLACK)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", x, y, width, height)

    -- Inner highlight border (top-left, for extra chunkiness)
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.setLineWidth(2)
    love.graphics.line(x + 2, y + 2, x + width - 2, y + 2)  -- Top
    love.graphics.line(x + 2, y + 2, x + 2, y + height - 2) -- Left

    -- Moving indicator (only if show_indicator is true)
    if self.attack_bar.active and show_indicator then
        local indicator_x = x + self.attack_bar.position * width

        -- Indicator shadow
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.setLineWidth(5)
        love.graphics.line(indicator_x + 2, y, indicator_x + 2, y + height)

        -- Indicator line (chunky)
        love.graphics.setColor(DOS.WHITE)
        love.graphics.setLineWidth(4)
        love.graphics.line(indicator_x, y, indicator_x, y + height)

        -- Triangle shadow
        local tri_size = 10
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.polygon("fill",
            indicator_x + 2, y - tri_size + 2,
            indicator_x - tri_size + 2, y + 2,
            indicator_x + tri_size + 2, y + 2)

        -- Triangle indicator
        love.graphics.setColor(DOS.WHITE)
        love.graphics.polygon("fill",
            indicator_x, y - tri_size,
            indicator_x - tri_size, y,
            indicator_x + tri_size, y)

        -- Triangle highlight (top edge)
        love.graphics.setColor(1, 1, 1, 0.6)
        love.graphics.setLineWidth(2)
        love.graphics.line(indicator_x - tri_size, y, indicator_x, y - tri_size)
    end

    -- Hit feedback flash
    if self.attack_bar.hit_timer > 0 and self.attack_bar.last_hit_zone then
        local alpha = math.min(1, self.attack_bar.hit_timer / 0.2)
        local zone_x = x + self.attack_bar.last_hit_zone.start * width
        local zone_width = (self.attack_bar.last_hit_zone.stop - self.attack_bar.last_hit_zone.start) * width

        love.graphics.setColor(1, 1, 1, alpha * 0.8)
        love.graphics.setLineWidth(5)
        love.graphics.rectangle("line", zone_x, y, zone_width, height)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

-- Draw the image-based UI
function Playing:drawImageBasedUI(center_x, ui_top_y)
    local ui = Config.BATTLE_UI
    local scale = ui.image_scale
    local img = Images.battle_ui
    local img_w = img:getWidth() * scale
    local img_h = img:getHeight() * scale

    -- Calculate UI position (centered horizontally)
    local ui_x = center_x - img_w / 2
    local ui_y = ui_top_y

    -- Draw the base UI image
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, ui_x, ui_y, 0, scale, scale)

    local map = ui.ui_map

    -- ========== Draw Dynamic Attack/Power Bar ==========
    -- Position it where the attack bar is in the UI image
    local bar = map.attack_bar
    local bar_x = ui_x + bar.x * scale
    local bar_y = ui_y + bar.y * scale
    local bar_w = bar.width * scale + 28
    local bar_h = bar.height * scale + 14

    -- Make the bar larger to fully cover the image area (add extra pixels)
    local extra_width = 8  -- Add 8px to width (4 on each side)
    local extra_height = 8 -- Add 8px to height
    bar_x = bar_x - extra_width / 2
    bar_w = bar_w + extra_width
    bar_h = bar_h + extra_height

    local show_indicator = self.player_attack_cooldown <= 0 and self.attack_bar.active
    self:drawDynamicAttackBar(bar_x, bar_y, bar_w, bar_h, show_indicator)

    -- ========== Draw Health Bar Fill ==========
    local health_bar = map.health_bar
    local health_percent = math.max(0, self.player.health / self.player.max_health)
    local hb_x = ui_x + health_bar.x * scale
    local hb_y = ui_y + health_bar.y * scale
    local hb_w = health_bar.width * scale
    local hb_h = health_bar.height * scale

    -- Draw health fill (semi-transparent overlay)
    love.graphics.setColor(0, 1, 0, 0.3)
    love.graphics.rectangle("fill", hb_x, hb_y, hb_w * health_percent, hb_h)

    -- Draw health text INSIDE the bar
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(Fonts.small)
    love.graphics.printf(math.floor(self.player.health) .. "/" .. self.player.max_health,
        hb_x, hb_y + (hb_h / 2) - 6, hb_w, "center")

    -- ========== Draw Action Button Icons ==========
    -- Potion icon (left circle) - coordinates are CENTER
    local potion_btn = map.potion_button
    local potion_x = ui_x + potion_btn.x * scale
    local potion_y = ui_y + potion_btn.y * scale
    local icon_size = potion_btn.radius * scale

    -- Simple potion icon (red rectangle) - centered in circle
    love.graphics.setColor(0.8, 0.2, 0.2, 1)
    local potion_icon_size = icon_size * 0.6
    love.graphics.rectangle("fill", potion_x - potion_icon_size / 2, potion_y - potion_icon_size / 2,
        potion_icon_size, potion_icon_size)

    -- Draw cooldown overlay if on cooldown
    if self.health_potion_cooldown > 0 then
        local potion_def = Items.getConsumable("health_potion")
        local max_cooldown = potion_def.get_cooldown(self.health_potion.level)
        local cooldown_percent = 1 - (self.health_potion_cooldown / max_cooldown)
        love.graphics.setColor(0, 0, 0, 0.7)
        local angle_start = -math.pi / 2
        local angle_end = angle_start + (2 * math.pi * (1 - cooldown_percent))
        love.graphics.arc("fill", potion_x, potion_y, potion_btn.radius * scale,
            angle_start, angle_end, 32)
    end

    -- Weapon icon (right circle) - coordinates are CENTER
    local weapon_btn = map.weapon_button
    local weapon_x = ui_x + weapon_btn.x * scale
    local weapon_y = ui_y + weapon_btn.y * scale

    local weapon = self.player:getWeapon()
    if weapon then
        local weapon_def = Items.getWeapon(weapon.id)
        if weapon_def and weapon_def.image and Images.battle_weapons then
            local weapon_img = Images.battle_weapons[weapon_def.image]
            if weapon_img then
                love.graphics.setColor(1, 1, 1, 1)
                local w_img_w = weapon_img:getWidth()
                local w_img_h = weapon_img:getHeight()
                local w_scale = math.min(icon_size * 1.5 / w_img_w, icon_size * 1.5 / w_img_h)
                love.graphics.draw(weapon_img, weapon_x, weapon_y, 0, w_scale, w_scale,
                    w_img_w / 2, w_img_h / 2)
            end
        end
    end

    -- Draw weapon cooldown overlay
    if self.player_attack_cooldown > 0 then
        local max_cooldown = self:getPlayerAttackCooldown()
        local cooldown_percent = 1 - (self.player_attack_cooldown / max_cooldown)
        love.graphics.setColor(0, 0, 0, 0.7)
        local angle_start = -math.pi / 2
        local angle_end = angle_start + (2 * math.pi * (1 - cooldown_percent))
        love.graphics.arc("fill", weapon_x, weapon_y, weapon_btn.radius * scale,
            angle_start, angle_end, 32)
    end

    -- ========== Draw Equipment Slot Icons (PASSIVES ONLY) ==========
    -- Equipment slots are positioned WITHIN the UI image at the bottom slots
    local eq_slots = map.equipment_slots

    -- Collect only passive items (skip weapons)
    local passives = {}
    for _, item in ipairs(self.player.equipment) do
        if item.type == "passive" then
            table.insert(passives, item)
        end
    end

    for i = 1, eq_slots.count do
        -- Position relative to UI image (not screen bottom)
        local slot_x = ui_x + (eq_slots.x_start + (i - 1) * (eq_slots.slot_size + eq_slots.spacing)) * scale
        local slot_y = ui_y + eq_slots.y * scale -- Position within the UI image
        local slot_size = eq_slots.slot_size * scale

        local passive_item = passives[i]
        if passive_item then
            -- Draw item initial
            love.graphics.setColor(DOS.BRIGHT_CYAN)
            love.graphics.setFont(Fonts.small)
            local passive_def = Items.getPassive(passive_item.id)
            if passive_def then
                local item_name = passive_def.name:sub(1, 1)
                love.graphics.printf(item_name, slot_x, slot_y + slot_size / 2 - 6, slot_size, "center")
            end
        end
    end

    -- ========== Draw Souls Display ==========
    love.graphics.setColor(DOS.GREEN)
    love.graphics.setFont(Fonts.small)
    local souls_text = "SOULS: " .. math.floor(self.souls)
    -- Position souls display below the UI image
    love.graphics.printf(souls_text, ui_x, ui_y + img_h + 4, img_w, "center")

    love.graphics.setColor(1, 1, 1, 1)
end

function Playing:drawSettingsButton()
    local w, h = love.graphics.getDimensions()
    local settings_button_size = 30
    local settings_button_x = w - settings_button_size - 10
    local settings_button_y = 10

    local text_color = self.settings_button_hovered and 1.0 or 0.7
    love.graphics.setColor(text_color, text_color, text_color, 1)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf("X", settings_button_x, settings_button_y + 5, settings_button_size, "center")

    love.graphics.setColor(1, 1, 1, 1)
end

function Playing:mousemoved(x, y)
    local w, h = love.graphics.getDimensions()
    local ui = Config.BATTLE_UI

    -- Check settings button hover
    local settings_button_size = 30
    local settings_button_x = w - settings_button_size - 10
    local settings_button_y = 10

    if x >= settings_button_x and x <= settings_button_x + settings_button_size and
        y >= settings_button_y and y <= settings_button_y + settings_button_size then
        self.settings_button_hovered = true
    else
        self.settings_button_hovered = false
    end

    -- Check action button hovers (must match draw() layout calculation)
    if ui.use_image and Images.battle_ui then
        -- Image-based UI coordinates
        local center_x = w / 2
        local enemy_health_y = 32
        local enemy_sprite_y = enemy_health_y + ui.health_bars.height + 120
        local current_y = enemy_sprite_y + 100 + ui.spacing.enemy_health_to_attack
        local attack_bar_y = current_y

        local scale = ui.image_scale
        local img = Images.battle_ui
        local img_w = img:getWidth() * scale
        local ui_x = center_x - img_w / 2
        local ui_y = attack_bar_y

        local map = ui.ui_map

        -- Potion button (left circle) - coordinates are CENTER
        local potion_btn = map.potion_button
        local potion_center_x = ui_x + potion_btn.x * scale
        local potion_center_y = ui_y + potion_btn.y * scale
        local potion_radius = potion_btn.radius * scale
        local potion_dist = math.sqrt((x - potion_center_x) ^ 2 + (y - potion_center_y) ^ 2)

        -- Weapon button (right circle) - coordinates are CENTER
        local weapon_btn = map.weapon_button
        local weapon_center_x = ui_x + weapon_btn.x * scale
        local weapon_center_y = ui_y + weapon_btn.y * scale
        local weapon_radius = weapon_btn.radius * scale
        local weapon_dist = math.sqrt((x - weapon_center_x) ^ 2 + (y - weapon_center_y) ^ 2)

        if potion_dist <= potion_radius then
            self.hovered_action_button = "potion"
        elseif weapon_dist <= weapon_radius then
            self.hovered_action_button = "weapon"
        else
            self.hovered_action_button = nil
        end
    else
        -- Fallback programmatic UI
        local center_x = w / 2

        -- Calculate button_y using same logic as draw() (4px grid aligned)
        local enemy_health_y = 32                                                  -- 8 * 4
        local enemy_sprite_y = enemy_health_y + ui.health_bars.height + 120        -- 120 = 30 * 4
        local current_y = enemy_sprite_y + 100 + ui.spacing.enemy_health_to_attack -- 100 = 25 * 4
        local attack_bar_y = current_y
        current_y = current_y + Config.ATTACK_BAR.position.height + ui.spacing.attack_to_player_health
        local player_health_y = current_y
        current_y = current_y + ui.health_bars.height + ui.spacing.player_health_to_buttons
        local button_y = current_y

        local button_size = ui.action_buttons.size
        local button_spacing = ui.action_buttons.spacing
        local total_button_width = (button_size * 2) + button_spacing
        local buttons_left = center_x - total_button_width / 2
        local potion_button_x = buttons_left
        local weapon_button_x = buttons_left + button_size + button_spacing

        -- Check potion button (circular hit test)
        local potion_center_x = potion_button_x + button_size / 2
        local potion_center_y = button_y + button_size / 2
        local potion_dist = math.sqrt((x - potion_center_x) ^ 2 + (y - potion_center_y) ^ 2)

        -- Check weapon button (circular hit test)
        local weapon_center_x = weapon_button_x + button_size / 2
        local weapon_center_y = button_y + button_size / 2
        local weapon_dist = math.sqrt((x - weapon_center_x) ^ 2 + (y - weapon_center_y) ^ 2)

        local radius = button_size / 2
        if potion_dist <= radius then
            self.hovered_action_button = "potion"
        elseif weapon_dist <= radius then
            self.hovered_action_button = "weapon"
        else
            self.hovered_action_button = nil
        end
    end
end

function Playing:mousepressed(x, y, button)
    if button == 1 then
        -- Check settings button
        local w, h = love.graphics.getDimensions()
        local settings_button_size = 30
        local settings_button_x = w - settings_button_size - 10
        local settings_button_y = 10

        if x >= settings_button_x and x <= settings_button_x + settings_button_size and
            y >= settings_button_y and y <= settings_button_y + settings_button_size then
            self:openSettings()
            return
        end

        -- Check action button clicks
        if self.hovered_action_button == "potion" then
            self:useHealthPotion()
            return
        elseif self.hovered_action_button == "weapon" then
            self:playerAttack()
            return
        end
    end
end

function Playing:keypressed(key)
    if key == "escape" then
        self:openSettings()
    elseif key == "space" then
        -- Player attacks (real-time combat)
        self:playerAttack()
    end
end

function Playing:openShop()
    local Gamestate = require("utils.gamestate")
    local Shop = require("states.battle.shop")

    -- Package game data
    local game_data = {
        game_mode = "battle",
        souls = self.souls,
        boss_level = self.boss_level,
        enemy_wave = self.enemy_wave,
        enemy_index = self.enemy_index,
        player_equipment = self.player.equipment,
        health_potion = self.health_potion, -- Include health potion
        player_consumables = self.player_consumables
    }

    Gamestate.switch(Shop, self, game_data)
end

-- OLD updateDefenseMeter function removed - not needed for real-time attack bar system

function Playing:openSettings()
    local Gamestate = require("utils.gamestate")
    local Settings = require("states.shared.settings")

    local game_data = {
        game_mode = "battle",
        souls = self.souls,
        boss_level = self.boss_level,
        enemy_wave = self.enemy_wave,
        enemy_index = self.enemy_index,
        player_equipment = self.player.equipment,
        health_potion = self.health_potion, -- Include health potion
        player_consumables = self.player_consumables
    }

    Gamestate.switch(Settings, self, game_data)
end

return Playing
