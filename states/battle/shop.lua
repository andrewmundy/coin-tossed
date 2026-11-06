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
        -- Check new unified equipment system
        for _, equipped_item in ipairs(game_data.player_equipment or {}) do
            if equipped_item.id == item.id then
                item.owned_level = equipped_item.level
                item.level = item.owned_level + 1 -- Upgrade level
                item.cost = Items.getCost(item.type, item.rarity, item.level)
                break
            end
        end
        -- Legacy support: check old system
        if item.owned_level == 0 then
            if item.type == "weapon" then
                if game_data.player_weapon and game_data.player_weapon.id == item.id then
                    item.owned_level = game_data.player_weapon.level
                    item.level = item.owned_level + 1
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
    end
    
    self.selected_index = nil
    self.hovered_index = nil
    self.hovered_sell_button = nil  -- Which sell button is being hovered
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
    
    -- Draw owned equipment (5 slots total)
    local owned_y = h - 190  -- Increased to accommodate taller slots
    love.graphics.setColor(DOS.BRIGHT_CYAN)
    love.graphics.setFont(Fonts.small)
    love.graphics.printf("YOUR EQUIPMENT (5 SLOTS)", 0, owned_y, w, "center")
    
    owned_y = owned_y + 25
    
    -- Display 5 equipment slots (taller to fit descriptions)
    local slot_width = 140
    local slot_height = 85  -- Increased height for descriptions
    local slot_spacing = 10
    local total_width = (slot_width * 5) + (slot_spacing * 4)
    local start_x = (w - total_width) / 2
    
    -- Store slot positions for click detection
    self.equipment_slots = {}
    
    for i = 1, 5 do
        local slot_x = start_x + (i - 1) * (slot_width + slot_spacing)
        local item = (self.game_data.player_equipment or {})[i]
        
        -- Store slot info
        self.equipment_slots[i] = {
            x = slot_x,
            y = owned_y,
            width = slot_width,
            height = slot_height,
            item = item
        }
        
        drawBox(slot_x, owned_y, slot_width, slot_height, DOS.DARK_GRAY, DOS.DARK_GRAY)
        
        if item then
            -- Get item definition based on type
            local item_def = nil
            if item.type == "weapon" then
                item_def = Items.getWeapon(item.id)
            elseif item.type == "passive" then
                item_def = Items.getPassive(item.id)
            end
            
            if item_def then
                -- Draw item name with rarity color
                love.graphics.setColor(item.rarity.color)
                love.graphics.setFont(Fonts.small)
                love.graphics.printf(item_def.name, slot_x + 5, owned_y + 5, slot_width - 10, "left")
                
                -- Draw level
                love.graphics.setColor(DOS.WHITE)
                love.graphics.printf("Lv." .. item.level, slot_x + 5, owned_y + 20, slot_width - 10, "left")
                
                -- Draw description (always visible)
                love.graphics.setColor(DOS.LIGHT_GRAY)
                love.graphics.setFont(Fonts.small)
                love.graphics.printf(item_def.description or "", slot_x + 5, owned_y + 35, slot_width - 10, "left")
                
                -- Draw sell button (X in top-right corner)
                local sell_btn_size = 20
                local sell_btn_x = slot_x + slot_width - sell_btn_size - 3
                local sell_btn_y = owned_y + 3
                
                -- Store sell button position
                self.equipment_slots[i].sell_button = {
                    x = sell_btn_x,
                    y = sell_btn_y,
                    size = sell_btn_size
                }
                
                -- Highlight if hovered
                local is_hovered = (self.hovered_sell_button == i)
                local btn_bg = is_hovered and DOS.RED or DOS.DARK_GRAY
                drawBox(sell_btn_x, sell_btn_y, sell_btn_size, sell_btn_size, btn_bg, DOS.RED)
                
                -- Draw X
                love.graphics.setColor(DOS.WHITE)
                love.graphics.setFont(Fonts.small)
                love.graphics.printf("X", sell_btn_x, sell_btn_y + 2, sell_btn_size, "center")
                
                -- Show sell value when hovering X
                if is_hovered then
                    local sell_value = math.floor(Items.getCost(item.type, item.rarity, item.level) * 0.5)
                    love.graphics.setColor(DOS.YELLOW)
                    love.graphics.printf("SELL: $" .. sell_value, slot_x + 5, owned_y + 68, slot_width - 10, "left")
                end
            end
        else
            love.graphics.setColor(DOS.LIGHT_GRAY)
            love.graphics.setFont(Fonts.small)
            love.graphics.printf("[ EMPTY ]", slot_x + 5, owned_y + 35, slot_width - 10, "center")
        end
    end
    
    love.graphics.setColor(1, 1, 1, 1)
