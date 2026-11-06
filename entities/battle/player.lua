-- Player entity for Battle Mode
local Items = require("systems.battle.items")

local Player = {}
Player.__index = Player

function Player.new(x, y)
    local self = setmetatable({}, Player)
    
    self.x = x or 0
    self.y = y or 0
    
    -- Base stats
    self.max_health = 100
    self.health = self.max_health
    self.max_stamina = 100
    self.stamina = self.max_stamina
    
    -- Equipment (unified system - 5 total slots for weapons and passives)
    self.equipment = {} -- Array of {id, level, rarity, type}, max 5 slots
    -- Legacy support for old save data
    self.weapon = nil -- Will be migrated to equipment
    self.passives = {} -- Will be migrated to equipment
    
    -- Active consumable effects
    self.active_effects = {
        damage_potion = nil,
        speed_potion = nil,
        defense_potion = nil,
        parry_potion = nil,
        berserker_potion = nil,
        fortitude_potion = nil
    }
    
    -- Attack timing
    self.attack_timer = 0
    self.is_attacking = false
    self.attack_animation_timer = 0
    
    -- Stats from passives (calculated)
    self.calculated_stats = {}
    
    return self
end

function Player:update(dt)
    -- Update attack timer
    if not self.is_attacking then
        self.attack_timer = self.attack_timer + dt
    else
        -- Attack animation
        self.attack_animation_timer = self.attack_animation_timer + dt
        if self.attack_animation_timer >= 0.2 then
            self.is_attacking = false
            self.attack_animation_timer = 0
        end
    end
    
    -- Update consumable effects
    self:updateConsumableEffects(dt)
    
    -- Recalculate stats from passives
    self:recalculateStats()
end

function Player:recalculateStats()
    local stats = {
        health_bonus = 0,
        parry_window_bonus = 0,
        block_window_bonus = 0,
        dodge_window_bonus = 0,
        all_defense_window_bonus = 0,
        attack_speed_bonus = 0,
        attack_damage_bonus = 0,
        block_damage_reduction = 0,
        critical_damage_reduction = 0,
        parry_lifesteal = 0,
        kill_heal = 0,
        failed_defense_damage_reduction = 0,
        failed_defense_avoid_chance = 0,
        critical_hit_chance = 0,
        max_souls_bonus = 0
    }
    
    -- Apply equipment effects (passives only)
    for _, item in ipairs(self.equipment) do
        if item.type == "passive" then
            local passive_def = Items.getPassive(item.id)
            if passive_def and passive_def.effect then
                local rarity_mult = item.rarity.price_multiplier or 1.0
                local effect = passive_def.effect(item.level, rarity_mult)
                
                for key, value in pairs(effect) do
                    if stats[key] then
                        stats[key] = stats[key] + value
                    end
                end
            end
        end
    end
    
    -- Legacy support: Apply old passives if they exist
    for _, passive in ipairs(self.passives) do
        local passive_def = Items.getPassive(passive.id)
        if passive_def and passive_def.effect then
            local rarity_mult = passive.rarity.price_multiplier or 1.0
            local effect = passive_def.effect(passive.level, rarity_mult)
            
            for key, value in pairs(effect) do
                if stats[key] then
                    stats[key] = stats[key] + value
                end
            end
        end
    end
    
    -- Apply consumable effects (check all active effects)
    for effect_name, effect_data in pairs(self.active_effects) do
        if effect_data then
            if effect_name == "fortitude_potion" then
                stats.all_defense_window_bonus = stats.all_defense_window_bonus + 
                    (effect_data.all_defense_window_bonus or 0)
            elseif effect_name == "parry_potion" then
                stats.parry_window_bonus = stats.parry_window_bonus + 
                    (effect_data.parry_window_bonus or 0)
            end
        end
    end
    
    -- Update max health
    self.max_health = 100 + stats.health_bonus
    
    -- Clamp health to new max
    if self.health > self.max_health then
        self.health = self.max_health
    end
    
    self.calculated_stats = stats
