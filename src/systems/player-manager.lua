--[[
    systems/player-manager.lua

    Player state management system

    Features:
    - Track kills, souls, rank, lives per player
    - Load saved data from GameCache
    - Auto-save on kill events
    - Rank progression system
    - Player elimination when lives reach 0

    Data tracked:
    - kills: Total kills (persistent across games)
    - souls: Premium currency (persistent)
    - rank: Player rank index (persistent)
    - lives: Remaining lives (per-game)
    - eliminated: Boolean flag
--]]

PlayerManager = {}

-- =============================================================================
-- PLAYER STATE
-- =============================================================================

local player_stats = {}

-- Initialize player stats table for all players
local function init_player_stats()
    for i = 0, Constants.MAX_PLAYERS - 1 do
        player_stats[i] = {
            kills = 0,
            souls = 0,
            rank = 1,
            lives = Constants.STARTING_LIVES,
            eliminated = false
        }
    end
end

-- =============================================================================
-- GETTERS
-- =============================================================================

-- Get player stats
function PlayerManager.get_stats(player_index)
    return player_stats[player_index]
end

-- Get specific stat
function PlayerManager.get_kills(player_index)
    return player_stats[player_index].kills
end

function PlayerManager.get_souls(player_index)
    return player_stats[player_index].souls
end

function PlayerManager.get_rank(player_index)
    return player_stats[player_index].rank
end

function PlayerManager.get_lives(player_index)
    return player_stats[player_index].lives
end

function PlayerManager.is_eliminated(player_index)
    return player_stats[player_index].eliminated
end

-- =============================================================================
-- SETTERS
-- =============================================================================

-- Set saved data from SaveLoad system
function PlayerManager.set_saved_data(player_index, data)
    local stats = player_stats[player_index]
    stats.kills = data.kills or 0
    stats.souls = data.souls or 0
    stats.rank = data.rank or 1

    print("[PLAYER] Loaded data for " .. PlayerUtils.get_name(player_index) ..
          ": " .. stats.kills .. " kills, " .. stats.souls .. " souls, Rank " .. stats.rank)
end

-- =============================================================================
-- KILLS TRACKING
-- =============================================================================

-- Add kill to player
function PlayerManager.add_kill(player_index, count)
    count = count or 1
    local stats = player_stats[player_index]

    stats.kills = stats.kills + count

    -- Check for rank up
    local new_rank = Constants.get_rank_index(stats.kills)
    if new_rank > stats.rank then
        stats.rank = new_rank
        PlayerManager.on_rank_up(player_index, new_rank)
    end

    -- Auto-save every 10 kills
    local remainder = stats.kills - math.floor(stats.kills / 10) * 10
    if remainder == 0 then
        SaveLoad.auto_save_on_kill(player_index)
    end
end

-- Rank up notification
function PlayerManager.on_rank_up(player_index, new_rank)
    local rank_name = Constants.RANKS[new_rank].name
    local player_name = PlayerUtils.get_colored_name(player_index)

    PlayerUtils.message_all_colored(
        player_name .. " a atteint le rang: |cffffcc00" .. rank_name .. "|r!",
        "|cff00ff00"
    )

    print("[PLAYER] " .. PlayerUtils.get_name(player_index) .. " reached rank " .. new_rank .. ": " .. rank_name)
end

-- =============================================================================
-- SOULS (PREMIUM CURRENCY)
-- =============================================================================

-- Add souls to player
function PlayerManager.add_souls(player_index, amount)
    local stats = player_stats[player_index]
    stats.souls = stats.souls + amount

    print("[PLAYER] " .. PlayerUtils.get_name(player_index) .. " gained " .. amount .. " souls (total: " .. stats.souls .. ")")
end

-- Remove souls from player (for purchases)
function PlayerManager.remove_souls(player_index, amount)
    local stats = player_stats[player_index]

    if stats.souls >= amount then
        stats.souls = stats.souls - amount
        return true
    else
        return false
    end
end

-- =============================================================================
-- LIVES SYSTEM
-- =============================================================================

-- Remove a life from player
function PlayerManager.lose_life(player_index, count)
    count = count or 1
    local stats = player_stats[player_index]

    if stats.eliminated then
        return
    end

    stats.lives = math.max(0, stats.lives - count)

    local player_name = PlayerUtils.get_colored_name(player_index)
    PlayerUtils.message_all(player_name .. " a perdu " .. count .. " vie(s)! Vies restantes: " .. stats.lives)

    -- Check for elimination
    if stats.lives <= 0 then
        PlayerManager.eliminate_player(player_index)
    end
end

-- Eliminate player (0 lives)
function PlayerManager.eliminate_player(player_index)
    local stats = player_stats[player_index]
    stats.eliminated = true

    local player_name = PlayerUtils.get_colored_name(player_index)
    PlayerUtils.message_all_colored(
        player_name .. " a été éliminé!",
        "|cffff0000"
    )

    print("[PLAYER] Player " .. player_index .. " eliminated")

    -- TODO: Defeat player in-game (remove units, show defeat screen)

    -- Check if all players eliminated
    PlayerManager.check_game_over()
end

-- Check if all players are eliminated
function PlayerManager.check_game_over()
    local all_eliminated = true

    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) and not player_stats[i].eliminated then
            all_eliminated = false
            break
        end
    end

    if all_eliminated then
        print("[PLAYER] All players eliminated - GAME OVER")
        PlayerUtils.message_all_colored(
            "Tous les joueurs ont été éliminés! Défaite!",
            "|cffff0000"
        )
        -- TODO: Trigger defeat condition
    end
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function PlayerManager.initialize()
    print("[PLAYER MANAGER] Initializing...")

    -- Initialize stats table
    init_player_stats()

    -- Load saved data for all active players
    if SaveLoad then
        SaveLoad.load_all_players()
    else
        print("[PLAYER MANAGER] WARNING: SaveLoad system not loaded yet")
    end

    print("[PLAYER MANAGER] Initialized")
end

-- =============================================================================
-- DISPLAY/DEBUG
-- =============================================================================

-- Display all player stats
function PlayerManager.display_all_stats()
    print("=== PLAYER STATS ===")

    PlayerUtils.for_each_active(function(player_index, player)
        local stats = player_stats[player_index]
        local player_name = PlayerUtils.get_name(player_index)
        local rank_name = Constants.get_rank_name(stats.kills)

        print(player_name .. ": " ..
              stats.kills .. " kills, " ..
              stats.souls .. " souls, " ..
              "Rank " .. stats.rank .. " (" .. rank_name .. "), " ..
              stats.lives .. " lives")
    end)

    print("====================")
end

print("[PLAYER MANAGER] Loaded successfully")
