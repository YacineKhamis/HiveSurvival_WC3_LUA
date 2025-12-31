--[[
    main_test.lua (VERSION TEST - GÉNÉRATION IMMÉDIATE)

    Version de test qui:
    - Skip le dialogue de sélection
    - Auto-sélectionne Forêt
    - Génère immédiatement le biome

    À utiliser temporairement pour tester la génération procédurale
    Remplacer 99-main par ce fichier pour tester
--]]

-- =============================================================================
-- INITIALIZATION (OnInit.map)
-- =============================================================================

OnInit.map(function()
    print("=======================================")
    print("  HIVE SURVIVAL MAP - INITIALIZING")
    print("  Version: " .. Constants.CODE_VERSION)
    print("  MODE: TEST (Auto-génération)")
    print("=======================================")

    -- Initialize all systems
    print("[MAIN] Initializing systems...")

    -- Player Manager (must be first - other systems depend on it)
    PlayerManager.initialize()

    -- Biome Selector
    BiomeSelector.initialize()

    -- Procedural Generation
    ProcGen.initialize()

    print("[MAIN] All systems initialized!")
    print("=======================================")
end)

-- =============================================================================
-- GAME START (OnInit.final) - VERSION TEST
-- =============================================================================

OnInit.final(function()
    print("=======================================")
    print("  GAME STARTING - TEST MODE")
    print("=======================================")

    -- Display welcome message
    PlayerUtils.message_all_colored(
        "Bienvenue dans Hive Survival! (Mode Test)",
        "|cffffcc00"
    )

    -- Count active players
    local player_count = PlayerUtils.count_active_players()
    print("[MAIN] Active players: " .. player_count)

    if player_count == 0 then
        print("[MAIN] ERROR: No active players!")
        return
    end

    -- AUTO-SELECT FOREST (skip dialog for testing)
    print("[TEST] Auto-selecting Forest biome...")
    PlayerUtils.message_all("Auto-sélection: Forêt Dense")
    BiomeSelector.auto_select("forest")

    -- Generate biome immediately
    print("[TEST] Starting generation...")
    PlayerUtils.message_all("Génération du biome en cours...")

    -- Use SYNC generation (faster for testing, may hit OP limit on large maps)
    ProcGen.generate_biome_destructibles()

    -- Display player stats (debug)
    PlayerManager.display_all_stats()

    -- Start game
    start_game()
end)

-- =============================================================================
-- GAME START
-- =============================================================================

function start_game()
    print("[MAIN] Starting game...")

    PlayerUtils.message_all_colored(
        "Génération terminée! Le jeu va commencer!",
        "|cff00ff00"
    )

    -- TODO Phase 2: Start prep time countdown
    -- TODO Phase 2: Initialize wave manager
    -- TODO Phase 2: Create multiboard

    print("[MAIN] Game started!")
end

-- =============================================================================
-- TEST FUNCTIONS (Debug)
-- =============================================================================

-- Test math utilities
function test_math()
    print("[TEST] Testing math utilities...")
    MathUtils.test_distance_calculation()
end

-- Test biome configuration
function test_biomes()
    print("[TEST] Testing biome configurations...")

    local biome_keys = Biomes.get_all_keys()
    for _, key in ipairs(biome_keys) do
        local biome = Biomes.get(key)
        print("  - " .. biome.name .. " (" .. key .. ")")
        print("    Density: " .. (biome.cluster_density * 100) .. "\x25")
        print("    Destructibles: " .. #biome.destructibles)
    end
end

-- Run all tests
function run_tests()
    print("=======================================")
    print("  RUNNING TESTS")
    print("=======================================")

    test_math()
    test_biomes()

    print("=======================================")
    print("  TESTS COMPLETE")
    print("=======================================")
end

-- =============================================================================
-- UTILITY
-- =============================================================================

print("[MAIN TEST] Loaded successfully")
