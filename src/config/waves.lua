--[[
    config/waves.lua

    Wave configuration for enemy spawns

    Contains:
    - Wave timing parameters
    - Enemy scaling formulas
    - Spawn configurations
--]]

Waves = {}

-- =============================================================================
-- WAVE TIMING
-- =============================================================================

Waves.PREP_TIME = Constants.PREP_TIME or 180          -- 3 minutes preparation
Waves.WAVE_INTERVAL = Constants.DEFAULT_WAVE_INTERVAL or 45  -- 45 seconds between waves
Waves.TOTAL_WAVES = Constants.DEFAULT_TOTAL_WAVES or 60      -- 60 waves total
Waves.BOSS_INTERVAL = Constants.BOSS_WAVE_INTERVAL or 5      -- Boss every 5 waves

-- =============================================================================
-- ENEMY SCALING
-- =============================================================================

-- Calculate zombie HP for specific wave
function Waves.calculate_zombie_hp(wave_number)
    local base_hp = Constants.ZOMBIE_BASE_HP or 100
    local scaling = Constants.ZOMBIE_HP_SCALING or 1.15
    return math.floor(base_hp * (scaling ^ (wave_number - 1)))
end

-- Calculate zombie count for specific wave
function Waves.calculate_zombie_count(wave_number)
    local base_count = Constants.ZOMBIE_BASE_COUNT or 10
    local scaling = Constants.ZOMBIE_COUNT_SCALING or 1.08
    return math.floor(base_count * (scaling ^ (wave_number - 1)))
end

-- Calculate boss HP for specific wave
function Waves.calculate_boss_hp(wave_number)
    local zombie_hp = Waves.calculate_zombie_hp(wave_number)
    local multiplier = Constants.BOSS_HP_MULTIPLIER or 10
    return zombie_hp * multiplier
end

-- =============================================================================
-- WAVE TYPE DETECTION
-- =============================================================================

-- Check if wave is a boss wave
function Waves.is_boss_wave(wave_number)
    return (wave_number - math.floor(wave_number / Waves.BOSS_INTERVAL) * Waves.BOSS_INTERVAL) == 0
end

-- Check if wave is final wave
function Waves.is_final_wave(wave_number)
    return wave_number >= Waves.TOTAL_WAVES
end

-- =============================================================================
-- SPAWN POSITIONS
-- =============================================================================

-- Get spawn positions (configured per map)
-- Returns list of {x, y, angle} positions from dungeon entrances
function Waves.get_spawn_positions()
    -- Get entrance positions from procedural generation
    local entrances = ProcGen.get_entrance_positions()

    if not entrances or #entrances == 0 then
        -- Fallback to default positions if no entrances
        print("[WAVES] WARNING: No entrances found, using fallback positions")
        local center_x = 0
        local center_y = 0
        return {
            {x = center_x + 1000, y = center_y + 1000, angle = 225},  -- North-East
            {x = center_x - 1000, y = center_y + 1000, angle = 315},  -- North-West
            {x = center_x + 1000, y = center_y - 1000, angle = 135},  -- South-East
            {x = center_x - 1000, y = center_y - 1000, angle = 45},   -- South-West
        }
    end

    -- Convert entrance metadata to spawn positions
    local positions = {}
    for _, entrance in ipairs(entrances) do
        table.insert(positions, {
            x = entrance.world_x,
            y = entrance.world_y,
            angle = entrance.spawn_angle
        })
    end

    print("[WAVES] Using " .. #positions .. " entrance spawn positions")
    return positions
end

-- =============================================================================
-- WAVE DISPLAY INFO
-- =============================================================================

-- Get wave display name
function Waves.get_wave_name(wave_number)
    if Waves.is_boss_wave(wave_number) then
        return "VAGUE " .. wave_number .. " - BOSS"
    elseif Waves.is_final_wave(wave_number) then
        return "VAGUE FINALE " .. wave_number
    else
        return "Vague " .. wave_number
    end
end

-- Get wave color code
function Waves.get_wave_color(wave_number)
    if Waves.is_boss_wave(wave_number) then
        return "|cffff0000"  -- Red for boss
    elseif Waves.is_final_wave(wave_number) then
        return "|cffffd700"  -- Gold for final
    else
        return "|cffffffff"  -- White for normal
    end
end

-- =============================================================================
-- PREVIEW/DEBUG
-- =============================================================================

-- Preview wave stats (for debugging)
function Waves.preview_wave(wave_number)
    local is_boss = Waves.is_boss_wave(wave_number)
    local name = Waves.get_wave_name(wave_number)

    print("=== " .. name .. " ===")

    if is_boss then
        local boss_hp = Waves.calculate_boss_hp(wave_number)
        print("  Boss HP: " .. boss_hp)
    else
        local zombie_count = Waves.calculate_zombie_count(wave_number)
        local zombie_hp = Waves.calculate_zombie_hp(wave_number)
        print("  Zombies: " .. zombie_count)
        print("  HP each: " .. zombie_hp)
        print("  Total HP: " .. (zombie_count * zombie_hp))
    end
end

-- Preview first N waves
function Waves.preview_waves(count)
    print("=======================================")
    print("  WAVE PREVIEW")
    print("=======================================")

    for i = 1, count do
        Waves.preview_wave(i)
    end

    print("=======================================")
end

print("[WAVES] Loaded successfully")
