-- Battle Mode Item System
-- Defines weapons, passives, and consumables with rarity

local Items = {}

-- Rarity definitions
Items.RARITY = {
    COMMON = { name = "COMMON", color = DOS.LIGHT_GRAY, price_multiplier = 1.0 },
    UNCOMMON = { name = "UNCOMMON", color = DOS.BRIGHT_BLUE, price_multiplier = 2.0 },
    RARE = { name = "RARE", color = DOS.MAGENTA, price_multiplier = 4.0 },
    LEGENDARY = { name = "LEGENDARY", color = DOS.YELLOW, price_multiplier = 8.0 },
    EPIC = { name = "EPIC", color = DOS.BRIGHT_RED, price_multiplier = 16.0 }
}

-- Base prices
Items.BASE_PRICES = {
    weapon = 100,
    passive = 80,
    consumable = 50
}

-- Weapon definitions
Items.WEAPONS = {
    knife = {
        name = "Knife",
        description = "Fast attacks, low damage",
        type = "weapon",
        damage_type = "physical",
        attack_speed = "fast", -- 0.5s between attacks
        base_damage = 5,
        rarity = Items.RARITY.COMMON,
        image = "knife"
    },
    sword = {
        name = "Sword",
        description = "Balanced speed and damage",
        type = "weapon",
        damage_type = "physical",
        attack_speed = "medium", -- 1.0s between attacks
        base_damage = 10,
        rarity = Items.RARITY.COMMON,
        image = "sword"
    },
    axe = {
        name = "Axe",
        description = "Slow but powerful strikes",
        type = "weapon",
        damage_type = "physical",
        attack_speed = "slow", -- 1.5s between attacks
        base_damage = 15,
        rarity = Items.RARITY.COMMON,
        image = "heavy_sword"
    }
}

-- Passive definitions (redesigned for real-time combat)
Items.PASSIVES = {
    armor = {
        name = "Armor",
        description = "Increases max health",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                health_bonus = 25 * level * rarity_mult -- 25 HP per level
            }
        end
    },
    gauntlets = {
        name = "Gauntlets",
        description = "Increases attack speed and damage",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                attack_speed_bonus = 0.12 * level * rarity_mult, -- 12% faster cooldown
                attack_damage_bonus = 0.18 * level * rarity_mult -- 18% more damage
            }
        end
    },
    bracers = {
        name = "Bracers",
        description = "Increases critical hit chance and damage",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                attack_damage_bonus = 0.15 * level * rarity_mult, -- 15% more damage
                critical_hit_chance = 0.12 * level * rarity_mult  -- 12% crit chance
            }
        end
    },
    belt = {
        name = "Belt",
        description = "Increases max health and souls earned",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                health_bonus = 20 * level * rarity_mult,     -- 20 HP per level
                max_souls_bonus = 0.20 * level * rarity_mult -- 20% per level
            }
        end
    },
    amulet = {
        name = "Amulet",
        description = "Lifesteal on hit and heal on kill",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                lifesteal = 0.08 * level * rarity_mult,  -- 8% lifesteal per level
                kill_heal = 15 * level * rarity_mult     -- 15 HP on kill per level
            }
        end
    },
    ring = {
        name = "Ring",
        description = "Slows enemy attacks and reduces damage taken",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                enemy_attack_slow = 0.10 * level * rarity_mult, -- 10% slower per level
                damage_reduction = 0.08 * level * rarity_mult   -- 8% less damage taken
            }
        end
    },
    boots = {
        name = "Boots",
        description = "Faster attack cooldown",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                attack_speed_bonus = 0.15 * level * rarity_mult -- 15% faster cooldown
            }
        end
    },
    cloak = {
        name = "Cloak",
        description = "Chance to dodge attacks and reduce damage",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                dodge_chance = 0.08 * level * rarity_mult,     -- 8% dodge chance
                damage_reduction = 0.10 * level * rarity_mult  -- 10% damage reduction
            }
        end
    },
    necklace = {
        name = "Necklace",
        description = "Increases special attack zone size",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                special_zone_bonus = 0.10 * level * rarity_mult -- 10% larger special zone
            }
        end
    },
    gloves = {
        name = "Gloves",
        description = "Increases heavy attack zone size and damage",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                heavy_zone_bonus = 0.12 * level * rarity_mult,  -- 12% larger heavy zone
                attack_damage_bonus = 0.10 * level * rarity_mult -- 10% more damage
            }
        end
    },
    helmet = {
        name = "Helmet",
        description = "Reduces critical damage taken",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                health_bonus = 15 * level * rarity_mult,              -- 15 HP per level
                critical_damage_reduction = 0.20 * level * rarity_mult -- 20% crit reduction
            }
        end
    },
    cape = {
        name = "Cape",
        description = "Health regeneration over time",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                health_regen = 2 * level * rarity_mult -- 2 HP/sec per level
            }
        end
    },
    shield = {
        name = "Shield",
        description = "Massive damage reduction",
        type = "passive",
        effect = function(level, rarity_mult)
            return {
                damage_reduction = 0.15 * level * rarity_mult, -- 15% damage reduction
                health_bonus = 20 * level * rarity_mult        -- 20 HP bonus
            }
        end
    }
}

