--[[
    systems/multiboard.lua

    Multiboard UI system

    Displays:
    - Player names (colored)
    - Kills
    - Souls
    - Rank
    - Lives
    - Current wave
    - Prep time / Wave timer
--]]

Multiboard = {}

-- =============================================================================
-- STATE
-- =============================================================================

local board = nil
local player_rows = {}

-- =============================================================================
-- HELPER FUNCTIONS (WC3 API requires get/set/release pattern)
-- =============================================================================

-- Set multiboard item value (handles get/release)
local function set_item_value(mb, row, col, value)
    local item = MultiboardGetItem(mb, row - 1, col - 1)  -- 0-indexed!
    MultiboardSetItemValue(item, value)
    MultiboardReleaseItem(item)
end

-- Set multiboard item style (handles get/release)
local function set_item_style(mb, row, col, show_value, show_icon)
    local item = MultiboardGetItem(mb, row - 1, col - 1)  -- 0-indexed!
    MultiboardSetItemStyle(item, show_value, show_icon)
    MultiboardReleaseItem(item)
end

-- Set multiboard item width (handles get/release)
local function set_item_width(mb, row, col, width)
    local item = MultiboardGetItem(mb, row - 1, col - 1)  -- 0-indexed!
    MultiboardSetItemWidth(item, width)
    MultiboardReleaseItem(item)
end

-- =============================================================================
-- CREATION
-- =============================================================================

-- Create multiboard
function Multiboard.create()
    Profiler.start("Multiboard.create")

    -- Count active players
    local player_count = PlayerUtils.count_active_players()

    if player_count == 0 then
        print("[MULTIBOARD] No active players, skipping creation")
        return
    end

    -- Create board (columns: Name, Kills, Souls, Rank, Lives)
    local columns = 5
    local rows = player_count + 2  -- Players + header + wave info

    board = CreateMultiboard()
    MultiboardSetRowCount(board, rows)
    MultiboardSetColumnCount(board, columns)
    MultiboardSetTitleText(board, "HIVE SURVIVAL")

    -- Setup header row
    Multiboard.setup_header()

    -- Setup player rows
    local row = 2
    PlayerUtils.for_each_active(function(player_index)
        player_rows[player_index] = row
        Multiboard.setup_player_row(player_index, row)
        row = row + 1
    end)

    -- Setup wave info row
    Multiboard.setup_wave_row(rows)

    -- Display to all players
    MultiboardDisplay(board, true)

    print("[MULTIBOARD] Created (" .. player_count .. " players)")

    Profiler.stop("Multiboard.create")
end

-- Setup header row
function Multiboard.setup_header()
    local row = 1

    -- Column 1: Joueur (14%)
    set_item_value(board, row, 1, "Joueur")
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, 0.14)

    -- Column 2: Kills (9%)
    set_item_value(board, row, 2, "Kills")
    set_item_style(board, row, 2, true, false)
    set_item_width(board, row, 2, 0.09)

    -- Column 3: Souls (9%)
    set_item_value(board, row, 3, "Souls")
    set_item_style(board, row, 3, true, false)
    set_item_width(board, row, 3, 0.09)

    -- Column 4: Rank (9%)
    set_item_value(board, row, 4, "Rank")
    set_item_style(board, row, 4, true, false)
    set_item_width(board, row, 4, 0.09)

    -- Column 5: Vies (9%)
    set_item_value(board, row, 5, "Vies")
    set_item_style(board, row, 5, true, false)
    set_item_width(board, row, 5, 0.09)
end

