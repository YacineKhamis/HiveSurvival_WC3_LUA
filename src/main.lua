--[[
    main.lua

    Main entry point for Hive Survival Map

    Orchestration:
    1. OnInit.map - Initialize systems
    2. OnInit.final - Start game (biome selection → generation → prep → waves)

    Phase 2 features:
    - Wave spawning system
    - Preparation countdown
    - Multiboard UI
    - Victory/defeat conditions
--]]

-- =============================================================================
-- INITIALIZATION (OnInit.map)
-- =============================================================================

OnInit.map(function()
    print("=======================================")
    print("  HIVE SURVIVAL MAP - INITIALIZING")
    print("  Version: " .. Constants.CODE_VERSION)
    print("=======================================")

    -- Initialize all systems
    print("[MAIN] Initializing systems...")

    -- Core systems
    PlayerManager.initialize()
    DungeonConfig.initialize()
    ProcGen.initialize()

    -- Phase 2 systems
    GameState.initialize()
    WaveManager.initialize()
    Multiboard.initialize()

    -- Command systems
    BaseCommands.initialize()

    print("[MAIN] All systems initialized!")
    print("=======================================")
end)

-- =============================================================================
-- GAME START (OnInit.map - second phase)
-- =============================================================================

OnInit.map(function()
    print("=======================================")
    print("  GAME STARTING")
    print("=======================================")

    -- Display welcome message
    PlayerUtils.message_all_colored(
        "Bienvenue dans Hive Survival!",
        "|cffffcc00"
    )

    -- Count active players
    local player_count = PlayerUtils.count_active_players()
    print("[MAIN] Active players: " .. player_count)

    if player_count == 0 then
        print("[MAIN] ERROR: No active players!")
        return
    end

    -- Set camera distance for all players
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, Constants.CAMERA_DISTANCE, 10, Player(i))
        end
    end
    print("[MAIN] Camera distance set to: " .. Constants.CAMERA_DISTANCE)

    -- Show dungeon config dialog to host
    PlayerUtils.message_all("L'hôte doit choisir une configuration...")
    DungeonConfig.show_selection_dialog()

    -- Wait for config selection, then generate
    local selection_timer = CreateTimer()
    local wait_time = 0
    local max_wait = 30  -- 30 seconds timeout

    TimerStart(selection_timer, 1.0, true, function()
        wait_time = wait_time + 1

        if DungeonConfig.has_selection() then
            print("[MAIN] Configuration selected, starting generation...")
            DestroyTimer(selection_timer)

            -- Generate dungeon
            PlayerUtils.message_all("Génération du donjon en cours...")
            ProcGen.generate_dungeon()

            -- Start game flow
            start_game_flow()

        elseif wait_time >= max_wait then
            print("[MAIN] Selection timeout, auto-selecting Summer Forest")
            PlayerUtils.message_all("Timeout! Sélection automatique: Summer Forest")
            DungeonConfig.auto_select("summer")
            DestroyTimer(selection_timer)

            -- Generate dungeon
            ProcGen.generate_dungeon()

            -- Start game flow
            start_game_flow()
        end
    end)
end)

-- =============================================================================
-- GAME FLOW
-- =============================================================================

function start_game_flow()
    print("[MAIN] Starting game flow...")

    -- Display player stats (debug)
    PlayerManager.display_all_stats()

    -- Create multiboard
    Multiboard.create()

    -- Start preparation phase
    GameState.start_preparation()

    print("[MAIN] Game flow started!")
end

-- =============================================================================
-- TEST FUNCTIONS (Debug)
-- =============================================================================

-- Test math utilities
function test_math()
    print("[TEST] Testing math utilities...")
    MathUtils.test_distance_calculation()
end

-- Test dungeon configuration
function test_dungeons()
    print("[TEST] Testing dungeon configurations...")

    local wall_keys = DungeonWalls.get_all_keys()
    for _, key in ipairs(wall_keys) do
        local wall_type = DungeonWalls.get(key)
        print("  - " .. wall_type.name .. " (" .. key .. ")")
        print("    Destructible types: " .. #wall_type.destructibles)
    end
end

-- Test wave scaling
function test_waves()
    print("[TEST] Testing wave scaling...")
    Waves.preview_waves(10)  -- Preview first 10 waves
end

-- Run all tests
function run_tests()
    print("=======================================")
    print("  RUNNING TESTS")
    print("=======================================")

    test_math()
    test_dungeons()
    test_waves()

    print("=======================================")
    print("  TESTS COMPLETE")
    print("=======================================")
end

-- =============================================================================
-- PROFILING
-- =============================================================================

-- Show performance report
function show_performance()
    Profiler.report()
end

-- =============================================================================
-- UTILITY
-- =============================================================================

print("[MAIN] Loaded successfully")
