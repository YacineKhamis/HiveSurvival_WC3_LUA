--[[
    systems/proc-gen-rooms.lua

    Room creation and type assignment system

    Features:
    - Create rooms within BSP partitions
    - Room shape variation (rectangle, L, cross, T)
    - Room type assignment (hub, arena, chokepoint, junction, dead_end, normal)
    - Grid cell marking for rooms

    Usage:
    local rooms = RoomGenerator.create_rooms(bsp_root, grid)
    RoomGenerator.assign_room_types(rooms)
--]]

RoomGenerator = {}

-- =============================================================================
-- LOCAL STATE
-- =============================================================================

local room_id_counter = 0
local room_padding_min = Constants.ROOM_PADDING_MIN
local room_padding_max = Constants.ROOM_PADDING_MAX
local room_min_size = Constants.ROOM_MIN_SIZE

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

-- Generate unique room ID
local function get_next_room_id()
    room_id_counter = room_id_counter + 1
    return room_id_counter
end

-- Reset room ID counter
local function reset_room_counter()
    room_id_counter = 0
end

-- Choose room shape based on available dimensions
-- For Phase 1 MVP: Only rectangles
local function choose_room_shape(width, height)
    -- Phase 1: Only rectangles
    return "rectangle"

    -- Phase 2 will add:
    -- - L-shapes (20pct chance)
    -- - Crosses (10pct chance)
    -- - T-shapes (10pct chance)
end

-- =============================================================================
-- ORGANIC ROOM CONFIGURATION
-- =============================================================================

-- Feature flag pour activer/désactiver déformation organique
local ORGANIC_ENABLED = true

-- Paramètres de déformation
local ORGANIC_NOISE_SCALE = 2.0      -- Taille des ondulations (cells)
                                     -- Plus grand = ondulations plus larges
                                     -- 2.0 = ondulations plus serrées/détaillées

local ORGANIC_NOISE_STRENGTH = 2.5   -- Amplitude déformation (cells)
                                     -- Force de la déformation aux bords
                                     -- 2.5 = déformation modérée et naturelle

local ORGANIC_MIN_CENTER_RADIUS = 2.0  -- Rayon centre toujours inclus (cells)
                                       -- Zone safe jamais déformée
                                       -- Garantit connexions corridors

-- Vérifie si une cellule appartient à la room organique déformée
--
-- Paramètres:
-- row, col: position de la cellule à tester
-- center_row, center_col: centre de la room
-- base_width, base_height: dimensions du rectangle de base
-- noise_seed: graine unique par room
--
-- Retourne: true si la cellule doit être incluse, false sinon
local function is_cell_in_organic_room(row, col, center_row, center_col,
                                       base_width, base_height, noise_seed)
    -- Distance au centre
    local dr = row - center_row
    local dc = col - center_col
    local dist_from_center = math.sqrt(dr * dr + dc * dc)

    -- RÈGLE 1: Toujours inclure le centre (zone safe)
    -- Garantit que les corridors peuvent se connecter
    if dist_from_center < ORGANIC_MIN_CENTER_RADIUS then
        return true
    end

    -- Demi-dimensions du rectangle de base
    local half_width = base_width / 2
    local half_height = base_height / 2

    -- RÈGLE 2: Rejeter si hors bounds du rectangle de base
    if math.abs(dr) > half_height or math.abs(dc) > half_width then
        return false
    end

    -- RÈGLE 3: Déformation basée sur Perlin noise

    -- Distance normalisée au bord le plus proche [0, 1]
    -- 0 = au bord, 1 = au centre
    local normalized_dist_to_edge = math.min(
        (half_width - math.abs(dc)) / half_width,
        (half_height - math.abs(dr)) / half_height
    )

    -- Bruit de Perlin à cette position
    -- Utilise 4 octaves pour plus de détail
    local noise = MathUtils.perlin_octaves(
        row,                      -- X coordinate
        col,                      -- Y coordinate
        4,                        -- octaves (plus de détail)
        0.5,                      -- persistence
        ORGANIC_NOISE_SCALE,      -- scale (taille ondulations)
        noise_seed                -- seed unique par room
    )

    -- Facteur de déformation plus fort aux bords (courbe exponentielle)
    -- edge_factor = 0 au centre, 1 aux bords
    -- Utilise edge_factor^2 pour déformation plus agressive aux bords
    local edge_factor = 1 - normalized_dist_to_edge
    edge_factor = edge_factor * edge_factor  -- Exponentiel pour effet plus fort

    -- Seuil de déformation
    -- Aux bords: ±ORGANIC_NOISE_STRENGTH * noise
    -- Au centre: ~0 (pas de déformation)
    local threshold = ORGANIC_NOISE_STRENGTH * edge_factor * noise

    -- Inclure si au-dessus du seuil
    -- threshold négatif = exclure cellule (creuse le bord)
    -- threshold positif = inclure cellule (étend le bord)
    -- -0.8 = seuil permissif avec forte déformation aux bords
    return threshold > -0.8
