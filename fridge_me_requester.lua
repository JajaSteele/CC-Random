local function fill(x,y,x1,y1,bg,fg,char, target)
    local curr_term = term.current()
    term.redirect(target or curr_term)
    local old_bg = term.getBackgroundColor()
    local old_fg = term.getTextColor()
    local old_posx,old_posy = term.getCursorPos()
    if bg then
        term.setBackgroundColor(bg)
    end
    if fg then
        term.setTextColor(fg)
    end
    for i1=1, (x1-x)+1 do
        for i2=1, (y1-y)+1 do
            term.setCursorPos(x+i1-1,y+i2-1)
            term.write(char or " ")
        end
    end
    term.setTextColor(old_fg)
    term.setBackgroundColor(old_bg)
    term.setCursorPos(old_posx,old_posy)
    term.redirect(curr_term)
end

local function clamp(x,min,max) if x > max then return max elseif x < min then return min else return x end end

local function rect(x,y,x1,y1,bg,fg,char, target)
    local curr_term = term.current()
    term.redirect(target or curr_term)
    local old_bg = term.getBackgroundColor()
    local old_fg = term.getTextColor()
    local old_posx,old_posy = term.getCursorPos()
    if bg then
        term.setBackgroundColor(bg)
    end
    if fg then
        term.setTextColor(fg)
    end

    local sizeX=(x1-x)+1
    local sizeY=(y1-y)+1

    for i1=1, sizeX do
        for i2=1, sizeY do
            if i1 == 1 or i1 == sizeX or i2 == 1 or i2 == sizeY then
                term.setCursorPos(x+i1-1,y+i2-1)
                if char == "keep" then
                    term.write()
                else
                    term.write(char or " ")
                end
            end
        end
    end
    term.setTextColor(old_fg)
    term.setBackgroundColor(old_bg)
    term.setCursorPos(old_posx,old_posy)
    term.redirect(curr_term)
end

local function write(x,y,text,bg,fg,clearline, target)
    local curr_term = term.current()
    term.redirect(target or curr_term)
    local old_posx,old_posy = term.getCursorPos()
    local old_bg = term.getBackgroundColor()
    local old_fg = term.getTextColor()

    if bg then
        term.setBackgroundColor(bg)
    end
    if fg then
        term.setTextColor(fg)
    end

    if clearline then
        local w,h = term.getSize()
        fill(1,y, w,y, bg or old_bg, fg or old_fg, " ", target)
    end

    term.setCursorPos(x,y)
    term.write(text)

    local new_x, new_y = term.getCursorPos()

    term.setTextColor(old_fg)
    term.setBackgroundColor(old_bg)
    term.setCursorPos(old_posx,old_posy)
    term.redirect(curr_term)
    return new_x, new_y
end

local function writeWrap(x,y,text,bg,fg, min_x, max_x, target)
    local curr_term = term.current()
    term.redirect(target or curr_term)
    local old_posx,old_posy = term.getCursorPos()
    local old_bg = term.getBackgroundColor()
    local old_fg = term.getTextColor()

    

    if bg then
        term.setBackgroundColor(bg)
    end
    if fg then
        term.setTextColor(fg)
    end

    term.setCursorPos(x,y)

    local w,h = term.getSize()
    local init_x, init_y = term.getCursorPos()

    local min_x = min_x or x
    local max_x = max_x or w

    for word in text:gmatch("[^%s]+") do
        if #word < max_x-min_x then
            local curr_x, curr_y = term.getCursorPos()
            if curr_x+#word > max_x then
                term.setCursorPos(min_x, curr_y+1)
            end

            term.write(word)
        else
            for char in word:gmatch(".") do
                local curr_x, curr_y = term.getCursorPos()
                if curr_x+1 > max_x then
                    term.setCursorPos(min_x, curr_y+1)
                end
                term.write(char)
            end
        end
        term.write(" ")
    end
    

    local new_x, new_y = term.getCursorPos()

    term.setTextColor(old_fg)
    term.setBackgroundColor(old_bg)
    term.setCursorPos(old_posx,old_posy)
    term.redirect(curr_term)
    return new_x, new_y
end

local me = peripheral.find("me_bridge")
local speaker = peripheral.find("speaker")
local function play(name, vol, pitch)
    if speaker then
        speaker.playSound(name,vol,pitch)
    end
end

local search_params = {
    "#c:drinks",
    "#c:foods",
    "#origins:ignore_diet",
}

local function itemUniqueName(item_data)
    return item_data.name .. "_" .. (item_data.nbt or "noNBT")
end

local max_display_length = 0

