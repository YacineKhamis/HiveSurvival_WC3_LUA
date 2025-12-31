--[[
    systems/save-load.lua

    GameCache-based save/load system
    Adapted from W3LuaEnv_SecondDecember25 (tested and validated)

    Features:
    - Persistent data between games
    - Version checking for compatibility
    - Player name hashing for unique keys
    - Multiplayer-safe (no desyncs)
    - Auto-save on kills

    Data saved:
    - total_kills: Total kills across all games
    - souls: Premium currency
    - rank: Player rank index
    - version: Save format version
--]]

SaveLoad = {}

-- =============================================================================
-- PLAYER NAME HASHING
-- =============================================================================

-- Hash player name to create unique save key
-- Uses polynomial rolling hash (hash * 31 + char) mod 1000000
local function hash_player_name(player_name)
    local hash = 0
    local modulo = 1000000
    for i = 1, #player_name do
        hash = hash * 31 + string.byte(player_name, i)
        -- Manual modulo to avoid % operator (crashes WE)
        hash = hash - math.floor(hash / modulo) * modulo
    end
    return tostring(hash)
end

-- =============================================================================
-- LOAD PLAYER DATA
-- =============================================================================

-- Load player's saved data from GameCache
-- Returns table with kills, souls, rank, version
function SaveLoad.load(player_index)
    local player = Player(player_index)
    local player_name = GetPlayerName(player)
    local key = hash_player_name(player_name)

    print("[SAVE] Loading data for " .. player_name .. " (key: " .. key .. ")")

    -- Initialize GameCache
    local cache = InitGameCache(Constants.CACHE_NAME)

    -- Load saved values
    local saved_kills = GetStoredInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_kills")
    local saved_souls = GetStoredInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_souls")
    local saved_rank = GetStoredInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_rank")
    local saved_version = GetStoredInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_version")

    -- Version check
    if saved_version == Constants.CODE_VERSION and saved_kills > 0 then
        print("[SAVE] Loaded: " .. saved_kills .. " kills, " .. saved_souls .. " souls, Rank " .. saved_rank)
        return {
            kills = saved_kills,
            souls = saved_souls,
            rank = saved_rank,
            version = saved_version
        }
    else
        -- New player or incompatible version
        if saved_version ~= 0 and saved_version ~= Constants.CODE_VERSION then
            print("[SAVE] Version mismatch (" .. saved_version .. " vs " .. Constants.CODE_VERSION .. ") - Reset")
        else
            print("[SAVE] New player - No save found")
        end

        return {
            kills = 0,
            souls = 0,
            rank = 1,
            version = Constants.CODE_VERSION
        }
    end
end

-- =============================================================================
-- SAVE PLAYER DATA
-- =============================================================================

-- Save player data to GameCache
-- data = {kills, souls, rank, version (optional)}
function SaveLoad.save(player_index, data)
    local player = Player(player_index)
    local player_name = GetPlayerName(player)
    local key = hash_player_name(player_name)

    print("[SAVE] Saving for " .. player_name .. ": " ..
          data.kills .. " kills, " ..
          (data.souls or 0) .. " souls, " ..
          "Rank " .. (data.rank or 1))

    -- Initialize GameCache
    local cache = InitGameCache(Constants.CACHE_NAME)

    -- Store data
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_kills", data.kills)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_souls", data.souls or 0)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_rank", data.rank or 1)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_version", data.version or Constants.CODE_VERSION)

    -- Write to disk
    SaveGameCache(cache)

    print("[SAVE] Save successful")
end

-- =============================================================================
-- AUTO-SAVE FUNCTIONALITY
-- =============================================================================

-- Auto-save on kill (called by PlayerManager)
function SaveLoad.auto_save_on_kill(player_index)
    if not PlayerManager then
        print("[SAVE] ERROR: PlayerManager not loaded yet")
        return
    end

    local stats = PlayerManager.get_stats(player_index)
    if stats then
        SaveLoad.save(player_index, {
            kills = stats.kills,
            souls = stats.souls or 0,
            rank = stats.rank or 1
        })
    end
end

-- =============================================================================
-- LOAD ALL PLAYERS
-- =============================================================================

-- Load saved data for all active players at game start
function SaveLoad.load_all_players()
    print("[SAVE] Loading all players...")
    local loaded_count = 0

    PlayerUtils.for_each_active(function(player_index, player)
        local data = SaveLoad.load(player_index)

        -- Set loaded data in PlayerManager
        if PlayerManager then
            PlayerManager.set_saved_data(player_index, data)
            loaded_count = loaded_count + 1
        end
    end)

    print("[SAVE] Loaded " .. loaded_count .. " players")
end

-- =============================================================================
-- UTILITY FUNCTIONS
-- =============================================================================

-- Clear all saved data (debug/admin command)
function SaveLoad.clear_all()
    print("[SAVE] WARNING: Clearing all save data!")
    local cache = InitGameCache(Constants.CACHE_NAME)
    FlushGameCache(cache)
    print("[SAVE] All data cleared")
end

-- Clear specific player's data
function SaveLoad.clear_player(player_index)
    local player = Player(player_index)
    local player_name = GetPlayerName(player)
    local key = hash_player_name(player_name)

    print("[SAVE] Clearing data for " .. player_name)

    local cache = InitGameCache(Constants.CACHE_NAME)

    -- Reset to zero (can't truly delete from GameCache)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_kills", 0)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_souls", 0)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_rank", 0)
    StoreInteger(cache, Constants.CACHE_MISSION_KEY, key .. "_version", 0)

    SaveGameCache(cache)
    print("[SAVE] Data cleared for " .. player_name)
end

-- Display player stats (debug)
function SaveLoad.display_stats(player_index)
    local data = SaveLoad.load(player_index)
    local player_name = PlayerUtils.get_name(player_index)

    print("=== Stats for " .. player_name .. " ===")
    print("Kills: " .. data.kills)
    print("Souls: " .. data.souls)
    print("Rank: " .. data.rank .. " (" .. Constants.get_rank_name(data.kills) .. ")")
    print("Version: " .. data.version)
    print("================================")
end

print("[SAVE/LOAD] Loaded successfully")
