--[[
    systems/proc-gen-corridors.lua

    Corridor generation and connectivity system

    Features:
    - BSP tree-based corridor generation
    - L-shaped corridors between rooms
    - Secondary loop connections
    - Hub radial connections
    - Grid cell marking for corridors

    Usage:
    local corridors = CorridorGenerator.generate(bsp_root, rooms)
    CorridorGenerator.add_secondary_loops(rooms, corridors, loop_count)
--]]

CorridorGenerator = {}

-- =============================================================================
-- LOCAL STATE
-- =============================================================================

local corridor_id_counter = 0

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

-- Generate unique corridor ID
local function get_next_corridor_id()
    corridor_id_counter = corridor_id_counter + 1
    return corridor_id_counter
end

-- Reset corridor ID counter
local function reset_corridor_counter()
    corridor_id_counter = 0
end

-- Calculate distance between two rooms
local function distance_between_rooms(room_a, room_b)
    local dx = room_b.center_col - room_a.center_col
    local dy = room_b.center_row - room_a.center_row
    return math.sqrt(dx * dx + dy * dy)
end

-- Find closest room pair between two partition groups
local function find_closest_pair(left_rooms, right_rooms)
    local best_room_a = nil
    local best_room_b = nil
    local best_distance = math.huge

    for _, room_a in ipairs(left_rooms) do
        for _, room_b in ipairs(right_rooms) do
            local distance = distance_between_rooms(room_a, room_b)
            if distance < best_distance then
                best_distance = distance
                best_room_a = room_a
                best_room_b = room_b
            end
        end
    end

    return best_room_a, best_room_b
end

-- Find closest edge point from room_a towards room_b
local function find_closest_edge_point(room_a, room_b)
    local target_row = room_b.center_row
    local target_col = room_b.center_col

    -- Determine which edge of room_a is closest to room_b
    local dx = target_col - room_a.center_col
    local dy = target_row - room_a.center_row

    local edge_row = room_a.center_row
    local edge_col = room_a.center_col

    -- Prefer horizontal or vertical based on distance
    if math.abs(dx) > math.abs(dy) then
        -- Horizontal distance is greater
        if dx > 0 then
            -- room_b is to the right
            edge_col = room_a.center_col + math.floor(room_a.width / 2)
        else
            -- room_b is to the left
            edge_col = room_a.center_col - math.floor(room_a.width / 2)
        end
    else
        -- Vertical distance is greater
        if dy > 0 then
            -- room_b is below
            edge_row = room_a.center_row + math.floor(room_a.height / 2)
        else
            -- room_b is above
            edge_row = room_a.center_row - math.floor(room_a.height / 2)
        end
    end

    return {row = edge_row, col = edge_col}
end

-- =============================================================================
-- CHOKEPOINT CONFIGURATION
-- =============================================================================

local CHOKEPOINT_ENABLED = true
local CHOKEPOINT_WIDTH = 2              -- Largeur au chokepoint (cells)
local CHOKEPOINT_LENGTH_PCT = 0.25      -- Longueur du chokepoint (25% de chaque côté)
local CHOKEPOINT_RANDOM_ENABLED = true  -- Chokepoints aléatoires dans longs corridors
local CHOKEPOINT_RANDOM_MIN_LENGTH = 12 -- Longueur min pour chokepoint aléatoire
local CHOKEPOINT_RANDOM_CHANCE = 0.5    -- 50% de chance
local CHOKEPOINT_RANDOM_WIDTH_PCT = 0.1 -- Largeur du chokepoint aléatoire (10% du segment)

-- Calcule la largeur selon la position (avec chokepoints aux extrémités et optionnellement au milieu)
-- progress: 0.0 à 1.0 (0 = début, 1 = fin)
-- max_width: largeur maximale au milieu
-- segment_length: longueur totale du segment
-- random_seed: seed pour déterminer si chokepoint aléatoire
local function get_width_with_chokepoint(progress, max_width, segment_length, random_seed)
    if not CHOKEPOINT_ENABLED then
        return max_width
    end

    segment_length = segment_length or 0
    random_seed = random_seed or 0

    -- Aux extrémités (premier et dernier 25%): largeur réduite
    if progress < CHOKEPOINT_LENGTH_PCT then
        -- Transition smooth du chokepoint vers largeur normale
        local t = progress / CHOKEPOINT_LENGTH_PCT  -- 0 à 1
        return math.floor(CHOKEPOINT_WIDTH + (max_width - CHOKEPOINT_WIDTH) * t)
    elseif progress > (1.0 - CHOKEPOINT_LENGTH_PCT) then
        -- Transition smooth de largeur normale vers chokepoint
        local t = (1.0 - progress) / CHOKEPOINT_LENGTH_PCT  -- 1 à 0
        return math.floor(CHOKEPOINT_WIDTH + (max_width - CHOKEPOINT_WIDTH) * t)
    else
        -- Milieu: vérifier si chokepoint aléatoire
        if CHOKEPOINT_RANDOM_ENABLED and segment_length >= CHOKEPOINT_RANDOM_MIN_LENGTH then
            -- Déterminer si ce segment a un chokepoint aléatoire (basé sur seed)
            local has_random = ((random_seed % 100) / 100.0) < CHOKEPOINT_RANDOM_CHANCE

            if has_random then
                -- Chokepoint au milieu (autour de 0.5)
                local dist_from_center = math.abs(progress - 0.5)
                if dist_from_center < CHOKEPOINT_RANDOM_WIDTH_PCT then
                    -- Transition smooth
                    local t = dist_from_center / CHOKEPOINT_RANDOM_WIDTH_PCT  -- 0 au centre, 1 aux bords
                    return math.floor(CHOKEPOINT_WIDTH + (max_width - CHOKEPOINT_WIDTH) * t)
                end
            end
        end

        -- Pas de chokepoint aléatoire: largeur normale
        return max_width
    end