-- Consumable definitions
Items.CONSUMABLES = {
    health_potion = {
        name = "Health Potion",
        description = "Restores health (reusable)",
        type = "consumable",
        reusable = true, -- This potion is always equipped and reusable
        is_starter = true, -- Given to player at start
        effect = function(level, rarity_mult)
            local Config = require("config")
            local base_heal = Config.HEALTH_POTION.heal_amount_base
            local per_level = Config.HEALTH_POTION.heal_amount_per_level
            return {
                instant_heal = (base_heal + (level - 1) * per_level) * rarity_mult
            }
        end,
        get_cooldown = function(level)
            local Config = require("config")
            local base_cd = Config.HEALTH_POTION.base_cooldown
            local reduction = Config.HEALTH_POTION.cooldown_reduction_per_level
            return math.max(3.0, base_cd - (level - 1) * reduction) -- Minimum 3 second cooldown
        end
    },
    damage_potion = {
        name = "Damage Potion",
        description = "Next 3 attacks deal increased damage",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                next_attacks = 3,
                damage_multiplier = 1.5 * level * rarity_mult
            }
        end
    },
    speed_potion = {
        name = "Speed Potion",
        description = "Next 5 attacks are faster",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                next_attacks = 5,
                speed_multiplier = 1.5 * level * rarity_mult
            }
        end
    },
    defense_potion = {
        name = "Defense Potion",
        description = "Next 3 enemy attacks deal reduced damage",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                next_enemy_attacks = 3,
                damage_reduction = 0.30 * level * rarity_mult
            }
        end
    },
    parry_potion = {
        name = "Parry Potion",
        description = "Parry window increased for next 3 enemy attacks",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                next_enemy_attacks = 3,
                parry_window_bonus = 0.20 * level * rarity_mult
            }
        end
    },
    soul_potion = {
        name = "Soul Potion",
        description = "Gain bonus souls after battle",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                souls_bonus = 0.50 * level * rarity_mult -- 50% bonus souls
            }
        end
    },
    berserker_potion = {
        name = "Berserker Potion",
        description = "Attack speed and damage increased, but take more damage for next 5 attacks",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                next_attacks = 5,
                speed_multiplier = 1.5 * level * rarity_mult,
                damage_multiplier = 1.5 * level * rarity_mult,
                damage_taken_multiplier = 1.5 * level * rarity_mult
            }
        end
    },
    fortitude_potion = {
        name = "Fortitude Potion",
        description = "All defense windows increased for next 3 enemy attacks",
        type = "consumable",
        effect = function(level, rarity_mult)
            return {
                next_enemy_attacks = 3,
                all_defense_window_bonus = 0.15 * level * rarity_mult
            }
        end
    }
}

-- Get item cost based on rarity and level
function Items.getCost(item_type, rarity, level)
    local base_price = Items.BASE_PRICES[item_type] or 100
    local rarity_mult = rarity.price_multiplier or 1.0
    local level_mult = 1.0 + (level - 1) * 0.5 -- Each level adds 50% cost
    return math.floor(base_price * rarity_mult * level_mult)
end

-- Get random rarity based on boss level
function Items.getRandomRarity(boss_level)
    local rand = love.math.random()

    if boss_level == 1 then
        return Items.RARITY.COMMON
    elseif boss_level == 2 then
        if rand < 0.5 then
            return Items.RARITY.COMMON
        else
            return Items.RARITY.UNCOMMON
        end
    elseif boss_level == 3 then
        if rand < 0.5 then
            return Items.RARITY.UNCOMMON
        else
            return Items.RARITY.RARE
        end
    elseif boss_level == 4 then
        if rand < 0.33 then
            return Items.RARITY.UNCOMMON
        elseif rand < 0.66 then
            return Items.RARITY.RARE
        else
            return Items.RARITY.LEGENDARY
        end
    else -- boss_level >= 5
        if rand < 0.25 then
            return Items.RARITY.RARE
        elseif rand < 0.50 then
            return Items.RARITY.LEGENDARY
        elseif rand < 0.75 then
            return Items.RARITY.EPIC
        else
            return Items.RARITY.LEGENDARY
        end
    end
end

-- Generate shop items
function Items.generateShopItems(boss_level, count)
    local items = {}
    local used_ids = {}

    for i = 1, count do
        local item_type_rand = love.math.random()
        local item_type, item_pool

        if item_type_rand < 0.4 then
            -- 40% chance for weapon
            item_type = "weapon"
            item_pool = Items.WEAPONS
        elseif item_type_rand < 0.8 then
            -- 40% chance for passive
            item_type = "passive"
            item_pool = Items.PASSIVES
        else
            -- 20% chance for consumable
            item_type = "consumable"
            item_pool = Items.CONSUMABLES
        end

        -- Get random item from pool
        local pool_keys = {}
        for k, _ in pairs(item_pool) do
            table.insert(pool_keys, k)
        end

        local item_id = pool_keys[love.math.random(#pool_keys)]
        local rarity = Items.getRandomRarity(boss_level)
        local level = 1

        -- Check if player already owns this item (for upgrade)
        -- This will be handled in the shop state

        table.insert(items, {
            id = item_id,
            type = item_type,
            rarity = rarity,
            level = level
        })
    end

    return items
end

-- Get item definition
function Items.getWeapon(id)
    return Items.WEAPONS[id]
end

function Items.getPassive(id)
    return Items.PASSIVES[id]
end

function Items.getConsumable(id)
    return Items.CONSUMABLES[id]
end

-- Get attack speed in seconds
function Items.getAttackSpeed(weapon_id)
    local weapon = Items.getWeapon(weapon_id)
    if not weapon then return 1.0 end

    if weapon.attack_speed == "fast" then
        return 0.5
    elseif weapon.attack_speed == "medium" then
        return 1.0
    elseif weapon.attack_speed == "slow" then
        return 1.5
    end
    return 1.0
end

return Items
