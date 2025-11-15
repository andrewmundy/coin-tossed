-- Playing state - Battle Mode
local Player = require("entities.battle.player")
local Enemy = require("entities.battle.enemy")
local PowerMeter = require("entities.shared.powermeter")
local HealthBar = require("ui.battle.healthbar")
-- StaminaBar removed (not used in battle mode)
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
        self.player_weapon = {
            id = "sword",
            level = 1,
            rarity = Items.RARITY.COMMON
        }
        self.player_passives = {
            {
                id = "shield",
                level = 1,
                rarity = Items.RARITY.COMMON
            },
            {
                id = "boots",
                level = 1,
                rarity = Items.RARITY.COMMON
            }
        }
        self.player_consumables = {}
    end

    -- Create player
    local w, h = love.graphics.getDimensions()
    self.player = Player.new(w * 0.25, h * 0.4)

    -- Restore player equipment
    if self.player_weapon then
        self.player:equipWeapon(self.player_weapon.id, self.player_weapon.level, self.player_weapon.rarity)
    end

    for _, passive in ipairs(self.player_passives) do
        self.player:equipPassive(passive.id, passive.level, passive.rarity)
    end

    -- Use consumables from shop
    for _, consumable in ipairs(self.player_consumables) do
        self.player:useConsumable(consumable.id, consumable.level, consumable.rarity)
    end
    self.player_consumables = {} -- Clear after using

    -- Recalculate stats to ensure calculated_stats is initialized
    self.player:recalculateStats()

    -- Create defense meter (using power meter UI from coin mode)
    -- Start paused so it doesn't animate until zones are set up
    -- Position at bottom for portrait footer layout
    self.defense_meter = PowerMeter.new(w / 2 - 200, h - 140, 400, 30)
    self.defense_meter:pause() -- Pause immediately to prevent animation during setup
    self:updateDefenseMeter()

    -- Spawn next enemy (always spawn when entering from shop)
    self:spawnNextEnemy()

    -- Create health bar below defense meter (centered)
    self.health_bar = HealthBar.new(w / 2 - 200, h - 100, 400, 20)

    -- Stamina bar removed (not used in battle mode)

    -- Combat state
    self.waiting_for_defense = false
    self.player_attacking = false
    self.combat_message = nil
    self.combat_message_timer = 0
    self.damage_display = nil -- {damage, weapon_name, is_player, target_is_enemy}
    self.damage_display_timer = 0

    -- Enemy death animation
    self.enemy_death_timer = 0
    self.enemy_death_fade = 0

    -- Action sequence manager
    self.action_sequence = ActionSequence.new()

    -- Game state
    self.paused = false
    self.settings_button_hovered = false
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
    self.waiting_for_defense = false

    -- Update defense meter when new enemy spawns
    self:updateDefenseMeter()
end

function Playing:update(dt)
    if self.paused then return end

    -- Update entities
    self.player:update(dt)
    self.current_enemy:update(dt)
    self.defense_meter:update(dt)

    -- Update combat message timer
    if self.combat_message_timer > 0 then
        self.combat_message_timer = self.combat_message_timer - dt
        if self.combat_message_timer <= 0 then
            self.combat_message = nil
        end
    end

    -- Update damage display timer
    if self.damage_display_timer > 0 then
        self.damage_display_timer = self.damage_display_timer - dt
        if self.damage_display_timer <= 0 then
            self.damage_display = nil
        end
    end

    -- Update enemy death fade animation
    if self.enemy_death_timer > 0 then
        self.enemy_death_timer = self.enemy_death_timer - dt
        -- Calculate fade progress (0 = fully visible, 1 = fully faded)
        local timing = Config.BATTLE_SEQUENCES
        self.enemy_death_fade = 1.0 - (self.enemy_death_timer / timing.enemy_death_fade_duration)
        self.enemy_death_fade = math.max(0, math.min(1, self.enemy_death_fade))
    end

    -- Update action sequence
    self.action_sequence:update(dt)

    -- Enemy attack timing (only if not waiting for defense, not in attack sequence, and no active sequence)
    if self.current_enemy:canAttack() and
        not self.waiting_for_defense and
        not self.player_attacking and
        not self.action_sequence:isActive() then
        -- Start attack warning - meter will cycle indefinitely until player selects defense
        self.waiting_for_defense = true
        self.defense_meter:reset()
        self.defense_meter:resume()
    end

    -- Defense bar continues cycling - player must manually select defense
    -- No automatic timeout - player has full control
