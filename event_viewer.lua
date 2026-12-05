local monitor = peripheral.find("monitor")


local modems = {peripheral.find("modem")}

local modem

local args = {...}

for k,v in pairs(modems) do
    if v.isWireless() == true then
        modem = modems[k]
    end
end

if modem then
    rednet.open(peripheral.getName(modem))

    modem.open(18)
    modem.open(19)
end

if monitor then
    term.redirect(monitor)
    monitor.setTextScale(0.5)
end

while true do
    local event = {os.pullEventRaw()}
    print(textutils.serialize(event, {compact=true}))
end