end

function Player:updateConsumableEffects(dt)
    -- Update consumable effect timers
    for effect_name, effect_data in pairs(self.active_effects) do
        if effect_data then
            if effect_data.remaining_attacks then
                -- Effects that last for N attacks (handled in attack/defense)
            elseif effect_data.remaining_time then
                effect_data.remaining_time = effect_data.remaining_time - dt
                if effect_data.remaining_time <= 0 then
                    self.active_effects[effect_name] = nil
                end
            end
        end
    end
end

-- Get the first equipped weapon from equipment slots
function Player:getWeapon()
    -- Check new equipment system
    for _, item in ipairs(self.equipment) do
        if item.type == "weapon" then
            return item
        end
    end
    -- Fallback to legacy weapon slot
    return self.weapon
end

function Player:canAttack()
    local weapon = self:getWeapon()
    if not weapon then return false end
    
    local base_speed = Items.getAttackSpeed(weapon.id)
    local speed_mult = 1.0 - self.calculated_stats.attack_speed_bonus
    
    -- Apply speed potion
    if self.active_effects.speed_potion then
        speed_mult = speed_mult / self.active_effects.speed_potion.speed_multiplier
    end
    
    -- Apply berserker potion
    if self.active_effects.berserker_potion then
        speed_mult = speed_mult / self.active_effects.berserker_potion.speed_multiplier
    end
    
    local attack_cooldown = base_speed * speed_mult
    
    return self.attack_timer >= attack_cooldown and not self.is_attacking
end

function Player:attack()
    if not self:canAttack() then return 0 end
    
    local weapon = self:getWeapon()
    if not weapon then return 0 end
    
    local weapon_def = Items.getWeapon(weapon.id)
    if not weapon_def then return 0 end
    
    local damage = weapon_def.base_damage * weapon.level
    
    -- Apply rarity multiplier
    local rarity_mult = weapon.rarity.price_multiplier or 1.0
    damage = damage * rarity_mult
    
    -- Apply passive bonuses
    damage = damage * (1.0 + self.calculated_stats.attack_damage_bonus)
    
    -- Apply damage potion
    if self.active_effects.damage_potion then
        damage = damage * self.active_effects.damage_potion.damage_multiplier
        self.active_effects.damage_potion.remaining_attacks = 
            (self.active_effects.damage_potion.remaining_attacks or 0) - 1
        if self.active_effects.damage_potion.remaining_attacks <= 0 then
            self.active_effects.damage_potion = nil
        end
    end
    
    -- Apply berserker potion
    if self.active_effects.berserker_potion then
        damage = damage * self.active_effects.berserker_potion.damage_multiplier
        self.active_effects.berserker_potion.remaining_attacks = 
            (self.active_effects.berserker_potion.remaining_attacks or 0) - 1
        if self.active_effects.berserker_potion.remaining_attacks <= 0 then
            self.active_effects.berserker_potion = nil
        end
    end
    
    -- Check for critical hit
    if love.math.random() < self.calculated_stats.critical_hit_chance then
        damage = damage * 2.0
    end
    
    -- Reset attack timer
    local base_speed = Items.getAttackSpeed(weapon.id)
    local speed_mult = 1.0 - self.calculated_stats.attack_speed_bonus
    
    if self.active_effects.speed_potion then
        speed_mult = speed_mult / self.active_effects.speed_potion.speed_multiplier
        self.active_effects.speed_potion.remaining_attacks = 
            (self.active_effects.speed_potion.remaining_attacks or 0) - 1
        if self.active_effects.speed_potion.remaining_attacks <= 0 then
            self.active_effects.speed_potion = nil
        end
    end
    
    if self.active_effects.berserker_potion then
        speed_mult = speed_mult / self.active_effects.berserker_potion.speed_multiplier
    end
    
    self.attack_timer = 0
    self.is_attacking = true
    
    return math.floor(damage)
end