end

-- Generate room cells for a rectangular room
local function fill_rectangular_room_cells(room, partition)
    local cells = {}

    -- Calculate room position in partition (with padding)
    local padding = math.random(room_padding_min, room_padding_max)

    local width = partition.bounds.col_max - partition.bounds.col_min + 1 - (padding * 2)
    local height = partition.bounds.row_max - partition.bounds.row_min + 1 - (padding * 2)

    -- Clamp to minimum size
    width = math.max(width, room_min_size)
    height = math.max(height, room_min_size)

    -- Calculate center position (IMPORTANT: utilisé par corridors)
    local center_row = partition.bounds.row_min + padding + math.floor(height / 2)
    local center_col = partition.bounds.col_min + padding + math.floor(width / 2)

    -- Seed unique par room pour reproductibilité
    -- Utilise room ID avec petit multiplicateur pour éviter overflow
    local noise_seed = room.id * 137  -- Nombre premier petit

    -- Calculate starting position
    local start_row = center_row - math.floor(height / 2)
    local start_col = center_col - math.floor(width / 2)

    -- Fill cells avec déformation organique
    local cells_rect = width * height  -- Cellules si rectangle complet

    for row = start_row, start_row + height - 1 do
        for col = start_col, start_col + width - 1 do
            local include_cell = true

            -- Appliquer déformation organique si activée
            if ORGANIC_ENABLED then
                include_cell = is_cell_in_organic_room(
                    row, col,
                    center_row, center_col,
                    width, height,
                    noise_seed
                )
            end

            -- Ajouter cellule seulement si test passé
            if include_cell then
                table.insert(cells, {row, col})
            end
        end
    end

    -- Stocker stats organiques pour debug (avec validation stricte)
    local actual_cells = #cells
    if cells_rect and cells_rect > 0 and actual_cells >= 0 then
        room.organic_rect_cells = cells_rect
        room.organic_actual_cells = actual_cells
        room.organic_exclusion_pct = math.floor(((cells_rect - actual_cells) / cells_rect) * 1000) / 10
    end

    -- Update room properties
    room.width = width
    room.height = height
    room.center_row = center_row  -- IMPORTANT: utilisé par corridors
    room.center_col = center_col  -- IMPORTANT: utilisé par corridors
    room.cells = cells

    -- Initialize doors array (will be filled by corridor generator)
    room.doors = {}
end

-- Create room in partition
local function create_room_in_partition(partition, grid)
    local room_id = get_next_room_id()

    local room = {
        id = room_id,
        partition_id = partition.id,
        center_row = 0,  -- Will be calculated
        center_col = 0,  -- Will be calculated
        width = 0,       -- Will be calculated
        height = 0,      -- Will be calculated
        shape = "rectangle",
        room_type = "normal",  -- Default, will be assigned later
        cells = {},
        connections = {},  -- Room IDs connected to this room
        doors = {}         -- Door positions {row, col, direction}
    }

    -- Choose shape and fill cells
    room.shape = choose_room_shape(0, 0)  -- Dimensions don't matter for Phase 1

    if room.shape == "rectangle" then
        fill_rectangular_room_cells(room, partition)
    end
    -- Phase 2: Add L, cross, T shapes

    return room
end

