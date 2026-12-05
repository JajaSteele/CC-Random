local spatial = peripheral.find("ae2:spatial_io_port")
local quantum = peripheral.find("quantumEntangloporter")

local relay = peripheral.find("redstone_relay")

local modem

for k,v in pairs({peripheral.find("modem")}) do
    if v.isWireless() then
        modem = v
    end
end

local mon = peripheral.find("monitor")

local speaker = peripheral.find("speaker")
local function play(name, vol, pitch)
    if speaker then
        speaker.playSound(name,vol,pitch)
    end
end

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

local function write(x,y,text,bg,fg,clearline, target, align)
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

    if align then
        if align == "l" then
            term.setCursorPos(x,y)
        elseif align == "c" then
            term.setCursorPos(x-math.floor(#text/2), y)
        elseif align == "r" then
            term.setCursorPos(x-#text+1, y)
        end
    else
        term.setCursorPos(x,y)
    end

    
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

local save_data = {}
if fs.exists("/.stn_data.txt") then
    local save_io = io.open("/.stn_data.txt", "r")
    if save_io then
        save_data = textutils.unserialise(save_io:read("*a"))
        save_io:close()
    else
        error("Unable to open '/.stn_data.txt'")
    end
end

local function writeSave()
    local save_io = io.open("/.stn_data.txt", "w")
    if save_io then
        save_io:write(textutils.serialise(save_data))
        save_io:close()
    else
        error("Unable to open '/.stn_data.txt'")
    end
end

local monitor_mode = false
local old_print = print
local function print(...)
    if monitor_mode then
        term.redirect(term.native())
    end
    old_print(...)
    if monitor_mode then
        term.redirect(mon)
    end
end

if mon then
    monitor_mode = true
    mon.setTextScale(0.5)
    term.redirect(mon)
end

local w, h = term.getSize()
print("Size:")
print(w,h)

local threads = {}
local buttons = {}

local function addButton(x,y, x2,y2, func)
    buttons[#buttons+1] = {
        x=x,y=y,x2=x2,y2=y2,
        func=func
    }
end

local function drawKeypad(x,y, typefunc, finalfunc)
    write(x, y, "1 2 3")
    write(x, y+1, "4 5 6")
    write(x, y+2, "7 8 9")
    write(x, y+3, "\x1b 0 \x10")

    addButton(x,y,x,y, function()
        typefunc("1")
    end)
    addButton(x+2,y,x+2,y, function()
        typefunc("2")
    end)
    addButton(x+4,y,x+4,y, function()
        typefunc("3")
    end)

    addButton(x,y+1,x,y+1, function()
        typefunc("4")
    end)
    addButton(x+2,y+1,x+2,y+1, function()
        typefunc("5")
    end)
    addButton(x+4,y+1,x+4,y+1, function()
        typefunc("6")
    end)

    addButton(x,y+2,x,y+2, function()
        typefunc("7")
    end)
    addButton(x+2,y+2,x+2,y+2, function()
        typefunc("8")
    end)
    addButton(x+4,y+2,x+4,y+2, function()
        typefunc("9")
    end)

    addButton(x,y+3,x,y+3, function()
        typefunc("<")
    end)
    addButton(x+2,y+3,x+2,y+3, function()
        typefunc("0")
    end)
    addButton(x+4,y+3,x+4,y+3, function()
        if finalfunc then
            finalfunc()
        end
    end)
end

local keyboard_upper = false

local function drawKeyboard(base_x, base_y, typefunc, finalfunc)
    local x = base_x
    local y = base_y

    local start
    local ending

    if keyboard_upper then
        start = 65
        ending = 90
    else
        start = 97
        ending = 122
    end

    for i1=start, ending do
        write(x,y, string.char(i1), colors.black, colors.orange)
        addButton(x,y,x,y, function()
            typefunc(string.char(i1))
        end)
        x = x + 2
        if x >= base_x+11 then
            x = base_x
            y = y + 1
        end
    end
    local lw

    if keyboard_upper then
        lw = write(base_x+4,base_y+4, "-", colors.black, colors.yellow)
        addButton(base_x+4,base_y+4, base_x+4, base_y+4, function()
            typefunc("-")
        end)
    else
        lw = write(base_x+4,base_y+4, "\x7F", colors.black, colors.yellow)
        addButton(base_x+4,base_y+4, base_x+4, base_y+4, function()
            typefunc(" ")
        end)
    end

    write(lw+1,base_y+4, "\x18", colors.black, (keyboard_upper and colors.lightBlue) or colors.blue)
    addButton(lw+1, base_y+4, lw+1, base_y+4, function()
        keyboard_upper = not keyboard_upper
        os.queueEvent("jjs_drawgui")
    end)
    write(lw+3,base_y+4, "\x1B", colors.black, colors.red)
    addButton(lw+3, base_y+4, lw+3, base_y+4, function()
        typefunc("<")
    end)
    write(lw+5,base_y+4, "\x10", colors.black, colors.green)
    addButton(lw+5, base_y+4, lw+5, base_y+4, function()
        if finalfunc then
            finalfunc()
        end
    end)
end

local awaiting_pongs = false
local transporters = {}

local status = "splash"
if not save_data.network then
    status = "config_id"
elseif not save_data.name then
    status = "config_name"
end

local delayed_events = {}
local function addEvent(delay, func)
    delayed_events[#delayed_events+1] = {
        time=os.epoch("utc")+(delay*1000),
        func=func
    }
end

local boot_up = false

local max_scroll = 0
local scroll = 0

local start_h = 2
local end_h = h-1

local target_transporter

local timeout

local function setFrequency(freq)
    local freqs = quantum.getFrequencies()
    local create = true
    for k,v in pairs(freqs) do
        if v.key == freq then
            create = false
            break
        end
    end
    if create then
        quantum.createFrequency(freq)
    end

    quantum.setFrequency(freq)
end

threads[#threads+1] = function()
    while true do
        os.pullEvent("jjs_drawgui")
        term.clear()
        buttons = {}

        if status == "splash" then
            if not boot_up then
                print("Booting rednet..")
                rednet.open(peripheral.getName(modem))
                play("minecraft:entity.player.levelup", 1, 0.5)
                boot_up = true
            end
            write(math.ceil(w/2), (h/2)-2, "Spatial", colors.black, colors.lightBlue, nil, nil, "r")

            write(math.ceil(w/2), (h/2), "Transport", colors.black, colors.lightBlue, nil, nil, "c")

            write(math.ceil(w/2), (h/2)+2, "Network", colors.black, colors.lightBlue, nil, nil, "l")

            write(1, h, save_data.name, colors.black, colors.gray)
        elseif status == "busy" then
            write(math.ceil(w/2), (h/2)-1, "Network", colors.black, colors.red, nil, nil, "c")

            write(math.ceil(w/2), (h/2)+1, "Busy", colors.black, colors.red, nil, nil, "c")

            write(1, h, save_data.name, colors.black, colors.gray)
        elseif status == "scan" then
            write(math.ceil(w/2), (h/2)-2, "SCANNING", colors.black, colors.purple, nil, nil, "c")
            write(math.ceil(w/2), (h/2), tostring(#transporters), colors.black, colors.blue, nil, nil, "c")
            write(math.ceil(w/2), (h/2)+2, "SCANNING", colors.black, colors.purple, nil, nil, "c")
        elseif status == "contact" then
            write(math.ceil(w/2), (h/2)-2, "CONNECTING", colors.black, colors.green, nil, nil, "c")
            write(math.ceil(w/2), (h/2), target_transporter.name, colors.black, colors.lime, nil, nil, "c")
        elseif status == "incoming" then
            write(math.ceil(w/2), (h/2)-2, "CONNECTING", colors.black, colors.green, nil, nil, "c")
            write(math.ceil(w/2), (h/2), "INCOMING", colors.black, colors.lime, nil, nil, "c")
        elseif status == "select" then
            local index = 1
            local y_pos = start_h

            write(1,1, #transporters, colors.black, colors.gray)

            write(math.ceil(w/2), 1, "\x1E", colors.black, colors.gray)
            if scroll > 0 then
                write(math.ceil(w/2), 1, "\x1E", colors.black, colors.green)
                local scroll_count = 3
                if monitor_mode then
                    scroll_count = end_h-start_h
                end
                addButton(1,1, w,1, function()
                    play("minecraft:block.note_block.bit", 0.75, 1)
                    scroll = clamp(scroll-scroll_count, 0, max_scroll)
                    os.queueEvent("jjs_drawgui")
                end)
            end

            write(math.ceil(w/2), h, "\x1F", colors.black, colors.gray)
            if max_scroll > 0 and scroll < max_scroll then
                write(math.ceil(w/2), h, "\x1F", colors.black, colors.green)
                local scroll_count = 3
                if monitor_mode then
                    scroll_count = end_h-start_h
                end
                addButton(1,h, w,h, function()
                    play("minecraft:block.note_block.bit", 0.75, 1)
                    scroll = clamp(scroll+scroll_count, 0, max_scroll)
                    os.queueEvent("jjs_drawgui")
                end)
            end

            while true do
                local item = transporters[index+scroll]
                if item then
                    write(2, y_pos, item.name, colors.black, ((index%2==0) and colors.yellow) or colors.orange)
                    addButton(1,y_pos, w,y_pos, function()
                        timeout = nil
                        target_transporter = item
                        status = "contact"
                        os.queueEvent("jjs_drawgui")

                        if relay then
                            relay.setOutput("back", true)
                            if not relay.getInput("front") then
                                repeat
                                    os.pullEvent("redstone")
                                until relay.getInput("front")
                            end
                        end

                        local freq_name = "STN_"..save_data.network.."_1"

                        setFrequency(freq_name)

                        local spatial_side = peripheral.getName(spatial)

                        play("minecraft:block.portal.trigger")
                        rs.setOutput(spatial_side, true)
                        sleep(0.5)
                        rs.setOutput(spatial_side, false)

                        spatial.pushItems(peripheral.getName(quantum), 2)

                        sleep(0.5)

                        rednet.send(item.sender, "start_exchange", "jjs_stn_main")

                        local max_time = os.epoch("utc")+10000
                        while true do
                            local sender, msg, prot = rednet.receive("jjs_stn_main", 0.5)
                            if sender then
                                if msg == "end_exchange" then
                                    spatial.pullItems(peripheral.getName(quantum), 1)

                                    rs.setOutput(spatial_side, true)
                                    sleep(0.5)
                                    rs.setOutput(spatial_side, false)
                                    play("minecraft:block.portal.travel")

                                    spatial.pushItems(spatial_side, 2)

                                    status = "splash"
                                    os.queueEvent("jjs_drawgui")
                                    setFrequency("STN_"..save_data.network.."_0")

                                    if relay then
                                        relay.setOutput("back", false)
                                    end
                                    break
                                end
                            end
                            if os.epoch("utc") >= max_time then
                                spatial.pullItems(peripheral.getName(quantum), 1)
                                sleep(0.5)
                                rs.setOutput(spatial_side, true)
                                sleep(0.5)
                                rs.setOutput(spatial_side, false)

                                spatial.pushItems(spatial_side, 2)

                                error("No response, emergency re-materialized")
                                setFrequency("STN_"..save_data.network.."_0")

                                if relay then
                                    relay.setOutput("back", false)
                                end
                                break
                            end
                        end
                    end)
                    index = index + 1
                    y_pos = y_pos + 1
                end
                if y_pos > end_h or index > #transporters then
                    break
                end
            end
        elseif status == "config_id" then
            play("minecraft:block.note_block.bit", 1, 0.5)
            fill(1,1, w,1, colors.red)
            write(1,1, "CONFIG NETWORK", colors.red, colors.white)

            write(2,3, "Network ID ", colors.black, colors.lightGray)
            write(3, 4, save_data.network or "No Network", colors.black, colors.yellow)

            drawKeypad(3,6,function(char)
                if char == "<" then
                    save_data.network = (save_data.network or ""):sub(1,-2)
                    os.queueEvent("jjs_drawgui")
                else
                    save_data.network = (save_data.network or "") .. char
                    os.queueEvent("jjs_drawgui")
                end
            end, function()
                if save_data.network and save_data.network ~= "" then
                    writeSave()
                    status = "splash"
                    if not save_data.network then
                        status = "config_id"
                    elseif not save_data.name then
                        status = "config_name"
                    end
                    os.queueEvent("jjs_drawgui")
                end
            end)
        elseif status == "config_name" then
            play("minecraft:block.note_block.bit", 1, 0.5)
            fill(1,1, w,1, colors.red)
            write(1,1, "CONFIG NAME", colors.red, colors.white)

            write(2,3, "Name ", colors.black, colors.lightGray)
            write(3, 4, save_data.name or "No Name", colors.black, colors.yellow)

            drawKeyboard(3, 6,function(char)
                if char == "<" then
                    save_data.name = (save_data.name or ""):sub(1,-2)
                    os.queueEvent("jjs_drawgui")
                else
                    save_data.name = (save_data.name or "") .. char
                    os.queueEvent("jjs_drawgui")
                end
            end, function()
                if save_data.name and save_data.name ~= "" then
                    writeSave()
                    status = "splash"
                    if not save_data.network then
                        status = "config_id"
                    elseif not save_data.name then
                        status = "config_name"
                    end
                    os.queueEvent("jjs_drawgui")
                end
            end)
        end
        --fill(1,1,w,1, colors.gray)
        --write(2, 1, "Spatial Transporter Net", colors.gray, colors.white)
    end
end

threads[#threads+1] = function()
    while true do
        local misc, x, y
        if monitor_mode then
            _, misc, x, y = os.pullEvent("monitor_touch")
            
        else
            _, misc, x, y = os.pullEvent("mouse_click")
        end

        if status == "splash" then
            play("minecraft:entity.experience_orb.pickup", 1, 0.75)
            status = "scan"
            os.queueEvent("jjs_drawgui")
            transporters = {}
            max_scroll = 0
            rednet.broadcast({network=save_data.network}, "jjs_stn_ping")
            local last_ping = os.epoch("utc")
            local fail = false
            while true do
                local sender, msg, prot = rednet.receive("jjs_stn_pong", 0.25)
                if sender then
                    print("Received ping response: ID "..sender.." STATUS: "..msg.status)
                    last_ping = os.epoch("utc")
                    if msg.status ~= "splash" then
                        status = "busy"
                        addEvent(1, function()
                            status = "splash"
                            os.queueEvent("jjs_drawgui")
                        end)
                        os.queueEvent("jjs_drawgui")
                        fail = true
                        break
                    end
                    transporters[#transporters+1] = {
                        name=msg.name,
                        network=msg.network,
                        sender=sender
                    }
                    os.queueEvent("jjs_drawgui")
                end

                if os.epoch("utc") > last_ping+1000 then
                    break
                end
            end
            if not fail then
                play("minecraft:entity.experience_orb.pickup", 1, 1.25)
                max_scroll = math.max(0, #transporters-((end_h-start_h)+1))
                status = "select"
                timeout = os.epoch("utc")+10000
                table.sort(transporters, function (a, b)
                    return a.name < b.name
                end)
                os.queueEvent("jjs_drawgui")
            end
        else
            for k,v in pairs(buttons) do
                if x >= v.x and y >= v.y and x <= v.x2 and y <= v.y2 then
                    if v.func then
                        v.func(misc,x,y)
                        if status == "select" then
                            timeout = os.epoch("utc")+10000
                        end
                        break
                    end
                end
            end
        end
    end
end

threads[#threads+1] = function()
    while true do
        local sender, message, prot = rednet.receive()
        
        if prot == "jjs_stn_ping" then
            if message.network == save_data.network then
                rednet.send(sender, {
                    name=save_data.name,
                    network=save_data.network,
                    status=status
                }, "jjs_stn_pong")
            end
        elseif prot == "jjs_stn_main" then
            if message == "start_exchange" and status == "splash" then
                local freq_name = "STN_"..save_data.network.."_1"
                status = "incoming"
                os.queueEvent("jjs_drawgui")

                if relay then
                    relay.setOutput("back", true)
                    if not relay.getInput("front") then
                        repeat
                            os.pullEvent("redstone")
                        until relay.getInput("front")
                    end
                end

                setFrequency(freq_name)

                local spatial_side = peripheral.getName(spatial)

                play("minecraft:block.portal.trigger")
                rs.setOutput(spatial_side, true)
                sleep(0.5)
                rs.setOutput(spatial_side, false)

                spatial.pullItems(peripheral.getName(quantum), 1)

                spatial.pushItems(peripheral.getName(quantum), 2)

                rs.setOutput(spatial_side, true)
                sleep(0.5)
                rs.setOutput(spatial_side, false)
                play("minecraft:block.portal.travel")

                spatial.pushItems(spatial_side, 2)

                rednet.send(sender, "end_exchange", "jjs_stn_main")
                status = "splash"
                os.queueEvent("jjs_drawgui")

                setFrequency("STN_"..save_data.network.."_0")

                if relay then
                    relay.setOutput("back", false)
                end
            end
        end
    end
end

threads[#threads+1] = function()
    while true do
        local time = os.epoch("utc")
        for k,v in pairs(delayed_events) do
            if time >= v.time then
                if v.func then
                    v.func()
                end
                v.done = true
            end
        end

        for k,v in pairs(delayed_events) do
            if v.done then
                table.remove(delayed_events, k)
                break
            end
        end
        
        if timeout then
            if time >= timeout then
                status = "splash"
                os.queueEvent("jjs_drawgui")
                play("minecraft:block.note_block.bit", 1, 0.5)
                timeout = nil
            end
        end

        sleep(0.25)
    end
end

threads[#threads+1] = function()
    while true do
        local ev = {os.pullEvent()}
        if ev[1] == "peripheral" or ev[1] == "peripheral_detach" then
            mon = peripheral.find("monitor")
            monitor_mode = false
            if mon then
                monitor_mode = true
                mon.setTextScale(0.5)
                term.redirect(term.native())
                term.clear()
                term.redirect(mon)
            else
                term.redirect(term.native())
            end

            w, h = term.getSize()

            os.queueEvent("jjs_drawgui")
        end
    end
end

local stat, err = pcall(function()
    os.queueEvent("jjs_drawgui")
    parallel.waitForAll(table.unpack(threads))
end)

if monitor_mode then
    term.redirect(term.native())
end
print = old_print

if not stat then
    print(err)
end