end

function Shop:mousemoved(x, y)
    local w, h = love.graphics.getDimensions()
    
    -- Check equipment sell button hover
    self.hovered_sell_button = nil
    if self.equipment_slots then
        for i, slot in ipairs(self.equipment_slots) do
            if slot.item and slot.sell_button then
                local btn = slot.sell_button
                if x >= btn.x and x <= btn.x + btn.size and
                   y >= btn.y and y <= btn.y + btn.size then
                    self.hovered_sell_button = i
                    break
                end
            end
        end
    end
    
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
    
    if button ~= 1 then return end
    
    -- Check equipment sell buttons
    if self.equipment_slots then
        for i, slot in ipairs(self.equipment_slots) do
            if slot.item and slot.sell_button then
                local btn = slot.sell_button
                if x >= btn.x and x <= btn.x + btn.size and
                   y >= btn.y and y <= btn.y + btn.size then
                    self:sellEquipment(i)
                    return
                end
            end
        end
    end
    
    -- Check close button
    local close_button_size = 40
    local close_button_x = w - close_button_size - 10
    local close_button_y = 10
    
    if x >= close_button_x and x <= close_button_x + close_button_size and
       y >= close_button_y and y <= close_button_y + close_button_size then
        self:closeShop()
        return
    end
    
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
    
    -- Apply item (unified equipment system)
    if item.type == "weapon" or item.type == "passive" then
        -- Initialize equipment array if needed
        if not self.game_data.player_equipment then
            self.game_data.player_equipment = {}
            print("Shop: Initialized empty player_equipment array")
        end
        
        print(string.format("Shop: Purchasing %s (%s, level %d)", item.id, item.type, item.level))
        
        -- Check if already equipped
        local found = false
        for i, equipped in ipairs(self.game_data.player_equipment) do
            if equipped.id == item.id then
                -- Upgrade existing item
                equipped.level = equipped.level + 1
                found = true
                print(string.format("Shop: Upgraded %s to level %d", item.id, equipped.level))
                break
            end
        end
        
        if not found then
            -- For weapons, replace existing weapon if one exists
            if item.type == "weapon" then
                for i, equipped in ipairs(self.game_data.player_equipment) do
                    if equipped.type == "weapon" then
                        -- Replace the weapon
                        self.game_data.player_equipment[i] = {
                            id = item.id,
                            type = item.type,
                            level = item.level,
                            rarity = item.rarity
                        }
                        found = true
                        break
                    end
                end
            end
            
            -- If not found/replaced, add as new item
            if not found then
                if #self.game_data.player_equipment < 5 then
                    table.insert(self.game_data.player_equipment, {
                        id = item.id,
                        type = item.type,
                        level = item.level,
                        rarity = item.rarity
                    })
                    print(string.format("Shop: Added new %s to equipment (slot %d)", item.id, #self.game_data.player_equipment))
                else
                    -- Refund if no room
                    self.game_data.souls = self.game_data.souls + item.cost
                    print("Shop: No room for item, refunded")
                    return
                end
            end
        end
        
        -- Debug: Print current equipment
        print(string.format("Shop: Total equipment slots: %d/5", #self.game_data.player_equipment))
        for i, eq in ipairs(self.game_data.player_equipment) do
            print(string.format("  Slot %d: %s (%s, level %d)", i, eq.id, eq.type, eq.level))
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

function Shop:sellEquipment(slot_index)
    local item = self.game_data.player_equipment[slot_index]
    if not item then return end
    
    -- Calculate sell value (50% of purchase price)
    local sell_value = math.floor(Items.getCost(item.type, item.rarity, item.level) * 0.5)
    
    -- Add souls
    self.game_data.souls = self.game_data.souls + sell_value
    
    -- Get item name for logging
    local item_def = nil
    if item.type == "weapon" then
        item_def = Items.getWeapon(item.id)
    elseif item.type == "passive" then
        item_def = Items.getPassive(item.id)
    end
    local item_name = item_def and item_def.name or item.id
    
    print(string.format("Shop: Sold %s (level %d) for %d souls", item_name, item.level, sell_value))
    
    -- Remove from equipment
    table.remove(self.game_data.player_equipment, slot_index)
    
    print(string.format("Shop: Equipment slots now: %d/5", #self.game_data.player_equipment))
end

function Shop:closeShop()
    local Gamestate = require("utils.gamestate")
    local Playing = require("states.battle.playing")
    
    -- Ensure next enemy will spawn when returning to battle
    -- Switch to a new Playing state instance with updated game data
    Gamestate.switch(Playing, self, self.game_data)
end

return Shop

