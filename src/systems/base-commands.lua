--[[
    systems/base-commands.lua

    Chat command system for base visualization

    Features:
    - `-base` command: Shows green pings on all bases
    - Displays base information to the player
--]]

BaseCommands = {}

local function get_connection_count(base)
    if not base or base.connections == nil then
        return 0
    end
    if type(base.connections) == "table" then
        return #base.connections
    end
    if type(base.connections) == "number" then
        return base.connections
    end
    return 0
end

-- =============================================================================
-- COMMAND HANDLERS
-- =============================================================================

-- Handle `-base` command
local function handle_base_command(player_index)
    local bases = ProcGen.get_bases()

    if not bases or #bases == 0 then
        PlayerUtils.message_player(player_index,
            "|cffff0000Aucune base disponible (génération non complétée)")
        return
    end

    -- Create pings on all bases
    for _, base in ipairs(bases) do
        -- Create green ping visible to all players (duration: 5 seconds)
        PingMinimap(base.center_x, base.center_y, 15.0)

        -- Display base info to the requesting player
        local size_text = ""
        if base.size == "small" then
            size_text = "Petite base"
        elseif base.size == "medium" then
            size_text = "Base moyenne"
        else
            size_text = "Grande base"
        end

        -- Show base info with connections count
        DisplayTextToPlayer(
            Player(player_index),
            0,
            0,
            "|cff00ff00" .. size_text .. "|r #" .. base.id ..
            " (" .. math.floor(base.center_x) .. ", " .. math.floor(base.center_y) .. ")" ..
            " - " .. get_connection_count(base) .. " connexion(s)"
        )
    end

    -- Summary message
    PlayerUtils.message_player(
        player_index,
        "|cff00ff00" .. #bases .. " bases révélées sur la carte (pings verts pendant 5s)"
    )
end

-- Handle `-debugcon` command (debug connectivity)
local function handle_debug_connectivity_command(player_index)
    PlayerUtils.message_player(player_index,
        "|cff00ffffAffichage des informations de connectivité dans les logs...")

    -- Call debug function
    ProcGen.debug_connectivity()

    PlayerUtils.message_player(player_index,
        "|cff00ffffVérifiez les logs F12 pour voir les détails de connectivité")
end

-- Handle `-debugmark` command (mark bases visually)
local function handle_debug_mark_command(player_index)
    PlayerUtils.message_player(player_index,
        "|cff00ffffMarquage visuel de toutes les bases...")

    -- Call debug function
    ProcGen.debug_mark_bases()

    PlayerUtils.message_player(player_index,
        "|cff00ffffToutes les bases sont marquées avec des effets visuels")
end

