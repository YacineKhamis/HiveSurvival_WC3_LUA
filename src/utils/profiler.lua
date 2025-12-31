--[[
    utils/profiler.lua

    Simple profiling system to measure execution time

    Usage:
        Profiler.start("my_function")
        -- ... code to measure ...
        Profiler.stop("my_function")
        Profiler.report()
--]]

Profiler = {}

-- Storage for timing data
local timings = {}
local active_timers = {}

-- =============================================================================
-- TIMING FUNCTIONS
-- =============================================================================

-- Start timing a section
function Profiler.start(name)
    active_timers[name] = os.clock()
end

-- Stop timing and record duration
function Profiler.stop(name)
    if not active_timers[name] then
        print("[PROFILER] WARNING: Timer '" .. name .. "' was not started")
        return
    end

    local duration = os.clock() - active_timers[name]
    active_timers[name] = nil

    -- Store timing
    if not timings[name] then
        timings[name] = {
            total_time = 0,
            call_count = 0,
            min_time = duration,
            max_time = duration
        }
    end

    local t = timings[name]
    t.total_time = t.total_time + duration
    t.call_count = t.call_count + 1
    t.min_time = math.min(t.min_time, duration)
    t.max_time = math.max(t.max_time, duration)

    return duration
end

-- Measure a function execution
function Profiler.measure(name, func)
    Profiler.start(name)
    local result = func()
    local duration = Profiler.stop(name)
    return result, duration
end

-- =============================================================================
-- REPORTING
-- =============================================================================

-- Print timing report
function Profiler.report()
    print("=======================================")
    print("  PERFORMANCE REPORT")
    print("=======================================")

    if not next(timings) then
        print("No timing data collected")
        return
    end

    -- Sort by total time (descending)
    local sorted = {}
    for name, data in pairs(timings) do
        table.insert(sorted, {name = name, data = data})
    end
    table.sort(sorted, function(a, b)
        return a.data.total_time > b.data.total_time
    end)

    -- Print header (manual formatting to avoid percent symbol in string.format)
    local function pad_right(str, len)
        while #str < len do
            str = str .. " "
        end
        return str
    end

    local function pad_left(str, len)
        while #str < len do
            str = " " .. str
        end
        return str
    end

    print(pad_right("Name", 30) .. pad_left("Calls", 8) .. pad_left("Total", 8) .. pad_left("Avg", 8) .. pad_left("Max", 8))
    print("---------------------------------------------------------------")

    -- Print data
    for _, entry in ipairs(sorted) do
        local name = entry.name
        local data = entry.data
        local avg_time = data.total_time / data.call_count

        -- Format numbers without string.format (to avoid percent character)
        local total_str = tostring(math.floor(data.total_time * 1000) / 1000) .. "s"
        local avg_str = tostring(math.floor(avg_time * 1000) / 1000) .. "s"
        local max_str = tostring(math.floor(data.max_time * 1000) / 1000) .. "s"

        local line = pad_right(name, 30) ..
                     pad_left(tostring(data.call_count), 8) ..
                     pad_left(total_str, 8) ..
                     pad_left(avg_str, 8) ..
                     pad_left(max_str, 8)
        print(line)
    end

    print("=======================================")
end

-- Get timing data for specific name
function Profiler.get_timing(name)
    return timings[name]
end

-- Clear all timing data
function Profiler.reset()
    timings = {}
    active_timers = {}
    print("[PROFILER] All timing data cleared")
end

-- =============================================================================
-- UTILITY
-- =============================================================================

-- Format duration for display (without string.format to avoid percent character)
function Profiler.format_duration(seconds)
    if seconds < 0.001 then
        local us = math.floor(seconds * 1000000 * 100) / 100
        return tostring(us) .. "μs"
    elseif seconds < 1 then
        local ms = math.floor(seconds * 1000 * 100) / 100
        return tostring(ms) .. "ms"
    else
        local s = math.floor(seconds * 100) / 100
        return tostring(s) .. "s"
    end
end

print("[PROFILER] Loaded successfully")
