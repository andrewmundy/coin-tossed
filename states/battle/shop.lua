-- Shop state for Battle Mode
local Shop = {}
local Items = require("systems.battle.items")

function Shop:enter(previous_state, game_data)
    self.game_data = game_data
    self.previous_state = previous_state
    
    -- Generate shop items (5 items)
    self.shop_items = Items.generateShopItems(game_data.boss_level or 1, 5)
    
    -- Convert to display format
    for _, item in ipairs(self.shop_items) do
        item.display_name = ""
        item.description = ""
        item.cost = 0
        
        if item.type == "weapon" then
            local weapon_def = Items.getWeapon(item.id)
            if weapon_def then
                item.display_name = weapon_def.name
                item.description = weapon_def.description or ""
                item.cost = Items.getCost("weapon", item.rarity, item.level)
            end
        elseif item.type == "passive" then
            local passive_def = Items.getPassive(item.id)
            if passive_def then
                item.display_name = passive_def.name
                item.description = passive_def.description or ""
                item.cost = Items.getCost("passive", item.rarity, item.level)
            end
        elseif item.type == "consumable" then
            local consumable_def = Items.getConsumable(item.id)
            if consumable_def then
                item.display_name = consumable_def.name
                item.description = consumable_def.description or ""
                item.cost = Items.getCost("consumable", item.rarity, item.level)
            end
        end
        
        -- Check if player owns this item (for upgrade)
        item.owned_level = 0
        if item.type == "weapon" then
            if game_data.player_weapon and game_data.player_weapon.id == item.id then
                item.owned_level = game_data.player_weapon.level
                item.level = item.owned_level + 1 -- Upgrade level
                item.cost = Items.getCost("weapon", item.rarity, item.level)
            end
        elseif item.type == "passive" then
            for _, passive in ipairs(game_data.player_passives or {}) do
                if passive.id == item.id then
                    item.owned_level = passive.level
                    item.level = item.owned_level + 1
                    item.cost = Items.getCost("passive", item.rarity, item.level)
                    break
                end
            end
        end
    end
    
    self.selected_index = nil
    self.hovered_index = nil
end

function Shop:update(dt)
    -- Nothing to update
end