-- Handle `-printlogs` command (export logs to file)
local function handle_print_logs_command(player_index)
    PlayerUtils.message_player(player_index,
        "|cff00ffffExportation des logs dans un fichier...")

    -- Get bases data
    local bases = ProcGen.get_bases()

    if not bases or #bases == 0 then
        PlayerUtils.message_player(player_index,
            "|cffff0000Aucune base disponible (génération non complétée)")
        return
    end

    -- Count total roads from base connections
    local total_roads = 0
    for _, base in ipairs(bases) do
        total_roads = total_roads + get_connection_count(base)
    end
    -- Divide by 2 because each road is counted twice (once per connected base)
    total_roads = math.floor(total_roads / 2)

    -- Prepare log content
    PreloadGenClear()
    PreloadGenEnd("\")")

    Preload("// =======================================")
    Preload("// HIVE SURVIVAL - GENERATION LOGS")
    Preload("// =======================================")
    Preload("//")
    Preload("// Total bases: " .. #bases)
    Preload("// Total roads: " .. total_roads)
    Preload("//")
    Preload("// =======================================")
    Preload("// BASE DETAILS")
    Preload("// =======================================")
    Preload("//")

    -- Write base information
    for _, base in ipairs(bases) do
        local base_type = base.is_hub and "HUB" or string.upper(base.size or "unknown")
        Preload("// Base #" .. base.id .. " [" .. base_type .. "]")
        Preload("//   Position (grid): (" .. base.center_row .. ", " .. base.center_col .. ")")
        Preload("//   Position (world): (" .. math.floor(base.center_x) .. ", " .. math.floor(base.center_y) .. ")")
        Preload("//   Connections: " .. get_connection_count(base))
        Preload("//")
    end

    -- Write entrance information
    local entrances = ProcGen.get_entrance_positions()
    local entrance_conns = ProcGen.get_entrance_connections()

    if entrances and #entrances > 0 then
        Preload("// =======================================")
        Preload("// ENTRANCE DETAILS")
        Preload("// =======================================")
        Preload("//")

        for i, entrance in ipairs(entrances) do
            Preload("// Entrance #" .. i .. " [" .. entrance.direction .. "]")
            Preload("//   Position (grid): (" .. entrance.row .. ", " .. entrance.col .. ")")
            Preload("//   Position (world): (" .. math.floor(entrance.world_x) .. ", " .. math.floor(entrance.world_y) .. ")")

            -- Find all connections for this entrance
            local connections = {}
            if entrance_conns then
                for _, conn in ipairs(entrance_conns) do
                    if conn.entrance_index == i then
                        table.insert(connections, "#" .. conn.base_id)
                    end
                end
            end

            Preload("//   Connected to bases: " .. (next(connections) and table.concat(connections, ", ") or "NONE"))
            Preload("//")
        end
    end

    Preload("// =======================================")
    Preload("// END OF LOGS")
    Preload("// =======================================")

    -- Save to file in Warcraft III directory
    PreloadGenEnd("ProcGenLogs.txt")

    PlayerUtils.message_player(player_index,
        "|cff00ff00Logs exportés dans: Warcraft III/ProcGenLogs.txt")
end

-- Handle `-zoom X` command
local function handle_zoom_command(player_index, zoom_value)
    -- Parse zoom value
    local zoom = tonumber(zoom_value)

    -- Validation: check if zoom is a valid number
    if not zoom then
        PlayerUtils.message_player(player_index,
            "|cffff0000Erreur: -zoom nécessite un nombre|r")
        PlayerUtils.message_player(player_index,
            "|cffff0000Utilisation: -zoom [500-5000]|r")
        return
    end

    -- Clamp zoom between 500 and 5000
    local original_zoom = zoom
    zoom = math.max(500, math.min(5000, zoom))

    -- Notify if clamped
    if zoom ~= original_zoom then
        PlayerUtils.message_player(player_index,
            "|cffffff00Zoom ajusté à " .. math.floor(zoom) .. " (limites: 500-5000)|r")
    end

    -- Apply ONLY to the player who typed the command
    if GetLocalPlayer() == Player(player_index) then
        SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, zoom, 0.5)
    end

    -- Confirmation message ONLY to this player
    PlayerUtils.message_player(player_index,
        "|cff00ff00Votre zoom a été réglé à " .. math.floor(zoom) .. "|r"
    )
end

-- =============================================================================
-- CHAT EVENT HANDLER
-- =============================================================================

-- Main chat command processor
local function on_chat_event()
    local player_index = GetPlayerId(GetTriggerPlayer())
    local message = GetEventPlayerChatString()

    if message == "-base" then
        handle_base_command(player_index)
    elseif message == "-debugcon" then
        handle_debug_connectivity_command(player_index)
    elseif message == "-debugmark" then
        handle_debug_mark_command(player_index)
    elseif message == "-printlogs" then
        handle_print_logs_command(player_index)
    end
end

-- Separate handler for -zoom command (with arguments)
local function on_zoom_event()
    local player_index = GetPlayerId(GetTriggerPlayer())
    local message = GetEventPlayerChatString()

    -- Extract the number after "-zoom "
    local zoom_str = string.sub(message, 7)  -- Skip "-zoom " (6 chars + space)
    handle_zoom_command(player_index, zoom_str)
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function BaseCommands.initialize()
    print("[BASE COMMANDS] Initializing chat commands...")

    -- Create trigger for standard chat events
    local trigger = CreateTrigger()

    -- Register chat event for all active players
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-base", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-debugcon", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-debugmark", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-printlogs", true)
        end
    end

    -- Set action
    TriggerAddAction(trigger, on_chat_event)

    -- Create SEPARATE trigger for -zoom command (with arguments)
    local zoom_trigger = CreateTrigger()
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            TriggerRegisterPlayerChatEvent(zoom_trigger, Player(i), "-zoom ", false)
        end
    end
    TriggerAddAction(zoom_trigger, on_zoom_event)

    print("[BASE COMMANDS] Initialized (Commands: -base, -zoom, -debugcon, -debugmark, -printlogs)")
end

print("[BASE COMMANDS] Loaded successfully")