-- Find the most central room (for hub placement)
local function find_most_central_room(rooms, grid_size)
    local center_row = grid_size / 2
    local center_col = grid_size / 2

    local best_room = nil
    local best_distance = math.huge

    for _, room in ipairs(rooms) do
        local dx = room.center_col - center_col
        local dy = room.center_row - center_row
        local distance = math.sqrt(dx * dx + dy * dy)

        if distance < best_distance then
            best_distance = distance
            best_room = room
        end
    end

    return best_room
end

-- Find largest room (for hub if not central)
local function find_largest_room(rooms, exclude_ids)
    exclude_ids = exclude_ids or {}

    local best_room = nil
    local best_area = 0

    for _, room in ipairs(rooms) do
        local is_excluded = false
        for _, excluded_id in ipairs(exclude_ids) do
            if room.id == excluded_id then
                is_excluded = true
                break
            end
        end

        if not is_excluded then
            local area = room.width * room.height
            if area > best_area then
                best_area = area
                best_room = room
            end
        end
    end

    return best_room
end

-- Find N largest rooms (for arenas)
local function find_largest_rooms(rooms, count, exclude_ids)
    exclude_ids = exclude_ids or {}

    local available_rooms = {}
    for _, room in ipairs(rooms) do
        local is_excluded = false
        for _, excluded_id in ipairs(exclude_ids) do
            if room.id == excluded_id then
                is_excluded = true
                break
            end
        end

        if not is_excluded then
            table.insert(available_rooms, room)
        end
    end

    -- Sort by area (descending)
    table.sort(available_rooms, function(a, b)
        return (a.width * a.height) > (b.width * b.height)
    end)

    -- Take top N
    local result = {}
    for i = 1, math.min(count, #available_rooms) do
        table.insert(result, available_rooms[i])
    end

    return result
end

-- =============================================================================
-- PUBLIC API
-- =============================================================================

-- Create rooms from BSP tree
-- bsp_root: Root BSPNode
-- grid: Grid array (for marking cells)
-- Returns: Array of rooms
function RoomGenerator.create_rooms(bsp_root, grid, padding_min, padding_max, min_size)
    reset_room_counter()

    room_padding_min = padding_min or Constants.ROOM_PADDING_MIN
    room_padding_max = padding_max or Constants.ROOM_PADDING_MAX
    if room_padding_max < room_padding_min then
        room_padding_max = room_padding_min
    end
    room_min_size = min_size or Constants.ROOM_MIN_SIZE

    print("[ROOMS] Creating rooms from BSP tree (padding=" ..
          room_padding_min .. "-" .. room_padding_max ..
          ", min_size=" .. room_min_size .. ")...")

    -- Collect leaf nodes
    local leaves = BSPGenerator.collect_leaf_nodes(bsp_root)

    -- Create rooms in each leaf
    local rooms = {}
    for _, leaf in ipairs(leaves) do
        local room = create_room_in_partition(leaf, grid)
        leaf.room = room  -- Attach room to leaf node
        table.insert(rooms, room)
    end

    print("[ROOMS] Created " .. #rooms .. " rooms")

    -- Afficher stats organiques si activé
    if ORGANIC_ENABLED and #rooms > 0 then
        local total_rect = 0
        local total_actual = 0
        local room_count = 0

        for _, room in ipairs(rooms) do
            if room.organic_rect_cells and room.organic_actual_cells then
                local rect = room.organic_rect_cells
                local actual = room.organic_actual_cells
                -- Validation : vérifier que ce sont bien des nombres
                if type(rect) == "number" and type(actual) == "number"
                   and rect > 0 and rect < 10000 and actual >= 0 and actual <= rect then
                    total_rect = total_rect + rect
                    total_actual = total_actual + actual
                    room_count = room_count + 1
                end
            end
        end

        if total_rect > 0 and room_count > 0 then
            local excluded = total_rect - total_actual
            local pct = math.floor((excluded / total_rect) * 1000) / 10  -- 1 décimale
            print("[ROOMS] Organic: " .. total_actual .. "/" .. total_rect ..
                  " cells (" .. pct .. " pct excluded, " .. room_count .. " rooms)")
        end
    end

    return rooms
end

-- Assign room types based on connectivity and size
-- rooms: Array of rooms
-- Note: Connections must be filled by corridor generator first
function RoomGenerator.assign_room_types(rooms, grid_size)
    print("[ROOMS] Assigning room types...")

    -- 1. Hub: Most central room or largest room
    local hub = find_most_central_room(rooms, grid_size)
    if hub then
        hub.room_type = "hub"
        print("[ROOMS] Hub assigned: Room #" .. hub.id)
    end

    -- 2. Arenas: Largest rooms (excluding hub)
    local arena_count = Constants.ROOM_ARENA_COUNT
    local arenas = find_largest_rooms(rooms, arena_count, hub and {hub.id} or {})
    for _, room in ipairs(arenas) do
        room.room_type = "arena"
    end
    print("[ROOMS] Assigned " .. #arenas .. " arena rooms")

    -- 3. Chokepoints: Rooms with 1-2 connections
    local chokepoint_count = 0
    for _, room in ipairs(rooms) do
        if room.room_type == "normal" and #room.connections <= 2 then
            room.room_type = "chokepoint"
            chokepoint_count = chokepoint_count + 1
        end
    end
    print("[ROOMS] Assigned " .. chokepoint_count .. " chokepoint rooms")

    -- 4. Junctions: Rooms with 3+ connections
    local junction_count = 0
    for _, room in ipairs(rooms) do
        if room.room_type == "normal" and #room.connections >= 3 then
            room.room_type = "junction"
            junction_count = junction_count + 1
        end
    end
    print("[ROOMS] Assigned " .. junction_count .. " junction rooms")

    -- 5. Dead-ends: Terminal rooms with 1 connection (50pct chance)
    local dead_end_count = 0
    for _, room in ipairs(rooms) do
        if room.room_type == "normal" and #room.connections == 1 then
            if math.random() < Constants.ROOM_DEAD_END_CHANCE then
                room.room_type = "dead_end"
                dead_end_count = dead_end_count + 1
            end
        end
    end
    print("[ROOMS] Assigned " .. dead_end_count .. " dead-end rooms")

    -- Count remaining normal rooms
    local normal_count = 0
    for _, room in ipairs(rooms) do
        if room.room_type == "normal" then
            normal_count = normal_count + 1
        end
    end
    print("[ROOMS] Remaining normal rooms: " .. normal_count)
end

-- Find room by type
-- rooms: Array of rooms
-- room_type: String type to find
-- Returns: First room with matching type, or nil
function RoomGenerator.find_room_by_type(rooms, room_type)
    for _, room in ipairs(rooms) do
        if room.room_type == room_type then
            return room
        end
    end
    return nil
end

-- Mark grid cells for rooms
-- rooms: Array of rooms
-- grid: Grid array
-- cell_type: Cell type constant (e.g., CELL_BASE from proc-gen.lua)
function RoomGenerator.mark_grid_cells(rooms, grid, cell_type)
    for _, room in ipairs(rooms) do
        for _, cell in ipairs(room.cells) do
            local row, col = cell[1], cell[2]
            if row >= 1 and row <= #grid and col >= 1 and col <= #grid[row] then
                grid[row][col] = cell_type
            end
        end
    end
    print("[ROOMS] Marked " .. room_id_counter .. " rooms on grid")
end

-- Debug: Print room information
function RoomGenerator.print_room_info(room)
    local info = "Room #" .. room.id ..
          " type=" .. room.room_type ..
          " shape=" .. room.shape ..
          " center=[" .. room.center_row .. "," .. room.center_col .. "]" ..
          " size=" .. room.width .. "x" .. room.height ..
          " connections=" .. #room.connections ..
          " cells=" .. #room.cells

    -- Ajouter stats organiques si disponibles
    if room.organic_rect_cells and room.organic_actual_cells then
        local rect = room.organic_rect_cells
        local actual = room.organic_actual_cells
        local pct = room.organic_exclusion_pct or 0
        -- Validation des nombres avant affichage
        if type(rect) == "number" and type(actual) == "number" and type(pct) == "number" then
            info = info .. " organic=" .. actual .. "/" .. rect .. " (" .. pct .. " excluded)"
        end
    end

    print(info)
end

print("[ROOM GENERATOR] Loaded successfully")
