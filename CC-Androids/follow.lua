local args = {...}

local function rotatePoint(x, y, cx, cy, angle)
    local cosA = math.cos(angle)
    local sinA = math.sin(angle)

    local dx = x - cx
    local dy = y - cy

    local rx = cx + dx * cosA - dy * sinA
    local ry = cy + dx * sinA + dy * cosA

    return rx, ry
end
local function angleTo(ax, ay, bx, by)
    return math.atan(by - ay, bx - ax)   -- Lua 5.3+
end

local target = args[1]

if not target or target == "" then
    error("Missing argument\nUsage: follow <player_name>")
end

local function round(num)
    return tonumber(string.format("%.2f", num))
end

while true do
    local bot = android.getSelf()
    local nearby = android.getNearbyMobs()

    local fail = true
    for k,v in pairs(nearby) do
        if v.name == target then
            fail = false
            local distance = math.abs(v.posX-bot.posX)+(math.abs(v.posY-bot.posY)/2)+math.abs(v.posZ-bot.posZ)
            if distance > 5 then
                local angle = math.deg(angleTo(v.posX, v.posZ, bot.posX, bot.posY))
                local mx, my = rotatePoint(v.posX+3, v.posZ, v.posX, v.posZ, angle)
                mx, my = round(mx), round(my)
                android.sendChatMessage(string.format("Distance: %.2f - %.2f, %.2f, %.2f", distance, mx, v.posZ, my))
                --android.moveTo(my, v.posY, mx)
            end
            break
        end
    end
    if fail then
        android.cancelTask()
        android.sendChatMessage("Lost track of "..target)
        break
    end

    sleep(0.25)
end