end

function Playing:processDefense()
    local defense_zone = self.defense_meter:hit()
    self.defense_meter:pause()
    self.waiting_for_defense = false

    local enemy_damage = self.current_enemy.damage

    -- Map power meter result to defense type
    local defense_type = "fail" -- Default

    -- Use defense_type from the zone if available, otherwise map from result
    if defense_zone.defense_type then
        defense_type = defense_zone.defense_type
    elseif self.defense_meter.defense_zones then
        -- Fallback: use defense_zones mapping
        local hit_position = self.defense_meter.position
        for _, def_zone in ipairs(self.defense_meter.defense_zones) do
            if hit_position >= def_zone.start and hit_position < def_zone.stop then
                defense_type = def_zone.type
                break
            end
        end
    else
        -- Final fallback: map from power meter result
        if defense_zone.result == "heads" then
            defense_type = "parry"
        elseif defense_zone.result == "edge" then
            defense_type = "dodge"
        elseif defense_zone.result == "tails" then
            -- Check position to determine block vs fail
            local zone_center = (defense_zone.start + defense_zone.stop) / 2
            if zone_center < 0.5 then
                defense_type = "block"
            else
                defense_type = "fail"
            end
        end
    end

    -- Get timing config
    local timing = Config.BATTLE_SEQUENCES

    -- Build action sequence based on defense type
    local sequence = {}
    local weapon_def = self.player.weapon and Items.getWeapon(self.player.weapon.id)
    local weapon_name = weapon_def and weapon_def.name or "Fists"

    -- Build action sequence based on defense type
    if defense_type == "parry" then
        -- Step 1: Show defense result message
        table.insert(sequence, {
            duration = timing.defense_result_duration,
            action = function()
                self.combat_message = "PARRY SUCCESS!"
                self.combat_message_timer = timing.defense_result_duration
                self.player:onParry()
            end
        })

        -- Step 2: Delay after defense result
        table.insert(sequence, {
            duration = timing.delay_after_defense_result,
            action = function()
                self.combat_message = nil
            end
        })

        -- Step 3: Show parry counter-attack damage over enemy
        table.insert(sequence, {
            duration = timing.defense_effect_duration,
            action = function()
                local counter_damage = math.floor(enemy_damage * 0.5)
                self.damage_display = {
                    damage = counter_damage,
                    weapon_name = "Parried with " .. weapon_name,
                    is_player = true,
                    target_is_enemy = true
                }
                self.damage_display_timer = timing.defense_effect_duration

                local killed = self.current_enemy:takeDamage(counter_damage)
                if killed then
                    self.action_sequence:cancel()
                    self:onEnemyKilled()
                    return
                end
            end
        })

        -- Step 4: Delay before player attack
        table.insert(sequence, {
            duration = timing.delay_after_defense_effect,
            action = function()
                self.damage_display = nil
            end
        })
    elseif defense_type == "block" then
        -- Step 1: Show defense result message
        table.insert(sequence, {
            duration = timing.defense_result_duration,
            action = function()
                self.combat_message = "BLOCKED!"
                self.combat_message_timer = timing.defense_result_duration
            end
        })

        -- Step 2: Delay after defense result
        table.insert(sequence, {
            duration = timing.delay_after_defense_result,
            action = function()
                self.combat_message = nil
            end
        })

        -- Step 3: Show block damage over player
        table.insert(sequence, {
            duration = timing.defense_effect_duration,
            action = function()
                local block_damage_reduction = self.player.calculated_stats.block_damage_reduction or 0
                local small_damage = math.max(1, math.floor(enemy_damage * 0.10 * (1.0 - block_damage_reduction)))

                self.damage_display = {
                    damage = small_damage,
                    weapon_name = "Blocked",
                    is_player = false,
                    target_is_enemy = false
                }
                self.damage_display_timer = timing.defense_effect_duration

                local damage_taken = self.player:takeDamage(small_damage, "block")
                if damage_taken then
                    self.action_sequence:cancel()
                    self:onPlayerDeath()
                    return
                end
            end
        })

        -- Step 4: Delay before player attack
        table.insert(sequence, {
            duration = timing.delay_after_defense_effect,
            action = function()
                self.damage_display = nil
            end
        })
    elseif defense_type == "dodge" then
        -- Step 1: Show defense result message
        table.insert(sequence, {
            duration = timing.defense_result_duration,
            action = function()
                self.combat_message = "DODGED!"
                self.combat_message_timer = timing.defense_result_duration
            end
        })

        -- Step 2: Delay (no damage display for dodge)
        table.insert(sequence, {
            duration = timing.delay_after_defense_result + timing.delay_after_defense_effect,
            action = function()
                self.combat_message = nil
            end
        })
    else -- fail
        -- Step 1: Show defense result message
        table.insert(sequence, {
            duration = timing.defense_result_duration,
            action = function()
                self.combat_message = "FAILED DEFENSE!"
                self.combat_message_timer = timing.defense_result_duration
            end
        })

        -- Step 2: Delay after defense result
        table.insert(sequence, {
            duration = timing.delay_after_defense_result,
            action = function()
                self.combat_message = nil
            end
        })

        -- Step 3: Show fail damage over player
        table.insert(sequence, {
            duration = timing.defense_effect_duration,
            action = function()
                self.damage_display = {
                    damage = enemy_damage,
                    weapon_name = "Failed Defense",
                    is_player = false,
                    target_is_enemy = false
                }
                self.damage_display_timer = timing.defense_effect_duration

                local damage_taken = self.player:takeDamage(enemy_damage, "failed")
                if damage_taken then
                    self.action_sequence:cancel()
                    self:onPlayerDeath()
                    return
                end
            end
        })

        -- Step 4: Delay before player attack
        table.insert(sequence, {
            duration = timing.delay_after_defense_effect,
            action = function()
                self.damage_display = nil
            end
        })
    end

    -- Step 5: Player attacks
    table.insert(sequence, {
        duration = timing.player_attack_duration,
        action = function()
            self.player_attacking = true
            if self.player.weapon then
                local damage = self.player:attack()
                if damage > 0 then
                    self.damage_display = {
                        damage = damage,
                        weapon_name = weapon_name .. " Attack",
                        is_player = true,
                        target_is_enemy = true
                    }
                    self.damage_display_timer = timing.player_attack_duration

                    local killed = self.current_enemy:takeDamage(damage)
                    if killed then
                        self.action_sequence:cancel()
                        self:onEnemyKilled()
                        return
                    end
                end
            end
        end
    })

    -- Step 6: Cleanup and reset for next cycle
    table.insert(sequence, {
        duration = timing.delay_after_player_attack,
        action = function()
            self.damage_display = nil
            self.player_attacking = false
            self.current_enemy.attack_timer = 0 -- Reset enemy timer to trigger next attack
        end
    })

    -- Start the action sequence
    self.action_sequence:start(sequence, function()
        -- On complete callback (optional)
    end)
