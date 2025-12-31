--[[
    utils/player.lua

    Player utility functions

    Contains:
    - Player activity checks
    - Color utilities
    - Player iteration helpers
--]]

PlayerUtils = {}

-- =============================================================================
-- PLAYER ACTIVITY
-- =============================================================================

-- Check if a player is active (playing and not left)
function PlayerUtils.is_player_active(player_index)
    local player = Player(player_index)
    return GetPlayerSlotState(player) == PLAYER_SLOT_STATE_PLAYING and
           GetPlayerController(player) == MAP_CONTROL_USER
end

-- Get list of all active player indices
function PlayerUtils.get_active_players()
    local active = {}
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            table.insert(active, i)
        end
    end
    return active
end

-- Count active players
function PlayerUtils.count_active_players()
    local count = 0
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            count = count + 1
        end
    end
    return count
end

-- =============================================================================
-- PLAYER COLORS
-- =============================================================================

-- Get player color code for text formatting
-- Returns color code like "|cffff0000" for red
function PlayerUtils.get_color_code(player_index)
    local player = Player(player_index)
    local color = GetPlayerColor(player)

    local colors = {
        [0]  = "|cffff0303",  -- Red
        [1]  = "|cff0042ff",  -- Blue
        [2]  = "|cff1ce6b9",  -- Teal
        [3]  = "|cff540081",  -- Purple
        [4]  = "|cfffffc01",  -- Yellow
        [5]  = "|cfffe8a0e",  -- Orange
        [6]  = "|cff20c000",  -- Green
        [7]  = "|cffe55bb0",  -- Pink
        [8]  = "|cff959697",  -- Gray
        [9]  = "|cff7ebff1",  -- Light Blue
        [10] = "|cff106246",  -- Dark Green
        [11] = "|cff4e2a04",  -- Brown
    }

    return colors[color] or "|cffffffff"  -- Default to white
end

-- Get colored player name
function PlayerUtils.get_colored_name(player_index)
    local player = Player(player_index)
    local color_code = PlayerUtils.get_color_code(player_index)
    local name = GetPlayerName(player)
    return color_code .. name .. "|r"
end

-- =============================================================================
-- PLAYER ITERATION
-- =============================================================================

-- Execute a function for each active player
function PlayerUtils.for_each_active(callback)
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            callback(i, Player(i))
        end
    end
end

-- =============================================================================
-- PLAYER MESSAGES
-- =============================================================================

-- Send message to specific player
function PlayerUtils.message_player(player_index, message)
    local player = Player(player_index)
    if GetLocalPlayer() == player then
        print(message)
    end
end

-- Send message to all players
function PlayerUtils.message_all(message)
    print(message)
end

-- Send colored message to all players
function PlayerUtils.message_all_colored(message, color_code)
    print(color_code .. message .. "|r")
end

-- =============================================================================
-- UTILITY FUNCTIONS
-- =============================================================================

-- Get player name safely
function PlayerUtils.get_name(player_index)
    local player = Player(player_index)
    return GetPlayerName(player) or ("Player " .. (player_index + 1))
end

-- Check if player is host (Player 0)
function PlayerUtils.is_host(player_index)
    return player_index == 0
end

print("[PLAYER] Loaded successfully")
