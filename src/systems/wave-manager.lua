--[[
    systems/wave-manager.lua

    Wave spawning and management system

    Features:
    - Spawn enemies based on wave number
    - Scale HP and count according to formulas
    - Boss wave detection and spawning
    - Track active enemies
    - Victory condition detection
--]]

WaveManager = {}

-- =============================================================================
-- STATE
-- =============================================================================

local current_wave = 0
local wave_timer = nil
local is_active = false
local active_enemies = {}
local total_enemies_spawned = 0

-- =============================================================================
-- WAVE CONTROL
-- =============================================================================

-- Start wave system
function WaveManager.start()
    if is_active then
        print("[WAVE] Already active!")
        return
    end

    is_active = true
    current_wave = 0

    print("[WAVE] Wave system started!")
    PlayerUtils.message_all_colored(
        "Les vagues vont commencer dans " .. Waves.WAVE_INTERVAL .. " secondes!",
        "|cffffcc00"
    )

    -- Start wave timer
    WaveManager.schedule_next_wave()
end

-- Stop wave system
function WaveManager.stop()
    if not is_active then
        return
    end

    is_active = false

    if wave_timer then
        DestroyTimer(wave_timer)
        wave_timer = nil
    end

    print("[WAVE] Wave system stopped")
end

-- Schedule next wave
function WaveManager.schedule_next_wave()
    wave_timer = CreateTimer()

    TimerStart(wave_timer, Waves.WAVE_INTERVAL, false, function()
        WaveManager.spawn_wave()
        DestroyTimer(wave_timer)

        -- Schedule next wave if not final
        if current_wave < Waves.TOTAL_WAVES then
            WaveManager.schedule_next_wave()
        end
    end)
end

-- =============================================================================
-- WAVE SPAWNING
-- =============================================================================

-- Spawn a wave
function WaveManager.spawn_wave()
    Profiler.start("WaveManager.spawn_wave")

    current_wave = current_wave + 1

    local wave_name = Waves.get_wave_name(current_wave)
    local wave_color = Waves.get_wave_color(current_wave)

    print("[WAVE] Spawning " .. wave_name)
    PlayerUtils.message_all_colored(
        wave_color .. wave_name .. "|r approche!",
        wave_color
    )

    -- Spawn boss or normal wave
    if Waves.is_boss_wave(current_wave) then
        WaveManager.spawn_boss_wave()
    else
        WaveManager.spawn_normal_wave()
    end

    Profiler.stop("WaveManager.spawn_wave")

    -- Check for victory
    if Waves.is_final_wave(current_wave) then
        print("[WAVE] Final wave spawned!")
    end
end

