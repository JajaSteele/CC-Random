local trader = peripheral.find("easy_trader")
local speaker = peripheral.find("speaker")

local function write(x,y,text,bg,fg)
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
    term.write(text)

    term.setTextColor(old_fg)
    term.setBackgroundColor(old_bg)
    term.setCursorPos(old_posx,old_posy)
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

local w,h = term.getSize()

print("Enter enchant name (or part of the name)")
local filter = read():lower()

local tries = 0

while true do
    local found = false
    local villager = trader:inspect()
    if villager then
        for k, offer in pairs(villager.offers) do
            for k, output in pairs(offer.outputs) do
                if output.enchantments then
                    local display = {}
                    for k, enchant in pairs(output.enchantments) do
                        if enchant.displayName:lower():match(filter) then
                            speaker.playSound("minecraft:ui.toast.challenge_complete", 3, 1)
                            found = true
                        end
                        display[#display+1] = enchant.displayName
                    end
                    print("Book:\n  "..table.concat(display, "\n  "))
                else
                    --print("No Enchants")
                end
                if found then
                    break
                end
            end
            if found then
                break
            end
        end
    end
    if found then
        print("Found after refreshing "..tries.." times!")
        break
    else
        rs.setOutput("bottom", true)
        tries = tries + 1
        fill(1,1,w,1, colors.black)
        write(2, 1, "Tries: "..tries, colors.black, colors.lightBlue)
        os.sleep()
        rs.setOutput("bottom", false)
    end
end