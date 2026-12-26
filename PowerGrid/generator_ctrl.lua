local gauge = peripheral.find("powergrid_voltage_gauge")
local clutch = peripheral.find("powergrid_generator_clutch")

local function clamp(x,min,max) if x > max then return max elseif x < min then return min else return x end end

local function create_pid(kp, ki, kd, out_min, out_max)
    local integral = 0.0
    local prev_measurement = nil
    out_min = out_min or -math.huge
    out_max = out_max or math.huge

    return function(setpoint, measurement, dt, reset)
        if reset then
            integral = 0.0
            prev_measurement = nil
            return 0.0
        end

        if dt <= 0 then return 0.0 end

        local error = setpoint - measurement
        local p
        if measurement > setpoint then
            p = kp * error * 2
        else
            p = kp * error
        end

        -- Integral with anti-windup clamping
        integral = integral + (error * dt)
        if ki ~= 0 then
            local limit_max = out_max / math.abs(ki)
            local limit_min = out_min / math.abs(ki)
            integral = math.max(limit_min, math.min(limit_max, integral))
        end
        local i = ki * integral

        -- Derivative on measurement (avoids setpoint spikes)
        local d = 0.0
        if prev_measurement ~= nil then
            d = kd * (-(measurement - prev_measurement) / dt)
        end
        prev_measurement = measurement

        local output = p + i + d
        return math.max(out_min, math.min(out_max, output))
    end
end

-- ============================================================================
-- 2. Use it directly anywhere below in the same file
-- ============================================================================

-- Initialize your PID instance (Kp=2.0, Ki=0.5, Kd=0.1, clamped to [-100, 100])
local clutch_pid = create_pid(5, 0, 0, 0, 15)

local target = 125
local current = 0.0
local dt = 0.016

local stat, err = pcall(function()
    while true do
        current = gauge.voltage()

        local reds = clutch_pid(current, target, dt)

        if current > target+10 then
            reds = 15
        end

        rs.setAnalogOutput("bottom", reds)

        print(string.format("%.1fV - Output: %.0f", current, reds))
        os.sleep()
    end
end)

rs.setAnalogOutput("bottom", 15)