end

-- Add horizontal corridor segment (avec chokepoints aux extrémités et aléatoires)
local function add_horizontal_segment(cells, from_col, to_col, row, width, segment_id)
    local start_col = math.min(from_col, to_col)
    local end_col = math.max(from_col, to_col)
    local length = end_col - start_col + 1
    segment_id = segment_id or 0

    for col = start_col, end_col do
        -- Calculer progression (0.0 à 1.0)
        local progress = (col - start_col) / math.max(1, length - 1)
        local current_width = get_width_with_chokepoint(progress, width, length, segment_id)

        for w = 0, current_width - 1 do
            table.insert(cells, {row + w, col})
        end
    end
end

-- Add vertical corridor segment (avec chokepoints aux extrémités et aléatoires)
local function add_vertical_segment(cells, from_row, to_row, col, width, segment_id)
    local start_row = math.min(from_row, to_row)
    local end_row = math.max(from_row, to_row)
    local length = end_row - start_row + 1
    segment_id = segment_id or 0

    for row = start_row, end_row do
        -- Calculer progression (0.0 à 1.0)
        local progress = (row - start_row) / math.max(1, length - 1)
        local current_width = get_width_with_chokepoint(progress, width, length, segment_id)

        for w = 0, current_width - 1 do
            table.insert(cells, {row, col + w})
        end
    end
end

-- Create L-shaped corridor between two rooms
local function create_L_corridor(room_a, room_b, width)
    local corridor_id = get_next_corridor_id()

    -- Find door positions (edge points)
    local door_a = find_closest_edge_point(room_a, room_b)
    local door_b = find_closest_edge_point(room_b, room_a)

    -- Create L-shape path
    local cells = {}
    local bend_points = {}

    -- Determine L-shape direction
    local use_horizontal_first = math.random() < 0.5

    if use_horizontal_first then
        -- Horizontal then vertical
        add_horizontal_segment(cells, door_a.col, door_b.col, door_a.row, width, corridor_id * 2)
        table.insert(bend_points, {row = door_a.row, col = door_b.col})
        add_vertical_segment(cells, door_a.row, door_b.row, door_b.col, width, corridor_id * 2 + 1)
    else
        -- Vertical then horizontal
        add_vertical_segment(cells, door_a.row, door_b.row, door_a.col, width, corridor_id * 2)
        table.insert(bend_points, {row = door_b.row, col = door_a.col})
        add_horizontal_segment(cells, door_a.col, door_b.col, door_b.row, width, corridor_id * 2 + 1)
    end

    -- Create corridor object
    local corridor = {
        id = corridor_id,
        room_a_id = room_a.id,
        room_b_id = room_b.id,
        cells = cells,
        width = width,
        bend_points = bend_points,
        corridor_type = "main"
    }

    -- Add doors to rooms
    table.insert(room_a.doors, {row = door_a.row, col = door_a.col, direction = "auto"})
    table.insert(room_b.doors, {row = door_b.row, col = door_b.col, direction = "auto"})

    -- Add connections to rooms
    table.insert(room_a.connections, room_b.id)
    table.insert(room_b.connections, room_a.id)

    return corridor
end

-- Collect all rooms from a BSP subtree
local function collect_rooms_from_node(node)
    local rooms = {}

    local function traverse(n)
        if n.is_leaf and n.room then
            table.insert(rooms, n.room)
        else
            if n.left_child then traverse(n.left_child) end
            if n.right_child then traverse(n.right_child) end
        end
    end

    traverse(node)
    return rooms
end

-- Traverse BSP tree and create corridors between siblings
local function traverse_bsp_for_corridors(node, corridors, width)
    if node.is_leaf then
        return
    end

    -- Recurse on children first
    if node.left_child then
        traverse_bsp_for_corridors(node.left_child, corridors, width)
    end
    if node.right_child then
        traverse_bsp_for_corridors(node.right_child, corridors, width)
    end

    -- Connect rooms from left and right partitions
    local left_rooms = collect_rooms_from_node(node.left_child)
    local right_rooms = collect_rooms_from_node(node.right_child)

    if #left_rooms > 0 and #right_rooms > 0 then
        local room_a, room_b = find_closest_pair(left_rooms, right_rooms)

        if room_a and room_b then
            local corridor = create_L_corridor(room_a, room_b, width)
            table.insert(corridors, corridor)
        end
    end