end

function Playing:triggerEnemyAttack()
    -- Enemy attacks immediately after player attack
    self.player_attacking = false

    -- Enemy attacks player (this happens immediately, no defense phase)
    local enemy_damage = self.current_enemy:attack()
    if enemy_damage > 0 then
        -- Show enemy damage display over player (is_player = false means enemy attack, displayed over player)
        self.damage_display = {
            damage = enemy_damage,
            weapon_name = self.current_enemy.name .. " Attack",
            is_player = false,      -- Enemy attack
            target_is_enemy = false -- Displayed over player
        }
        self.damage_display_timer = 1.5

        -- Apply damage to player (no defense for this immediate counter-attack)
        local damage_taken = self.player:takeDamage(enemy_damage, "failed")
        if damage_taken then
            self:onPlayerDeath()
            return
        end
    end

    -- Reset enemy attack timer - when it reaches attack_speed, will trigger defense phase
    self.current_enemy.attack_timer = 0
end

function Playing:onEnemyKilled()
    self.player:onKill()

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

    -- Draw player
    self.player:draw()

    -- Draw enemy with fade effect during death animation
    if self.enemy_death_fade > 0 then
        -- Apply fade and flash effects during death
        love.graphics.push()

        -- Calculate enemy position (same as in enemy:draw)
        local enemy_x = w * 0.5
        local enemy_y = h * 0.35

        -- Flash effect (makes enemy flash white before fading)
        if self.enemy_death_fade < 0.3 then
            -- Brief white flash
            love.graphics.setColor(1, 1, 1, 1)
        else
            -- Fade out effect
            local alpha = 1.0 - self.enemy_death_fade
            love.graphics.setColor(1, 1, 1, alpha)
        end

        -- Scale enemy down slightly as it fades
        local scale = 1.0 - (self.enemy_death_fade * 0.3)
        love.graphics.translate(enemy_x, enemy_y)
        love.graphics.scale(scale, scale)
        love.graphics.translate(-enemy_x, -enemy_y)

        self.current_enemy:draw()
        love.graphics.pop()
        love.graphics.setColor(1, 1, 1, 1)
    else
        -- Normal drawing
        self.current_enemy:draw()
    end

    -- Draw health bar
    self.health_bar:draw(self.player.health, self.player.max_health)

    -- Draw defense meter (only when waiting for defense)
    if self.waiting_for_defense then
        -- Draw zone labels on the meter
        local meter_x = self.defense_meter.x
        local meter_y = self.defense_meter.y
        local meter_w = self.defense_meter.width
        local meter_h = self.defense_meter.height

        -- Draw the power meter
        self.defense_meter:draw()

        -- Draw defense zone labels (skip fail zones - red color is enough)
        if self.defense_meter.defense_zones then
            for _, zone in ipairs(self.defense_meter.defense_zones) do
                -- Skip fail zones - don't draw labels for them
                if zone.type == "fail" then
                    goto continue
                end

                local zone_x = meter_x + zone.start * meter_w
                local zone_w = (zone.stop - zone.start) * meter_w
                local label = zone.type:upper()

                love.graphics.setColor(DOS.BLACK)
                love.graphics.setFont(Fonts.small)
                love.graphics.printf(label, zone_x, meter_y + meter_h / 2 - 6, zone_w, "center")

                ::continue::
            end
        end

        -- Draw warning text above footer
        love.graphics.setColor(DOS.BRIGHT_RED)
        love.graphics.setFont(Fonts.medium)
        love.graphics.printf("ENEMY ATTACKING!", 0, h - 250, w, "center")
        love.graphics.setColor(DOS.WHITE)
        love.graphics.setFont(Fonts.small)
        love.graphics.printf("Click meter or press SPACE to select defense", 0, h - 220, w, "center")
    end

    -- Draw combat message
    if self.combat_message then
        local alpha = math.min(1, self.combat_message_timer / 0.3)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.setFont(Fonts.xlarge)
        love.graphics.printf(self.combat_message, 0, h / 2 - 30, w, "center")
    end

    -- Draw damage display with black background
    if self.damage_display then
        local alpha = math.min(1, self.damage_display_timer / 1.5)
        local display = self.damage_display

        -- Position based on target (where damage is shown)
        -- Enemy damage shows over enemy (center), player damage shows in footer area
        local display_y = display.target_is_enemy and h * 0.25 or h * 0.60
        local display_x = w * 0.5

        -- Color based on attacker (green for player, red for enemy)
        local text_color = display.is_player and DOS.BRIGHT_GREEN or DOS.BRIGHT_RED

        -- Measure text for background sizing
        love.graphics.setFont(Fonts.xlarge)
        local damage_text = "-" .. display.damage
        local damage_width = Fonts.xlarge:getWidth(damage_text)
        local damage_height = Fonts.xlarge:getHeight()

        love.graphics.setFont(Fonts.medium)
        local weapon_text = display.weapon_name
        local weapon_width = Fonts.medium:getWidth(weapon_text)
        local weapon_height = Fonts.medium:getHeight()

        -- Calculate background box dimensions
        local max_width = math.max(damage_width, weapon_width) + 30
        local total_height = damage_height + weapon_height + 20
        local box_x = display_x - max_width / 2
        local box_y = display_y - 25

        -- Draw black background box
        love.graphics.setColor(0, 0, 0, alpha * 0.85)
        love.graphics.rectangle("fill", box_x, box_y, max_width, total_height)

        -- Draw colored border
        love.graphics.setColor(text_color[1], text_color[2], text_color[3], alpha * 0.6)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", box_x, box_y, max_width, total_height)

        -- Draw damage number
        love.graphics.setColor(text_color[1], text_color[2], text_color[3], alpha)
        love.graphics.setFont(Fonts.xlarge)
        love.graphics.printf(damage_text, display_x - damage_width / 2, display_y - 20, damage_width, "center")

        -- Draw weapon name
        love.graphics.setColor(DOS.WHITE[1], DOS.WHITE[2], DOS.WHITE[3], alpha * 0.9)
        love.graphics.setFont(Fonts.medium)
        love.graphics.printf(weapon_text, display_x - weapon_width / 2, display_y + 20, weapon_width, "center")
    end

    -- Draw souls display in box below health bar
    local box_y = h - 70
    local box_height = 30
    local souls_box_x = w / 2 - 200
    local souls_box_width = 195

    -- Souls box background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", souls_box_x, box_y, souls_box_width, box_height)

    -- Souls box border
    love.graphics.setColor(DOS.BORDER)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", souls_box_x, box_y, souls_box_width, box_height)

    -- Souls text
    love.graphics.setColor(DOS.GREEN)
    love.graphics.setFont(Fonts.small)
    love.graphics.printf("SOULS: " .. math.floor(self.souls), souls_box_x + 10, box_y + 8, souls_box_width - 20, "left")

    -- Draw wave/boss info at top center for portrait layout
    love.graphics.setColor(DOS.LIGHT_GRAY)
    love.graphics.setFont(Fonts.medium)
    if self.current_enemy.is_boss then
        love.graphics.printf("BOSS " .. self.boss_level, 0, 20, w, "center")
    else
        love.graphics.printf("Wave " .. self.enemy_wave .. " - Enemy " .. self.enemy_index, 0, 20, w, "center")
    end

    -- Draw weapon info in box below health bar
    local weapon_box_x = w / 2 + 5
    local weapon_box_width = 195

    -- Weapon box background
    love.graphics.setColor(DOS.DARK_GRAY)
    love.graphics.rectangle("fill", weapon_box_x, box_y, weapon_box_width, box_height)

    -- Weapon box border
    love.graphics.setColor(DOS.BORDER)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", weapon_box_x, box_y, weapon_box_width, box_height)

    -- Weapon text and icon
    if self.player.weapon then
        local weapon_def = Items.getWeapon(self.player.weapon.id)
        if weapon_def then
            -- Draw weapon icon if available
            local icon_x = weapon_box_x + 8
            local icon_y = box_y + box_height / 2
            if weapon_def.image and Images.battle_weapons and Images.battle_weapons[weapon_def.image] then
                love.graphics.setColor(1, 1, 1, 1)
                local weapon_img = Images.battle_weapons[weapon_def.image]
                local img_w = weapon_img:getWidth()
                local img_h = weapon_img:getHeight()
                local scale = math.min(20 / img_w, 20 / img_h) -- Fit within 20x20
                love.graphics.draw(weapon_img, icon_x, icon_y, 0, scale, scale, 0, img_h / 2)
            end

            -- Draw weapon name
            love.graphics.setColor(DOS.BRIGHT_CYAN)
            love.graphics.setFont(Fonts.small)
            love.graphics.printf(weapon_def.name .. " (Lv." .. self.player.weapon.level .. ")",
                weapon_box_x + 35, box_y + 8, weapon_box_width - 45, "left")
        end
    else
        love.graphics.setColor(DOS.LIGHT_GRAY)
        love.graphics.setFont(Fonts.small)
        love.graphics.printf("No Weapon", weapon_box_x + 10, box_y + 8, weapon_box_width - 20, "left")
    end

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
    local settings_button_size = 30
    local settings_button_x = w - settings_button_size - 10
    local settings_button_y = 10

    if x >= settings_button_x and x <= settings_button_x + settings_button_size and
        y >= settings_button_y and y <= settings_button_y + settings_button_size then
        self.settings_button_hovered = true
    else
        self.settings_button_hovered = false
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

        -- Check defense meter click (when waiting for defense)
        if self.waiting_for_defense then
            local meter_x = self.defense_meter.x
            local meter_y = self.defense_meter.y
            local meter_w = self.defense_meter.width
            local meter_h = self.defense_meter.height

            if x >= meter_x and x <= meter_x + meter_w and
                y >= meter_y and y <= meter_y + meter_h then
                self:processDefense()
            end
        end
    end
