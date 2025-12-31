--[[
    systems/game-state.lua

    Game state and flow management

    Features:
    - Preparation time countdown
    - Game phase tracking (prep, active, victory, defeat)
    - Victory/defeat conditions
    - Countdown displays
--]]

GameState = {}

-- =============================================================================
-- GAME PHASES
-- =============================================================================

local PHASE_PREP = "preparation"
local PHASE_ACTIVE = "active"
local PHASE_VICTORY = "victory"
local PHASE_DEFEAT = "defeat"

local current_phase = PHASE_PREP
local prep_timer = nil
local prep_time_remaining = 0

-- =============================================================================
-- PHASE CONTROL
-- =============================================================================

-- Start preparation phase
function GameState.start_preparation()
    current_phase = PHASE_PREP
    prep_time_remaining = Waves.PREP_TIME

    print("[GAME STATE] Preparation phase started (" .. prep_time_remaining .. "s)")

    PlayerUtils.message_all_colored(
        "Préparez-vous! Les vagues arrivent dans " .. prep_time_remaining .. " secondes!",
        "|cffffcc00"
    )

    -- Reveal entire map during preparation
    -- Disable fog of war temporarily (will be re-enabled during active phase)
    FogEnable(false)
    FogMaskEnable(false)
    print("[GAME STATE] Map revealed for all players during preparation")

    -- Start countdown
    GameState.start_prep_countdown()
end

-- Start active gameplay phase
function GameState.start_active_phase()
    current_phase = PHASE_ACTIVE

    print("[GAME STATE] Active phase started")

    PlayerUtils.message_all_colored(
        "Les vagues commencent! Bonne chance!",
        "|cffff0000"
    )

    -- Start wave system
    WaveManager.start()

    -- Update multiboard
    if Multiboard then
        Multiboard.update()
    end
end

-- Trigger victory
function GameState.trigger_victory()
    if current_phase == PHASE_VICTORY then
        return
    end

    current_phase = PHASE_VICTORY

    print("[GAME STATE] VICTORY!")

    PlayerUtils.message_all_colored(
        "═══════════════════════════════",
        "|cff00ff00"
    )
    PlayerUtils.message_all_colored(
        "       VICTOIRE!",
        "|cff00ff00"
    )
    PlayerUtils.message_all_colored(
        "Vous avez survécu aux " .. Waves.TOTAL_WAVES .. " vagues!",
        "|cff00ff00"
    )
    PlayerUtils.message_all_colored(
        "═══════════════════════════════",
        "|cff00ff00"
    )

    -- Save all players (final save)
    GameState.save_all_players()

    -- TODO: Victory screen, stats display
end

-- Trigger defeat
function GameState.trigger_defeat()
    if current_phase == PHASE_DEFEAT then
        return
    end

    current_phase = PHASE_DEFEAT

    print("[GAME STATE] DEFEAT!")

    PlayerUtils.message_all_colored(
        "═══════════════════════════════",
        "|cffff0000"
    )
    PlayerUtils.message_all_colored(
        "       DÉFAITE!",
        "|cffff0000"
    )
    PlayerUtils.message_all_colored(
        "Tous les joueurs ont été éliminés.",
        "|cffff0000"
    )
    PlayerUtils.message_all_colored(
        "═══════════════════════════════",
        "|cffff0000"
    )

    -- Stop waves
    WaveManager.stop()

    -- Save all players
    GameState.save_all_players()

    -- TODO: Defeat screen
end

-- =============================================================================
-- PREPARATION COUNTDOWN
-- =============================================================================

-- Start preparation countdown timer
function GameState.start_prep_countdown()
    prep_timer = CreateTimer()

    TimerStart(prep_timer, 1.0, true, function()
        prep_time_remaining = prep_time_remaining - 1

        -- Display countdown at intervals
        if prep_time_remaining == 60 or prep_time_remaining == 30 or prep_time_remaining == 10 then
            PlayerUtils.message_all_colored(
                "Les vagues arrivent dans " .. prep_time_remaining .. " secondes!",
                "|cffffcc00"
            )
        elseif prep_time_remaining <= 5 and prep_time_remaining > 0 then
            PlayerUtils.message_all_colored(
                prep_time_remaining .. "...",
                "|cffff0000"
            )
        end

        -- Update multiboard
        if Multiboard then
            Multiboard.update()
        end

        -- End prep phase
        if prep_time_remaining <= 0 then
            DestroyTimer(prep_timer)
            prep_timer = nil
            GameState.start_active_phase()
        end
    end)
end

-- =============================================================================
-- SAVE/LOAD
-- =============================================================================

-- Save all active players
function GameState.save_all_players()
    print("[GAME STATE] Saving all players...")

    PlayerUtils.for_each_active(function(player_index)
        local stats = PlayerManager.get_stats(player_index)
        if stats then
            SaveLoad.save(player_index, {
                kills = stats.kills,
                souls = stats.souls,
                rank = stats.rank
            })
        end
    end)

    print("[GAME STATE] All players saved")
end

-- =============================================================================
-- GETTERS
-- =============================================================================

function GameState.get_phase()
    return current_phase
end

function GameState.is_prep_phase()
    return current_phase == PHASE_PREP
end

function GameState.is_active_phase()
    return current_phase == PHASE_ACTIVE
end

function GameState.is_game_over()
    return current_phase == PHASE_VICTORY or current_phase == PHASE_DEFEAT
end

function GameState.get_prep_time_remaining()
    return prep_time_remaining
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function GameState.initialize()
    print("[GAME STATE] Initialized")
end

print("[GAME STATE] Loaded successfully")
