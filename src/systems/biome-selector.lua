--[[
    systems/biome-selector.lua

    Biome selection system

    Features:
    - Dialog shown to host player at game start
    - 4 biome options with difficulty indicators
    - Selection stored globally for procedural generation
    - Default to Forest if no selection made
--]]

BiomeSelector = {}

-- =============================================================================
-- STATE
-- =============================================================================

local selected_biome = nil
local selection_dialog = nil
local selection_made = false

-- =============================================================================
-- DIALOG CREATION
-- =============================================================================

-- Create and show biome selection dialog
function BiomeSelector.show_selection_dialog()
    print("[BIOME] Showing selection dialog to host player")

    -- Create dialog
    selection_dialog = DialogCreate()
    DialogSetMessage(selection_dialog, "Choisissez un biome:")

    -- Add buttons for each biome
    local btn_forest = DialogAddButton(selection_dialog,
        "|cff00ff00Forêt Dense|r (80\x25 couverture - Facile)", 0)

    local btn_desert = DialogAddButton(selection_dialog,
        "|cffff8800Désert Aride|r (30\x25 couverture - Difficile)", 0)

    local btn_winter = DialogAddButton(selection_dialog,
        "|cff88ddffToundra Glacée|r (50\x25 couverture - Moyen)", 0)

    local btn_volcanic = DialogAddButton(selection_dialog,
        "|cffff0000Terres Volcaniques|r (60\x25 couverture - Moyen)", 0)

    -- Create trigger for button clicks
    local trigger = CreateTrigger()
    TriggerRegisterDialogEvent(trigger, selection_dialog)

    TriggerAddAction(trigger, function()
        local clicked_button = GetClickedButton()

        if clicked_button == btn_forest then
            BiomeSelector.set_biome("forest")
        elseif clicked_button == btn_desert then
            BiomeSelector.set_biome("desert")
        elseif clicked_button == btn_winter then
            BiomeSelector.set_biome("winter")
        elseif clicked_button == btn_volcanic then
            BiomeSelector.set_biome("volcanic")
        end

        DialogDisplay(Player(0), selection_dialog, false)
        selection_made = true
    end)

    -- Show to host player (Player 0) only
    DialogDisplay(Player(0), selection_dialog, true)
end

-- =============================================================================
-- BIOME SELECTION
-- =============================================================================

-- Set the selected biome (called when dialog button clicked)
function BiomeSelector.set_biome(biome_key)
    selected_biome = biome_key
    local biome = Biomes.get(biome_key)

    if biome then
        print("[BIOME] Selected: " .. biome.name)
        PlayerUtils.message_all("|cffffcc00Biome sélectionné:|r " .. biome.name)
    else
        print("[BIOME] ERROR: Invalid biome key: " .. tostring(biome_key))
    end
end

-- Get current biome configuration
function BiomeSelector.get_current_biome()
    -- Default to forest if no selection made
    if not selected_biome then
        print("[BIOME] No selection made, defaulting to Forest")
        selected_biome = "forest"
    end

    return Biomes.get(selected_biome)
end

-- Get selected biome key
function BiomeSelector.get_selected_key()
    return selected_biome or "forest"
end

-- Check if selection has been made
function BiomeSelector.has_selection()
    return selection_made
end

-- =============================================================================
-- AUTO-SELECT (for testing/debugging)
-- =============================================================================

-- Auto-select a biome without dialog (for testing)
function BiomeSelector.auto_select(biome_key)
    print("[BIOME] Auto-selecting: " .. biome_key)
    BiomeSelector.set_biome(biome_key)
    selection_made = true
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function BiomeSelector.initialize()
    print("[BIOME SELECTOR] Initialized")
end

print("[BIOME SELECTOR] Loaded successfully")