end

-- =============================================================================
-- PUBLIC API
-- =============================================================================

-- Generate corridors from BSP tree
-- bsp_root: Root BSPNode
-- Returns: Array of corridors
function CorridorGenerator.generate(bsp_root, default_width)
    reset_corridor_counter()

    default_width = default_width or 3

    print("[CORRIDORS] Generating corridors from BSP tree (width=" .. default_width .. ")...")

    local corridors = {}

    -- Traverse BSP tree and connect sibling partitions
    traverse_bsp_for_corridors(bsp_root, corridors, default_width)

    print("[CORRIDORS] Generated " .. #corridors .. " main corridors")

    return corridors
end

-- Add secondary loop connections for exploration variety
-- rooms: Array of rooms
-- corridors: Array of corridors (will be modified)
-- loop_count: Number of extra connections to add
function CorridorGenerator.add_secondary_loops(rooms, corridors, loop_count)
    print("[CORRIDORS] Adding " .. loop_count .. " secondary loop connections...")

    local added_count = 0

    for i = 1, loop_count do
        -- Pick two random rooms that aren't already connected
        local room_a = rooms[math.random(1, #rooms)]
        local room_b = rooms[math.random(1, #rooms)]

        -- Check if already connected
        local already_connected = false
        for _, connection_id in ipairs(room_a.connections) do
            if connection_id == room_b.id then
                already_connected = true
                break
            end
        end

        if not already_connected and room_a.id ~= room_b.id then
            -- Create secondary corridor (narrower for variety)
            local width = math.random(Constants.CORRIDOR_WIDTH_MIN, Constants.CORRIDOR_WIDTH_MAX)
            local corridor = create_L_corridor(room_a, room_b, width)
            corridor.corridor_type = "secondary"
            table.insert(corridors, corridor)
            added_count = added_count + 1
        end
    end

    print("[CORRIDORS] Added " .. added_count .. " secondary corridors")
end

-- Add radial connections from hub to nearest rooms
-- hub: Hub room
-- rooms: Array of all rooms
-- corridors: Array of corridors (will be modified)
-- connection_count: Number of radial connections
function CorridorGenerator.add_hub_radial_connections(hub, rooms, corridors, connection_count)
    if not hub then
        print("[CORRIDORS] No hub room found, skipping radial connections")
        return
    end

    print("[CORRIDORS] Adding " .. connection_count .. " radial connections from hub...")

    -- Find nearest rooms to hub
    local room_distances = {}
    for _, room in ipairs(rooms) do
        if room.id ~= hub.id then
            local distance = distance_between_rooms(hub, room)
            table.insert(room_distances, {room = room, distance = distance})
        end
    end

    -- Sort by distance
    table.sort(room_distances, function(a, b) return a.distance < b.distance end)

    -- Connect to nearest N rooms (skip if already connected)
    local added_count = 0
    for i = 1, math.min(connection_count, #room_distances) do
        local target_room = room_distances[i].room

        -- Check if already connected
        local already_connected = false
        for _, connection_id in ipairs(hub.connections) do
            if connection_id == target_room.id then
                already_connected = true
                break
            end
        end

        if not already_connected then
            -- Create wide corridor from hub
            local width = Constants.CORRIDOR_WIDTH_MAX
            local corridor = create_L_corridor(hub, target_room, width)
            corridor.corridor_type = "hub_radial"
            table.insert(corridors, corridor)
            added_count = added_count + 1
        end
    end

    print("[CORRIDORS] Added " .. added_count .. " hub radial corridors")
end

-- Mark grid cells for corridors
-- corridors: Array of corridors
-- grid: Grid array
-- cell_type: Cell type constant (e.g., CELL_ROAD from proc-gen.lua)
function CorridorGenerator.mark_grid_cells(corridors, grid, cell_type)
    for _, corridor in ipairs(corridors) do
        for _, cell in ipairs(corridor.cells) do
            local row, col = cell[1], cell[2]
            if row >= 1 and row <= #grid and col >= 1 and col <= #grid[row] then
                grid[row][col] = cell_type
            end
        end
    end
    print("[CORRIDORS] Marked " .. corridor_id_counter .. " corridors on grid")
end

-- Debug: Print corridor information
function CorridorGenerator.print_corridor_info(corridor)
    print("Corridor #" .. corridor.id ..
          " type=" .. corridor.corridor_type ..
          " connects Room #" .. corridor.room_a_id .. " <-> Room #" .. corridor.room_b_id ..
          " width=" .. corridor.width ..
          " cells=" .. #corridor.cells)
end

print("[CORRIDOR GENERATOR] Loaded successfully")