-- Setup player row
function Multiboard.setup_player_row(player_index, row)
    local player_name = PlayerUtils.get_colored_name(player_index)
    local stats = PlayerManager.get_stats(player_index)

    -- Column 1: Nom du joueur (14%)
    set_item_value(board, row, 1, player_name)
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, 0.14)

    -- Column 2: Kills (9%)
    set_item_value(board, row, 2, tostring(stats.kills))
    set_item_style(board, row, 2, true, false)
    set_item_width(board, row, 2, 0.09)

    -- Column 3: Souls (9%)
    set_item_value(board, row, 3, tostring(stats.souls))
    set_item_style(board, row, 3, true, false)
    set_item_width(board, row, 3, 0.09)

    -- Column 4: Rank (9%)
    set_item_value(board, row, 4, tostring(stats.rank))
    set_item_style(board, row, 4, true, false)
    set_item_width(board, row, 4, 0.09)

    -- Column 5: Vies (9%)
    set_item_value(board, row, 5, tostring(stats.lives))
    set_item_style(board, row, 5, true, false)
    set_item_width(board, row, 5, 0.09)
end

-- Setup wave info row
function Multiboard.setup_wave_row(row)
    -- Wave number
    local wave_text = "Vague: 0 / " .. Waves.TOTAL_WAVES

    set_item_value(board, row, 1, wave_text)
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, 0.20)

    -- Timer
    set_item_value(board, row, 2, "Prep: --:--")
    set_item_style(board, row, 2, true, false)
    set_item_width(board, row, 2, 0.15)

    -- Empty columns
    for col = 3, 5 do
        set_item_value(board, row, col, "")
        set_item_style(board, row, col, false, false)
    end
end

-- =============================================================================
-- UPDATE
-- =============================================================================

-- Update all multiboard data
function Multiboard.update()
    if not board then
        return
    end

    -- Update player rows
    for player_index, row in pairs(player_rows) do
        if PlayerUtils.is_player_active(player_index) then
            Multiboard.update_player_row(player_index, row)
        end
    end

    -- Update wave row
    Multiboard.update_wave_row()
end

-- Update player row
function Multiboard.update_player_row(player_index, row)
    local stats = PlayerManager.get_stats(player_index)

    set_item_value(board, row, 2, tostring(stats.kills))
    set_item_value(board, row, 3, tostring(stats.souls))
    set_item_value(board, row, 4, tostring(stats.rank))
    set_item_value(board, row, 5, tostring(stats.lives))
end

-- Update wave info row
function Multiboard.update_wave_row()
    local total_rows = MultiboardGetRowCount(board)
    local wave_row = total_rows

    -- Update wave number
    local current_wave = WaveManager.get_current_wave()
    local total_waves = WaveManager.get_total_waves()
    local wave_text = "Vague: " .. current_wave .. " / " .. total_waves

    set_item_value(board, wave_row, 1, wave_text)

    -- Update timer
    local timer_text = Multiboard.get_timer_text()
    set_item_value(board, wave_row, 2, timer_text)
end

-- =============================================================================
-- HELPERS
-- =============================================================================

-- Get timer display text
function Multiboard.get_timer_text()
    if GameState.is_prep_phase() then
        local remaining = GameState.get_prep_time_remaining()
        local minutes = math.floor(remaining / 60)
        local seconds = remaining - (minutes * 60)

        -- Format with leading zeros (avoid string.format % specifiers)
        local min_str = tostring(minutes)
        local sec_str = tostring(seconds)
        if minutes < 10 then min_str = "0" .. min_str end
        if seconds < 10 then sec_str = "0" .. sec_str end

        return "Prep: " .. min_str .. ":" .. sec_str
    elseif GameState.is_active_phase() then
        return "En cours"
    elseif GameState.is_game_over() then
        return "Terminé"
    else
        return "--:--"
    end
end

-- =============================================================================
-- DISPLAY CONTROL
-- =============================================================================

-- Show multiboard
function Multiboard.show()
    if board then
        MultiboardDisplay(board, true)
    end
end

-- Hide multiboard
function Multiboard.hide()
    if board then
        MultiboardDisplay(board, false)
    end
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function Multiboard.initialize()
    print("[MULTIBOARD] Initialized")
end

print("[MULTIBOARD] Loaded successfully")
