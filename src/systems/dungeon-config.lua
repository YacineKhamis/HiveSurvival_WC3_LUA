--[[
    systems/dungeon-config.lua

    Dungeon configuration system

    Features:
    - Dialog shown to host player at game start
    - Configuration options for dungeon layout
    - Selection stored globally for procedural generation
    - Default to simple preset if no selection made
--]]

DungeonConfig = {}

-- =============================================================================
-- STATE
-- =============================================================================

local selected_config = nil
local selection_dialog = nil
local selection_made = false

-- =============================================================================
-- PRESET CONFIGURATIONS
-- =============================================================================

-- Available dungeon configurations
local CONFIGS = {
    summer = {
        name = "Summer Forest",
        wall_type = "summer",
        forest_type = "summer",
        terrain_type = FourCC('Lgrs'),  -- Lordaeron Summer Grass
        base_counts = {small = 15, medium = 32, large = 5},  -- 32 bases total (legacy, unused)
        entrance_count = 20,  -- More connections
        road_width = 2,  -- Narrower paths to preserve forest
        hub_connections = 8,  -- Fewer radial corridors
        extra_road_connections = 0,  -- Avoid over-carving the forest
        road_clearance_cells = 0,  -- No extra clearing around roads
        -- BSP parameters (FOREST-HEAVY: smaller rooms, more empty space)
        bsp_depth = 4,  -- Fewer rooms overall
        room_padding = 8,  -- More forest around rooms
        corridor_width = 2,  -- Thin corridors
        loop_count = 3  -- Modest connectivity
    },
    winter = {
        name = "Winter Forest",
        wall_type = "winter",
        forest_type = "winter",
        terrain_type = FourCC('Nsnw'),  -- Northrend Snow
        base_counts = {small = 18, medium = 14, large = 6},  -- 38 bases total (legacy, unused)
        entrance_count = 28,  -- More connections
        road_width = 2,  -- Narrower paths
        hub_connections = 8,  -- Fewer radial corridors
        extra_road_connections = 0,  -- Avoid over-carving the forest
        road_clearance_cells = 0,  -- No extra clearing around roads
        -- BSP parameters (FOREST-HEAVY: smaller rooms, more empty space)
        bsp_depth = 4,  -- Fewer rooms overall
        room_padding = 7,  -- More forest around rooms
        corridor_width = 2,  -- Thin corridors
        loop_count = 4  -- Modest connectivity
    },
    evil = {
        name = "Evil Forest",
        wall_type = "evil",
        forest_type = "evil",
        terrain_type = FourCC('Cdrd'),  -- Felwood Corrupted Dirt
        base_counts = {small = 20, medium = 16, large = 8},  -- 44 bases total (legacy, unused)
        entrance_count = 36,  -- More connections
        road_width = 3,  -- Moderate corridors
        hub_connections = 10,  -- Keep stronger hub links
        extra_road_connections = 0,  -- Avoid over-carving the forest
        road_clearance_cells = 0,  -- No extra clearing around roads
        -- BSP parameters (FOREST-HEAVY: still dense, but more trees)
        bsp_depth = 5,  -- Moderate room count
        room_padding = 6,  -- More forest around rooms
        corridor_width = 3,  -- Moderate corridors
        loop_count = 5  -- Balanced connectivity
    }
}

-- =============================================================================
-- DIALOG CREATION
-- =============================================================================

-- Create and show dungeon config dialog
function DungeonConfig.show_selection_dialog()
    print("[DUNGEON] Showing configuration dialog to host player")

    -- Delay creation AND display to ensure game is fully loaded
    local display_timer = CreateTimer()
    TimerStart(display_timer, 0.5, false, function()
        -- Create dialog
        selection_dialog = DialogCreate()
        DialogSetMessage(selection_dialog, "=== Choisissez une configuration ===")

        -- Add buttons for each config (without color codes for now)
        local btn_summer = DialogAddButton(selection_dialog, "Summer Forest (32 bases, 20 entrees)", 83) -- 'S' key
        local btn_winter = DialogAddButton(selection_dialog, "Winter Forest (38 bases, 28 entrees)", 87) -- 'W' key
        local btn_evil = DialogAddButton(selection_dialog, "Evil Forest (44 bases, 36 entrees)", 69)     -- 'E' key

        -- Create trigger for button clicks
        local trigger = CreateTrigger()
        TriggerRegisterDialogEvent(trigger, selection_dialog)

        TriggerAddAction(trigger, function()
            local clicked_button = GetClickedButton()

            if clicked_button == btn_summer then
                DungeonConfig.set_config("summer")
            elseif clicked_button == btn_winter then
                DungeonConfig.set_config("winter")
            elseif clicked_button == btn_evil then
                DungeonConfig.set_config("evil")
            end

            -- Hide dialog for all players
            for i = 0, Constants.MAX_PLAYERS - 1 do
                DialogDisplay(Player(i), selection_dialog, false)
            end
            selection_made = true
        end)

        -- Show dialog to all active players
        for i = 0, Constants.MAX_PLAYERS - 1 do
            if PlayerUtils.is_player_active(i) then
                DialogDisplay(Player(i), selection_dialog, true)
                print("[DUNGEON] Dialog displayed to Player(" .. i .. ")")
            end
        end

        DestroyTimer(display_timer)
    end)
end

-- =============================================================================
-- CONFIGURATION SELECTION
-- =============================================================================

-- Set the selected config (called when dialog button clicked)
function DungeonConfig.set_config(config_key)
    selected_config = config_key
    local config = CONFIGS[config_key]

    if config then
        print("[DUNGEON] Selected: " .. config.name)
        PlayerUtils.message_all("|cffffcc00Configuration:|r " .. config.name)
    else
        print("[DUNGEON] ERROR: Invalid config key: " .. tostring(config_key))
    end
end

-- Get current configuration
function DungeonConfig.get_current_config()
    -- Default to summer if no selection made
    if not selected_config then
        print("[DUNGEON] No selection made, defaulting to Summer Forest")
        selected_config = "summer"
    end

    return CONFIGS[selected_config]
end

-- Get selected config key
function DungeonConfig.get_selected_key()
    return selected_config or "summer"
end

-- Check if selection has been made
function DungeonConfig.has_selection()
    return selection_made
end

-- =============================================================================
-- AUTO-SELECT (for testing/debugging)
-- =============================================================================

-- Auto-select a config without dialog (for testing)
function DungeonConfig.auto_select(config_key)
    print("[DUNGEON] Auto-selecting: " .. config_key)
    DungeonConfig.set_config(config_key)
    selection_made = true
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function DungeonConfig.initialize()
    print("[DUNGEON CONFIG] Initialized")
end

print("[DUNGEON CONFIG] Loaded successfully")