local function getData()
    max_display_length = 0
    local data = {}
    for k, tag in pairs(search_params) do
        local new_data = me.getItems({name=tag})

        for k, item in pairs(new_data) do
            local normalized_name = itemUniqueName(item)
            item.filter = {
                name=item.name,
                nbt=item.nbt,
                components=item.components,
            }
            item.uuid = normalized_name
            item.isCrafting = me.isCrafting(item.filter)
            data[normalized_name] = item
        end

        local new_data2 = me.getCraftableItems({name=tag})

        for k, item in pairs(new_data2) do
            local normalized_name = itemUniqueName(item)
            item.filter = {
                name=item.name,
                nbt=item.nbt,
                components=item.components,
            }
            item.uuid = normalized_name
            item.isCrafting = me.isCrafting(item.filter)
            data[normalized_name] = item
        end
    end

    local data_sorted = {}
    for k,v in pairs(data) do
        data_sorted[#data_sorted+1] = v
        max_display_length = math.max(#(v.displayName:gsub("[^%w%-%s]", "")), max_display_length)
    end

    table.sort(data_sorted, function (a, b)
        return (a.displayName or a.name) < (b.displayName or b.name)
    end)

    return data, data_sorted
end

local items_map, items = getData()

local w, h = term.getSize()

local awaiting = {}

local threads = {}

local buttons = {}

local scroll = 0

threads[#threads+1] = function()
    local start_pos = 3
    local end_pos = h-1
    while true do
        os.pullEvent("jjs_drawgui")
        term.clear()
        fill(1,1, w,1, colors.lightGray)
        write(2,1, "Food Selector", colors.lightGray, colors.black)

        local index = 1
        local write_pos = start_pos
        while true do
            local item = items[index+scroll]
            if item then
                local color = ((write_pos%2==1) and colors.white) or colors.lightGray
                if awaiting[item.uuid] then
                    color = colors.orange
                elseif item.count == 0 then
                    color = colors.red
                end
                write(3, write_pos, item.displayName:gsub("[^%w%-%s]", ""), colors.black, color)
                local lw = write(3+max_display_length+2, write_pos, item.count, colors.black, color)
                if color == colors.orange and item.craftCount then
                    write(lw+2, write_pos, "x"..item.craftCount, colors.black, colors.purple)
                end

                buttons[write_pos] = function(btn)
                    --print(btn, item.name)
                    if item.count > 0 then
                        local stat, err = me.exportItem("@front", {name=item.name, nbt=item.nbt, count=1, components=item.components})
                        if not stat then
                            play("minecraft:block.note_block.basedrum")
                            --error(err)
                        else
                            item.count = item.count-1
                            os.queueEvent("jjs_drawgui")
                            play("minecraft:entity.player.levelup")
                        end
                    else
                        if not me.isCrafting(item.filter) then
                            local job = me.craftItem({name=item.name, count=1, nbt=item.nbt, components=item.components})
                            if job then
                                if not me.isCrafting(item.filter) then
                                    play("minecraft:block.note_block.basedrum")
                                else
                                    awaiting[job.getId()] = {
                                        item=item,
                                        job=job
                                    }
                                    awaiting[item.uuid] = {
                                        item=item,
                                        job=job
                                    }
                                    play("minecraft:ui.cartography_table.take_result")
                                    os.queueEvent("jjs_drawgui")
                                end
                            else
                                play("minecraft:block.note_block.basedrum")
                            end
                        end
                    end
                end

                write_pos = write_pos + 1
            end
            index = index + 1

            if write_pos > end_pos or index > #items then
                break
            end
        end
    end
end

threads[#threads+1] = function()
    while true do
        local _, btn, x, y = os.pullEvent("mouse_click")
        if buttons[y] then
            buttons[y](btn)
        end
    end
end

threads[#threads+1] = function()
    while true do
        local _, dir, x, y = os.pullEvent("mouse_scroll")
        local new_scroll = clamp(scroll+(dir*2), 0, #items)
        if new_scroll ~= scroll then
            scroll = new_scroll
            os.queueEvent("jjs_drawgui")
        end
    end
end

threads[#threads+1] = function()
    while true do
        local _, err, task, msg = os.pullEvent("ae_crafting")
        --print(msg)

        if awaiting[task] then
            local data = awaiting[task]
            if msg == "CRAFTING_STARTED" then
                local output = data.job.getFinalOutput()
                data.item.craftCount = output.count
                os.queueEvent("jjs_drawgui")
            end
            if data.job.isDone() then
                data.item.filter.count = 1
                local stat, err = me.exportItem("@front", {name=data.item.name, nbt=data.item.nbt, count=1, components=data.item.components})
                if not stat then
                    play("minecraft:block.note_block.basedrum")
                else
                    data.item.craftCount = data.item.craftCount-1
                    play("minecraft:entity.player.levelup")
                end

                awaiting[data.item.uuid] = nil
                data.item.count = data.item.count + data.item.craftCount
                awaiting[task] = nil
                data.item.craftCount = nil
                os.queueEvent("jjs_drawgui")
            elseif data.job.isCanceled() then
                awaiting[data.item.uuid] = nil
                awaiting[task] = nil
                os.queueEvent("jjs_drawgui")
                play("minecraft:block.note_block.basedrum")
            end
        end
    end
end


os.queueEvent("jjs_drawgui")
parallel.waitForAll(table.unpack(threads))