-- Spawn normal zombie wave
function WaveManager.spawn_normal_wave()
    local zombie_count = Waves.calculate_zombie_count(current_wave)
    local zombie_hp = Waves.calculate_zombie_hp(current_wave)
    local spawn_positions = Waves.get_spawn_positions()

    print("[WAVE] Spawning " .. zombie_count .. " zombies (HP: " .. zombie_hp .. " each)")

    -- Distribute zombies across spawn positions
    local zombies_per_spawn = math.ceil(zombie_count / #spawn_positions)

    for _, pos in ipairs(spawn_positions) do
        for i = 1, zombies_per_spawn do
            if total_enemies_spawned >= zombie_count then
                break
            end

            WaveManager.spawn_zombie(pos.x, pos.y, zombie_hp, pos.angle)
        end
    end
end

-- Spawn boss wave
function WaveManager.spawn_boss_wave()
    local boss_hp = Waves.calculate_boss_hp(current_wave)
    local spawn_positions = Waves.get_spawn_positions()

    print("[WAVE] Spawning BOSS (HP: " .. boss_hp .. ")")

    -- Spawn boss at first position
    local pos = spawn_positions[1]
    WaveManager.spawn_boss(pos.x, pos.y, boss_hp)

    -- Award souls for boss kill (handled in kill event)
end

-- =============================================================================
-- UNIT SPAWNING
-- =============================================================================

-- Spawn a zombie
function WaveManager.spawn_zombie(x, y, hp, spawn_angle)
    -- Add random offset to avoid stacking
    local offset = MathUtils.random_offset_in_radius(200)
    local spawn_x = x + offset.x
    local spawn_y = y + offset.y

    -- Use spawn angle if provided, otherwise random
    local facing = spawn_angle or (math.random() * 360)

    -- Create zombie
    local zombie = CreateUnit(
        Player(PLAYER_NEUTRAL_AGGRESSIVE),
        Constants.ZOMBIE_FOURCC,
        spawn_x,
        spawn_y,
        facing  -- Face toward center (or random if no angle)
    )

    -- Set HP
    SetUnitState(zombie, UNIT_STATE_MAX_LIFE, hp)
    SetUnitState(zombie, UNIT_STATE_LIFE, hp)

    -- Track enemy
    active_enemies[zombie] = true
    total_enemies_spawned = total_enemies_spawned + 1

    -- Setup kill trigger
    WaveManager.setup_kill_trigger(zombie, false)

    return zombie
end

-- Spawn a boss
function WaveManager.spawn_boss(x, y, hp)
    -- Create boss
    local boss = CreateUnit(
        Player(PLAYER_NEUTRAL_AGGRESSIVE),
        Constants.BOSS_FOURCC,
        x,
        y,
        270  -- Face south
    )

    -- Set HP
    SetUnitState(boss, UNIT_STATE_MAX_LIFE, hp)
    SetUnitState(boss, UNIT_STATE_LIFE, hp)

    -- Track enemy
    active_enemies[boss] = true
    total_enemies_spawned = total_enemies_spawned + 1

    -- Setup kill trigger
    WaveManager.setup_kill_trigger(boss, true)

    return boss
end

-- =============================================================================
-- KILL TRACKING
-- =============================================================================

-- Setup kill trigger for unit
function WaveManager.setup_kill_trigger(unit, is_boss)
    local trigger = CreateTrigger()
    TriggerRegisterUnitEvent(trigger, unit, EVENT_UNIT_DEATH)

    TriggerAddAction(trigger, function()
        WaveManager.on_enemy_killed(GetTriggerUnit(), is_boss)
    end)
end

-- Handle enemy death
function WaveManager.on_enemy_killed(unit, is_boss)
    -- Remove from active enemies
    active_enemies[unit] = nil

    -- Get killing player
    local killing_player = GetOwningPlayer(GetKillingUnit())
    local player_index = GetPlayerId(killing_player)

    if PlayerUtils.is_player_active(player_index) then
        -- Award kill
        PlayerManager.add_kill(player_index, 1)

        -- Award souls for boss
        if is_boss then
            local souls = Constants.PREMIUM_PER_BOSS or 5
            PlayerManager.add_souls(player_index, souls)

            PlayerUtils.message_all_colored(
                PlayerUtils.get_colored_name(player_index) .. " a tué le BOSS! (+" .. souls .. " souls)",
                "|cffffcc00"
            )
        end
    end

    -- Check if wave cleared
    WaveManager.check_wave_cleared()
end

-- Check if all enemies in current wave are dead
function WaveManager.check_wave_cleared()
    local remaining = 0
    for _ in pairs(active_enemies) do
        remaining = remaining + 1
    end

    if remaining == 0 and current_wave == Waves.TOTAL_WAVES then
        -- Victory!
        WaveManager.on_victory()
    end
end

-- =============================================================================
-- VICTORY/DEFEAT
-- =============================================================================

-- Handle victory condition
function WaveManager.on_victory()
    print("[WAVE] VICTORY! All waves completed!")

    PlayerUtils.message_all_colored(
        "VICTOIRE! Vous avez survécu aux " .. Waves.TOTAL_WAVES .. " vagues!",
        "|cff00ff00"
    )

    WaveManager.stop()

    -- TODO: Victory screen, final stats, etc.
end

-- =============================================================================
-- GETTERS
-- =============================================================================

function WaveManager.get_current_wave()
    return current_wave
end

function WaveManager.get_total_waves()
    return Waves.TOTAL_WAVES
end

function WaveManager.get_active_enemy_count()
    local count = 0
    for _ in pairs(active_enemies) do
        count = count + 1
    end
    return count
end

function WaveManager.is_active()
    return is_active
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function WaveManager.initialize()
    print("[WAVE MANAGER] Initialized")
end

print("[WAVE MANAGER] Loaded successfully")