end

function Playing:keypressed(key)
    if key == "escape" then
        self:openSettings()
    elseif key == "space" and self.waiting_for_defense then
        self:processDefense()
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
        player_weapon = self.player.weapon,
        player_passives = self.player.passives,
        player_consumables = self.player_consumables
    }

    Gamestate.switch(Shop, self, game_data)
end

function Playing:updateDefenseMeter()
    -- Rebuild defense meter with current player stats (including consumable effects)
    if not self.defense_meter then return end

    -- Get config values
    local defense_config = Config.DEFENSE_METER
    local zones_config = defense_config.zones
    local bonus_scaling = defense_config.bonus_scaling
    local size_limits = defense_config.size_limits

    -- Get player stats
    local stats = self.player.calculated_stats or {}

    -- Calculate positions dynamically from config
    local current_pos = 0.0
    local defense_zones = {}

    for i, zone_config in ipairs(zones_config) do
        local zone_size = zone_config.size

        -- Apply player bonuses to defense zones (not fail zones)
        if zone_config.type ~= "fail" then
            local bonus = (stats[zone_config.type .. "_window_bonus"] or 0) + (stats.all_defense_window_bonus or 0)
            zone_size = zone_size + (bonus * (bonus_scaling[zone_config.type] or 0))

            -- Clamp to size limits
            local limits = size_limits[zone_config.type]
            if limits then
                zone_size = math.max(limits.min, math.min(limits.max, zone_size))
            end
        else
            -- For fail zones, just clamp to limits
            local limits = size_limits.fail
            if zone_config.size and limits then
                zone_size = math.max(limits.min, math.min(limits.max, zone_size))
            end
        end

        -- Use explicit position if provided, otherwise continue from current
        local start_pos = zone_config.position or current_pos

        -- Calculate stop position
        local stop_pos
        if zone_config.size == nil then
            -- Auto-fill remaining space
            stop_pos = 1.0
        else
            stop_pos = start_pos + (zone_size / 100)
        end

        -- Map color to result type for PowerMeter
        local result_type = "tails" -- default
        if zone_config.color == "heads" then
            result_type = "heads"
        elseif zone_config.color == "edge" or zone_config.color == "custom" then
            result_type = "edge"
        end

        -- Build zone data
        local zone_data = {
            type = zone_config.type,
            start = start_pos,
            stop = stop_pos,
            result = result_type
        }

        -- Add custom color if specified
        if zone_config.custom_color then
            zone_data.color_override = zone_config.custom_color
        end

        table.insert(defense_zones, zone_data)
        current_pos = stop_pos
    end

    -- Store defense zones for mapping (used to determine which zone was hit)
    self.defense_meter.defense_zones = defense_zones

    -- Rebuild power meter zones to match defense zones
    local Config = require("config")
    local original_heads = Config.POWER_METER.heads
    local original_edge = Config.POWER_METER.edge

    -- Build heads and edge configs from defense zones
    local heads_config = {}
    local edge_config = {}

    for _, zone in ipairs(defense_zones) do
        if zone.type ~= "fail" then
            local zone_size_percent = (zone.stop - zone.start) * 100

            if zone.result == "heads" then
                table.insert(heads_config, {
                    position = zone.start,
                    size = zone_size_percent,
                    level = 1
                })
            elseif zone.result == "edge" then
                table.insert(edge_config, {
                    position = zone.start,
                    size = zone_size_percent
                })
            end
        end
    end

    -- Apply custom configs
    Config.POWER_METER.heads = heads_config
    Config.POWER_METER.edge = edge_config

    -- Rebuild zones
    local effects = {
        heads_zone_size_multiplier = 1.0,
        edge_zone_size_multiplier = 1.0,
        extra_heads_zones = 0
    }
    self.defense_meter:rebuildZones(effects)

    -- Map power meter zones to defense types based on position
    for _, pm_zone in ipairs(self.defense_meter.zones) do
        local zone_center = (pm_zone.start + pm_zone.stop) / 2

        -- Find which defense zone this power meter zone belongs to
        for _, def_zone in ipairs(defense_zones) do
            if zone_center >= def_zone.start and zone_center < def_zone.stop then
                pm_zone.defense_type = def_zone.type

                -- Apply color override if specified
                if def_zone.color_override then
                    pm_zone.color_override = def_zone.color_override
                end
                break
            end
        end
    end

    -- Restore original config
    Config.POWER_METER.heads = original_heads
    Config.POWER_METER.edge = original_edge
end

function Playing:openSettings()
    local Gamestate = require("utils.gamestate")
    local Settings = require("states.shared.settings")

    local game_data = {
        game_mode = "battle",
        souls = self.souls,
        boss_level = self.boss_level,
        enemy_wave = self.enemy_wave,
        enemy_index = self.enemy_index,
        player_weapon = self.player.weapon,
        player_passives = self.player.passives,
        player_consumables = self.player_consumables
    }

    Gamestate.switch(Settings, self, game_data)
end

return Playing