function Shop:draw()
    local w, h = love.graphics.getDimensions()
    
    -- Helper function for DOS-style boxes
    local function drawBox(x, y, width, height, bg_color, border_color)
        love.graphics.setColor(bg_color)
        love.graphics.rectangle("fill", x, y, width, height)
        love.graphics.setColor(border_color or DOS.LIGHT_GRAY)
        love.graphics.setLineWidth(1)
        love.graphics.rectangle("line", x, y, width, height)
    end
    
    -- Background
    love.graphics.setColor(DOS.BLACK)
    love.graphics.rectangle("fill", 0, 0, w, h)
    
    -- Header
    drawBox(0, 0, w, 60, DOS.BLUE, DOS.BLUE)
    love.graphics.setColor(DOS.BRIGHT_GREEN)
    love.graphics.setFont(Fonts.xlarge)
    love.graphics.printf(math.floor(self.game_data.souls) .. " SOULS", 0, 15, w, "center")
    
    -- Close button
    local close_button_size = 40
    local close_button_x = w - close_button_size - 10
    local close_button_y = 10
    drawBox(close_button_x, close_button_y, close_button_size, close_button_size, DOS.RED, DOS.RED)
    love.graphics.setColor(DOS.WHITE)
    love.graphics.setFont(Fonts.xlarge)
    love.graphics.printf("X", close_button_x, close_button_y + 5, close_button_size, "center")
    
    -- Title
    love.graphics.setColor(DOS.BRIGHT_CYAN)
    love.graphics.setFont(Fonts.medium)
    love.graphics.printf("BATTLE SHOP", 0, 80, w, "center")
    
    -- Draw shop items (smaller size)
    local item_width = 140
    local item_height = 200
    local item_spacing = 15
    local total_width = (#self.shop_items * item_width) + ((#self.shop_items - 1) * item_spacing)
    local start_x = (w - total_width) / 2
    local start_y = 120
    
    for i, item in ipairs(self.shop_items) do
        local item_x = start_x + (i - 1) * (item_width + item_spacing)
        local item_y = start_y
        
        -- Hover effect
        if self.hovered_index == i then
            item_y = item_y - 10
        end
        
        local can_afford = self.game_data.souls >= item.cost
        local bg_color = can_afford and item.rarity.color or DOS.DARK_GRAY
        local border_color = can_afford and item.rarity.color or DOS.RED
        
        -- Draw item box
        drawBox(item_x, item_y, item_width, item_height, bg_color, border_color)
        
        -- Item name
        love.graphics.setColor(can_afford and DOS.BLACK or DOS.LIGHT_GRAY)
        love.graphics.setFont(Fonts.small)
        love.graphics.printf(item.display_name, item_x + 5, item_y + 5, item_width - 10, "center")
        
        -- Item type
        love.graphics.setFont(Fonts.small)
        love.graphics.printf(item.type:upper(), item_x + 5, item_y + 20, item_width - 10, "center")
        
        -- Rarity
        love.graphics.setColor(item.rarity.color)
        love.graphics.setFont(Fonts.small)
        love.graphics.printf(item.rarity.name, item_x + 5, item_y + 32, item_width - 10, "center")
        
        -- Level/Upgrade indicator
        love.graphics.setColor(can_afford and DOS.BLACK or DOS.LIGHT_GRAY)
        love.graphics.setFont(Fonts.small)
        if item.owned_level > 0 then
            love.graphics.printf("Lv." .. item.owned_level .. " -> Lv." .. item.level, 
                item_x + 5, item_y + 44, item_width - 10, "center")
        else
            love.graphics.printf("Lv." .. item.level, item_x + 5, item_y + 44, item_width - 10, "center")
        end
        
        -- Description (wrapped text)
        love.graphics.setColor(can_afford and DOS.BLACK or DOS.LIGHT_GRAY)
        love.graphics.setFont(Fonts.small)
        local desc_y = item_y + 58
        local desc_lines = {}
        local desc_text = item.description or ""
        -- Simple word wrap for description
        local words = {}
        for word in desc_text:gmatch("%S+") do
            table.insert(words, word)
        end
        local line = ""
        for _, word in ipairs(words) do
            local test_line = line == "" and word or line .. " " .. word
            if Fonts.small:getWidth(test_line) <= item_width - 10 then
                line = test_line
            else
                if line ~= "" then
                    table.insert(desc_lines, line)
                end
                line = word
            end
        end
        if line ~= "" then
            table.insert(desc_lines, line)
        end
        -- Draw description lines (max 4 lines)
        for i, desc_line in ipairs(desc_lines) do
            if i <= 4 then
                love.graphics.printf(desc_line, item_x + 5, desc_y + (i - 1) * 10, item_width - 10, "center")
            end
        end
        
        -- Cost
        love.graphics.setColor(can_afford and DOS.BLACK or DOS.BRIGHT_RED)
        love.graphics.setFont(Fonts.medium)
        love.graphics.printf(item.cost, item_x + 5, item_y + item_height - 25, item_width - 10, "center")
        
        -- Selection prompt
        if self.hovered_index == i then
            love.graphics.setColor(can_afford and DOS.BLACK or DOS.LIGHT_GRAY)
            love.graphics.setFont(Fonts.small)
            if can_afford then
                love.graphics.printf("[CLICK]", item_x + 5, item_y + item_height - 10, item_width - 10, "center")
            else
                love.graphics.printf("[CAN'T]", item_x + 5, item_y + item_height - 10, item_width - 10, "center")
            end
        end
    end
    
    -- Draw owned equipment (smaller)
    local owned_y = h - 150
    love.graphics.setColor(DOS.BRIGHT_CYAN)
    love.graphics.setFont(Fonts.small)
    love.graphics.printf("YOUR EQUIPMENT", 0, owned_y, w, "center")
    
    owned_y = owned_y + 25
    
    -- Weapon
    if self.game_data.player_weapon then
        local weapon_def = Items.getWeapon(self.game_data.player_weapon.id)
        if weapon_def then
            drawBox(20, owned_y, 150, 45, DOS.DARK_GRAY, DOS.DARK_GRAY)
            love.graphics.setColor(DOS.WHITE)
            love.graphics.setFont(Fonts.small)
            love.graphics.printf("Weapon: " .. weapon_def.name, 25, owned_y + 5, 140, "left")
            love.graphics.printf("Level: " .. self.game_data.player_weapon.level, 25, owned_y + 20, 140, "left")
        end
    else
        drawBox(20, owned_y, 150, 45, DOS.DARK_GRAY, DOS.DARK_GRAY)
        love.graphics.setColor(DOS.LIGHT_GRAY)
        love.graphics.setFont(Fonts.small)
        love.graphics.printf("[ NO WEAPON ]", 25, owned_y + 15, 140, "center")
    end
    
    -- Passives (max 3)
    local passive_x = 180
    for i = 1, 3 do
        local passive = self.game_data.player_passives[i]
        if passive then
            local passive_def = Items.getPassive(passive.id)
            if passive_def then
                drawBox(passive_x, owned_y, 140, 45, DOS.DARK_GRAY, DOS.DARK_GRAY)
                love.graphics.setColor(DOS.WHITE)
                love.graphics.setFont(Fonts.small)
                love.graphics.printf(passive_def.name, passive_x + 5, owned_y + 5, 130, "left")
                love.graphics.printf("Lv." .. passive.level, passive_x + 5, owned_y + 20, 130, "left")
            end
        else
            drawBox(passive_x, owned_y, 140, 45, DOS.DARK_GRAY, DOS.DARK_GRAY)
            love.graphics.setColor(DOS.LIGHT_GRAY)
            love.graphics.setFont(Fonts.small)
            love.graphics.printf("[ EMPTY ]", passive_x + 5, owned_y + 15, 130, "center")
        end
        passive_x = passive_x + 150
    end
    
    love.graphics.setColor(1, 1, 1, 1)
end

function Shop:mousemoved(x, y)
    local w, h = love.graphics.getDimensions()
    local item_width = 140
    local item_height = 200
    local item_spacing = 15
    local total_width = (#self.shop_items * item_width) + ((#self.shop_items - 1) * item_spacing)
    local start_x = (w - total_width) / 2
    local start_y = 120
    
    self.hovered_index = nil
    
    for i, item in ipairs(self.shop_items) do
        local item_x = start_x + (i - 1) * (item_width + item_spacing)
        local item_y = start_y
        
        if x >= item_x and x <= item_x + item_width and
           y >= item_y and y <= item_y + item_height then
            self.hovered_index = i
            break
        end
    end
end

function Shop:mousepressed(x, y, button)
    local w, h = love.graphics.getDimensions()
    
    -- Check close button
    local close_button_size = 40
    local close_button_x = w - close_button_size - 10
    local close_button_y = 10
    
    if button == 1 and x >= close_button_x and x <= close_button_x + close_button_size and
       y >= close_button_y and y <= close_button_y + close_button_size then
        self:closeShop()
        return
    end
    
    if button ~= 1 then return end
    
    -- Check item selection
    local item_width = 140
    local item_height = 200
    local item_spacing = 15
    local total_width = (#self.shop_items * item_width) + ((#self.shop_items - 1) * item_spacing)
    local start_x = (w - total_width) / 2
    local start_y = 120
    
    for i, item in ipairs(self.shop_items) do
        local item_x = start_x + (i - 1) * (item_width + item_spacing)
        local item_y = start_y
        
        if x >= item_x and x <= item_x + item_width and
           y >= item_y and y <= item_y + item_height then
            self:selectItem(item)
            return
        end
    end
end

function Shop:keypressed(key)
    if key == "escape" then
        self:closeShop()
    end
end

function Shop:selectItem(item)
    -- Check if can afford
    if self.game_data.souls < item.cost then
        return
    end
    
    -- Deduct cost
    local souls_before = self.game_data.souls
    self.game_data.souls = self.game_data.souls - item.cost
    print(string.format("Shop: Purchased %s for %d souls (before: %d, after: %d)", 
        item.display_name, item.cost, souls_before, self.game_data.souls))
    
    -- Apply item
    if item.type == "weapon" then
        self.game_data.player_weapon = {
            id = item.id,
            level = item.level,
            rarity = item.rarity
        }
    elseif item.type == "passive" then
        -- Check if already equipped
        local found = false
        for i, passive in ipairs(self.game_data.player_passives) do
            if passive.id == item.id then
                -- Upgrade
                passive.level = passive.level + 1
                found = true
                break
            end
        end
        
        if not found then
            -- Add new passive (max 3)
            if #self.game_data.player_passives < 3 then
                table.insert(self.game_data.player_passives, {
                    id = item.id,
                    level = item.level,
                    rarity = item.rarity
                })
            else
                -- Refund if no room
                self.game_data.souls = self.game_data.souls + item.cost
                return
            end
        end
    elseif item.type == "consumable" then
        -- Add consumable to inventory (will be used when returning to battle)
        if not self.game_data.player_consumables then
            self.game_data.player_consumables = {}
        end
        table.insert(self.game_data.player_consumables, {
            id = item.id,
            level = item.level,
            rarity = item.rarity
        })
    end
    
    -- Remove item from shop (or update if upgrade)
    if item.type == "weapon" or item.type == "passive" then
        -- Keep in shop but update level
        item.owned_level = item.level
        item.level = item.level + 1
        item.cost = Items.getCost(item.type, item.rarity, item.level)
    else
        -- Remove consumable from shop
        for i, shop_item in ipairs(self.shop_items) do
            if shop_item == item then
                table.remove(self.shop_items, i)
                break
            end
        end
    end
end

function Shop:closeShop()
    local Gamestate = require("utils.gamestate")
    local Playing = require("states.battle.playing")
    
    -- Ensure next enemy will spawn when returning to battle
    -- Switch to a new Playing state instance with updated game data
    Gamestate.switch(Playing, self, self.game_data)
end

return Shop