function Player:takeDamage(amount, defense_type)
    -- Apply defense potion reduction
    for effect_name, effect_data in pairs(self.active_effects) do
        if effect_name == "defense_potion" and effect_data then
            amount = amount * (1.0 - (effect_data.damage_reduction or 0))
            effect_data.remaining_attacks = (effect_data.remaining_attacks or 0) - 1
            if effect_data.remaining_attacks <= 0 then
                self.active_effects[effect_name] = nil
            end
            break
        end
    end
    
    -- Apply berserker potion (take more damage)
    for effect_name, effect_data in pairs(self.active_effects) do
        if effect_name == "berserker_potion" and effect_data then
            amount = amount * (effect_data.damage_taken_multiplier or 1.0)
            break
        end
    end
    
    -- Apply defense-specific reductions
    -- Note: Block damage is handled in processDefense, not here
    -- This function receives the already-calculated small damage for block
    if defense_type == "failed" then
        -- Check for avoid chance
        if love.math.random() < self.calculated_stats.failed_defense_avoid_chance then
            return 0 -- Avoided!
        end
        amount = amount * (1.0 - self.calculated_stats.failed_defense_damage_reduction)
    end
    
    -- Apply critical damage reduction
    if defense_type == "failed" then
        amount = amount * (1.0 - self.calculated_stats.critical_damage_reduction)
    end
    
    self.health = math.max(0, self.health - amount)
    return self.health <= 0
end

function Player:heal(amount)
    self.health = math.min(self.max_health, self.health + amount)
end

function Player:onParry()
    -- Lifesteal on parry
    if self.calculated_stats.parry_lifesteal > 0 then
        local heal_amount = self.max_health * self.calculated_stats.parry_lifesteal
        self:heal(heal_amount)
    end
end

function Player:onKill()
    -- Heal on kill
    if self.calculated_stats.kill_heal > 0 then
        self:heal(self.calculated_stats.kill_heal)
    end
end

function Player:isDead()
    return self.health <= 0
end

-- New unified equipment system
function Player:equipItem(item_id, item_type, level, rarity)
    -- Check if item is already equipped
    for i, item in ipairs(self.equipment) do
        if item.id == item_id then
            -- Upgrade existing item
            item.level = item.level + 1
            return true
        end
    end
    
    -- For weapons, replace existing weapon if one exists
    if item_type == "weapon" then
        for i, item in ipairs(self.equipment) do
            if item.type == "weapon" then
                -- Replace the weapon
                self.equipment[i] = {id = item_id, type = item_type, level = level, rarity = rarity}
                return true
            end
        end
    end
    
    -- Add new item if there's space (max 5 slots)
    if #self.equipment < 5 then
        table.insert(self.equipment, {id = item_id, type = item_type, level = level, rarity = rarity})
        return true
    end
    
    return false -- No space available
end

-- Legacy methods for backwards compatibility
function Player:equipWeapon(weapon_id, level, rarity)
    return self:equipItem(weapon_id, "weapon", level, rarity)
end

function Player:equipPassive(passive_id, level, rarity)
    return self:equipItem(passive_id, "passive", level, rarity)
end

function Player:useConsumable(consumable_id, level, rarity)
    local consumable_def = Items.getConsumable(consumable_id)
    if not consumable_def then return false end
    
    local rarity_mult = rarity.price_multiplier or 1.0
    local effect = consumable_def.effect(level, rarity_mult)
    
    -- Apply instant effects
    if effect.instant_heal then
        self:heal(effect.instant_heal)
    end
    
    -- Store timed effects
    if effect.next_attacks then
        effect.remaining_attacks = effect.next_attacks
    end
    
    if effect.next_enemy_attacks then
        effect.remaining_attacks = effect.next_enemy_attacks
    end
    
    -- Store effect (use consumable_id as key)
    self.active_effects[consumable_id] = effect
    
    -- Recalculate stats to apply consumable bonuses
    self:recalculateStats()
    
    return true
end

function Player:draw()
    -- Player sprite not drawn in portrait layout (UI only in footer)
    -- All player info shown in footer UI bars and text
end

return Player
