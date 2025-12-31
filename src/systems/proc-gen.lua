--[[
    systems/proc-gen.lua

    Procedural terrain generation system with organic base placement

    Features:
    - Organic base placement with zone-based distribution
    - Road network connecting bases (MST algorithm)
    - Entrances from map edges connected to network
    - Forest filling empty space
    - Support for multiple visual themes (summer, winter, evil)
--]]

ProcGen = {}

-- =============================================================================
-- CONSTANTS
-- =============================================================================

local CELL_SIZE = 128  -- Size of each grid cell in world units
local MAP_SIZE = 0
local GRID_SIZE = 0
local MAP_WIDTH = 0
local MAP_HEIGHT = 0
local MAP_MIN_X = 0
local MAP_MIN_Y = 0
local BASE_REFERENCE_GRID_SIZE = 180  -- Reference size used by config base counts
local current_road_width = nil

-- Cell types (bitflags for future expansion)
local CELL_EMPTY = 0
local CELL_BASE = 1          -- Base areas (walkable, no destructibles)
local CELL_ROAD = 2          -- Roads connecting bases
local CELL_WALL = 4          -- Walls around bases/roads
local CELL_ENTRANCE = 8      -- Entrance pathways from map edges (clear)
local CELL_FOREST = 16       -- Forest blocking areas (filled with trees)

-- =============================================================================
-- STATE
-- =============================================================================

local grid = {}  -- 2D array of cell types
local bases = {}  -- List of placed bases {size, center_row, center_col, center_x, center_y, id, connections}
local roads = {}  -- List of roads {base_a_id, base_b_id, cells}
local entrances = {}  -- List of entrance positions {row, col, direction, world_x, world_y, spawn_angle, id}
local entrance_connections = {}  -- List of entrance-to-base connections {entrance_id, entrance_index, base_id, cells}
local entrance_links = {}  -- List of entrance-to-entrance connections {entrance_a_id, entrance_b_id, cells}
local destructible_count = 0

-- =============================================================================
-- GRID MANAGEMENT
-- =============================================================================

-- Initialize map dimensions based on runtime map bounds
local function initialize_map_dimensions()
    local world = GetWorldBounds()
    local min_x = GetRectMinX(world)
    local max_x = GetRectMaxX(world)
    local min_y = GetRectMinY(world)
    local max_y = GetRectMaxY(world)

    MAP_WIDTH = max_x - min_x
    MAP_HEIGHT = max_y - min_y
    MAP_SIZE = math.min(MAP_WIDTH, MAP_HEIGHT)
    GRID_SIZE = math.floor(MAP_SIZE / CELL_SIZE)
    MAP_MIN_X = min_x
    MAP_MIN_Y = min_y

    print("[PROCGEN] Map bounds: " ..
          math.floor(MAP_WIDTH) .. "x" .. math.floor(MAP_HEIGHT) ..
          " -> grid " .. GRID_SIZE .. "x" .. GRID_SIZE)
end

-- Initialize empty grid
local function initialize_grid()
    grid = {}
    for row = 1, GRID_SIZE do
        grid[row] = {}
        for col = 1, GRID_SIZE do
            grid[row][col] = CELL_EMPTY
        end
    end
    print("[PROCGEN] Grid initialized: " .. GRID_SIZE .. "x" .. GRID_SIZE)
end

-- Check if cell is valid and type matches
local function is_cell(row, col, cell_type)
    if row < 1 or row > GRID_SIZE or col < 1 or col > GRID_SIZE then
        return false
    end
    return grid[row][col] == cell_type
end

-- Set cell type
local function set_cell(row, col, cell_type)
    if row >= 1 and row <= GRID_SIZE and col >= 1 and col <= GRID_SIZE then
        grid[row][col] = cell_type
    end
end

-- Get cell type (safe)
local function get_cell(row, col)
    if row < 1 or row > GRID_SIZE or col < 1 or col > GRID_SIZE then
        return nil
    end
    return grid[row][col]
end

-- =============================================================================
-- UTILITY FUNCTIONS
-- =============================================================================

-- Convert grid coordinates to world coordinates
local function grid_to_world(row, col)
    local x = MAP_MIN_X + (col - 0.5) * CELL_SIZE
    local y = MAP_MIN_Y + (row - 0.5) * CELL_SIZE
    return x, y
end

-- Calculate distance between two grid positions
local function calculate_distance(pos_a, pos_b)
    local dr = pos_a.row - pos_b.row
    local dc = pos_a.col - pos_b.col
    return math.sqrt(dr * dr + dc * dc)
end

-- Scale base counts based on current map size
local function scale_base_counts(base_counts)
    local grid_area = GRID_SIZE * GRID_SIZE
    local ref_area = BASE_REFERENCE_GRID_SIZE * BASE_REFERENCE_GRID_SIZE
    local scale = grid_area / ref_area

    local function scaled(value)
        if not value or value <= 0 then
            return 0
        end
        return math.max(1, math.floor(value * scale + 0.5))
    end

    return {
        small = scaled(base_counts.small),
        medium = scaled(base_counts.medium),
        large = scaled(base_counts.large)
    }
end

-- Simple noise function for organic base deformation
local noise_seed = 0  -- Will be initialized at generation time
local function simple_noise(x, y)
    -- Simple pseudo-random noise based on position
    local n = x * 374761393 + y * 668265263
    n = (n ~ (n >> 13)) * 1274126177 + noise_seed
    return (n & 0x7fffffff) / 0x7fffffff
end

-- Initialize random seed for this generation
local function initialize_random_seed()
    -- Use os.time() if available, otherwise use a random value
    local time_seed
    if os and os.time then
        time_seed = os.time()
    else
        -- Fallback: use a random value based on previous state
        time_seed = math.random(1, 999999999)
    end

    math.randomseed(time_seed)
    noise_seed = math.random(1, 999999999)
    print("[PROCGEN] Random seed initialized: " .. time_seed .. " (noise seed: " .. noise_seed .. ")")
end

-- Divide map into zones for organic distribution
local function divide_into_zones(grid_size, zone_count)
    local zone_size = math.floor(grid_size / math.sqrt(zone_count))
    local zones = {}

    local zone_id = 1
    for zone_row = 0, math.sqrt(zone_count) - 1 do
        for zone_col = 0, math.sqrt(zone_count) - 1 do
            table.insert(zones, {
                id = zone_id,
                row_start = zone_row * zone_size + 1,
                row_end = math.min((zone_row + 1) * zone_size, grid_size),
                col_start = zone_col * zone_size + 1,
                col_end = math.min((zone_col + 1) * zone_size, grid_size),
                bases = 0  -- Count bases in this zone
            })
            zone_id = zone_id + 1
        end
    end

    return zones
end

-- Pick a zone with the fewest bases (to keep distribution even)
local function pick_zone_for_base(zones)
    local total_weight = 0
    local weights = {}

    for i, zone in ipairs(zones) do
        local weight = 1 / (1 + zone.bases)
        weights[i] = weight
        total_weight = total_weight + weight
    end

    local roll = math.random() * total_weight
    local cumulative = 0
    for i, zone in ipairs(zones) do
        cumulative = cumulative + weights[i]
        if roll <= cumulative then
            return zone
        end
    end

    return zones[#zones]
end

-- =============================================================================
-- BASE PLACEMENT
-- =============================================================================

-- Check if base area is free (collision detection)
local function can_place_base(center_row, center_col, size)
    local half_size = math.floor(size / 2)

    -- Check circular area is within bounds and free (with safety margin)
    for row = center_row - half_size, center_row + half_size do
        for col = center_col - half_size, center_col + half_size do
            -- Calculate normalized distance from center
            local dist_from_center = math.sqrt(
                ((row - center_row) / half_size) ^ 2 +
                ((col - center_col) / half_size) ^ 2
            )

            -- Only check cells within circular boundary (with 20 percent safety margin)
            if dist_from_center <= 1.2 then
                if row < 1 or row > GRID_SIZE or col < 1 or col > GRID_SIZE then
                    return false
                end
                if grid[row][col] ~= CELL_EMPTY then
                    return false
                end
            end
        end
    end

    -- Check minimum distance from existing bases
    local min_spacing = Constants.BASE_MIN_SPACING
    for _, existing_base in ipairs(bases) do
        local dist = calculate_distance(
            {row = center_row, col = center_col},
            {row = existing_base.center_row, col = existing_base.center_col}
        )

        if dist < min_spacing then
            return false
        end
    end

    return true
end

-- Place base on grid
local function place_base(center_row, center_col, size_cells, size_name, base_id)
    local half_size = math.floor(size_cells / 2)
    local irregularity = 2  -- ±2 cells of deformation
    local marked_cells = {}

    -- Mark grid cells as BASE with circular, irregular shape
    for row = center_row - half_size, center_row + half_size do
        for col = center_col - half_size, center_col + half_size do
            -- Calculate normalized distance from center (0 = center, 1 = edge)
            local dist_from_center = math.sqrt(
                ((row - center_row) / half_size) ^ 2 +
                ((col - center_col) / half_size) ^ 2
            )

            -- Apply noise to create irregular edges
            if dist_from_center <= 1.0 then
                local noise_val = simple_noise(row, col)
                local threshold = 1.0 + (noise_val - 0.5) * (irregularity / half_size)

                if dist_from_center <= threshold then
                    set_cell(row, col, CELL_BASE)
                    table.insert(marked_cells, {row = row, col = col})
                end
            end
        end
    end

    -- Calculate world coordinates
    local world_x, world_y = grid_to_world(center_row, center_col)

    -- Store base metadata
    table.insert(bases, {
        id = base_id,
        size = size_name,
        size_cells = size_cells,
        center_row = center_row,
        center_col = center_col,
        center_x = world_x,
        center_y = world_y,
        connections = 0  -- Will be incremented when roads are added
    })

    return true
end

-- Place bases organically using zone system
local function place_bases_organic(base_counts)
    local total_bases = base_counts.small + base_counts.medium + base_counts.large
    print("[PROCGEN] Placing " .. total_bases .. " bases (" ..
          base_counts.small .. " small, " ..
          base_counts.medium .. " medium, " ..
          base_counts.large .. " large)")

    -- Divide map into zones (4x4 = 16 zones for good distribution)
    local zones = divide_into_zones(GRID_SIZE, 16)

    -- PHASE 2: Force place central hub FIRST
    local center_row = math.floor(GRID_SIZE / 2)
    local center_col = math.floor(GRID_SIZE / 2)

    print("[PROCGEN] Placing central hub at (" .. center_row .. ", " .. center_col .. ")")
    place_base(center_row, center_col, Constants.BASE_SIZE_HUB, "hub", 1)
    bases[1].is_hub = true
    bases[1].connections = 0

    local base_id = 2  -- Regular bases start from ID 2
    local total_attempts = 0
    local max_attempts_per_base = 800

    -- Place bases in order: large → medium → small
    local placement_queue = {}

    -- Add large bases
    for i = 1, base_counts.large do
        table.insert(placement_queue, {
            size_cells = Constants.BASE_SIZE_LARGE,
            size_name = "large"
        })
    end

    -- Add medium bases
    for i = 1, base_counts.medium do
        table.insert(placement_queue, {
            size_cells = Constants.BASE_SIZE_MEDIUM,
            size_name = "medium"
        })
    end

    -- Add small bases
    for i = 1, base_counts.small do
        table.insert(placement_queue, {
            size_cells = Constants.BASE_SIZE_SMALL,
            size_name = "small"
        })
    end

    local function try_place_base(size_cells, size_name)
        local attempts = 0

        while attempts < max_attempts_per_base do
            attempts = attempts + 1
            total_attempts = total_attempts + 1

            local zone = pick_zone_for_base(zones)
            local margin = Constants.BASE_EDGE_MARGIN
            local row_min = math.max(zone.row_start + margin, 1)
            local row_max = math.min(zone.row_end - margin, GRID_SIZE)
            local col_min = math.max(zone.col_start + margin, 1)
            local col_max = math.min(zone.col_end - margin, GRID_SIZE)

            if row_min > row_max then
                row_min = zone.row_start
                row_max = zone.row_end
            end
            if col_min > col_max then
                col_min = zone.col_start
                col_max = zone.col_end
            end

            local row = math.random(row_min, row_max)
            local col = math.random(col_min, col_max)

            if can_place_base(row, col, size_cells) then
                place_base(row, col, size_cells, size_name, base_id)
                zone.bases = zone.bases + 1
                base_id = base_id + 1
                return true
            end
        end

        return false
    end

    -- Place each base (with size fallback if space is tight)
    for _, base_spec in ipairs(placement_queue) do
        local placed = try_place_base(base_spec.size_cells, base_spec.size_name)

        if not placed and base_spec.size_name == "large" then
            print("[PROCGEN] Falling back: large -> medium for base #" .. base_id)
            placed = try_place_base(Constants.BASE_SIZE_MEDIUM, "medium")
        end

        if not placed and base_spec.size_name ~= "small" then
            print("[PROCGEN] Falling back: " .. base_spec.size_name .. " -> small for base #" .. base_id)
            placed = try_place_base(Constants.BASE_SIZE_SMALL, "small")
        end

        if not placed then
            print("[PROCGEN] WARNING: Failed to place " .. base_spec.size_name .. " base after " .. max_attempts_per_base .. " attempts")
        end
    end

    print("[PROCGEN] Placed " .. #bases .. "/" .. total_bases .. " bases (" .. total_attempts .. " attempts)")
end

-- =============================================================================
-- ROAD NETWORK GENERATION (MST)
-- =============================================================================

-- Catmull-Rom spline interpolation for smooth curves
local function catmull_rom_interpolate(p0, p1, p2, p3, t)
    local t2 = t * t
    local t3 = t2 * t

    local row = 0.5 * (
        (2 * p1.row) +
        (-p0.row + p2.row) * t +
        (2*p0.row - 5*p1.row + 4*p2.row - p3.row) * t2 +
        (-p0.row + 3*p1.row - 3*p2.row + p3.row) * t3
    )

    local col = 0.5 * (
        (2 * p1.col) +
        (-p0.col + p2.col) * t +
        (2*p0.col - 5*p1.col + 4*p2.col - p3.col) * t2 +
        (-p0.col + 3*p1.col - 3*p2.col + p3.col) * t3
    )

    return {row = math.floor(row + 0.5), col = math.floor(col + 0.5)}
end

-- Create curved road between two bases using Catmull-Rom splines
local function create_road(base_a, base_b)
    local r1, c1 = base_a.center_row, base_a.center_col
    local r2, c2 = base_b.center_row, base_b.center_col
    local dr = r2 - r1
    local dc = c2 - c1

    local road_cells = {}

    -- Define Catmull-Rom control points for smooth curve
    local p0 = {row = r1, col = c1}
    local p1 = {row = r1 + dr * 0.3, col = c1 + dc * 0.3}
    local p2 = {row = r1 + dr * 0.7, col = c1 + dc * 0.7}
    local p3 = {row = r2, col = c2}

    local samples = 50  -- Number of points to sample along curve
    local max_road_width = math.max(1, math.floor((current_road_width or Constants.ROAD_WIDTH_NORMAL or 3) / 2))

    -- Chokepoint configuration
    local CHOKEPOINT_ENABLED = true
    local CHOKEPOINT_WIDTH = 0  -- Radius (0 = 1 cell total, 1 = 3 cells total)
    local CHOKEPOINT_LENGTH_PCT = 0.2  -- 20% de chaque extrémité

    -- Generate curved path by sampling the spline
    for i = 0, samples do
        local t = i / samples
        local point = catmull_rom_interpolate(p0, p1, p2, p3, t)

        -- Calculer largeur avec chokepoints aux extrémités
        local road_width = max_road_width
        if CHOKEPOINT_ENABLED then
            if t < CHOKEPOINT_LENGTH_PCT then
                -- Début : transition de chokepoint vers largeur normale
                local progress = t / CHOKEPOINT_LENGTH_PCT
                road_width = math.floor(CHOKEPOINT_WIDTH + (max_road_width - CHOKEPOINT_WIDTH) * progress)
            elseif t > (1.0 - CHOKEPOINT_LENGTH_PCT) then
                -- Fin : transition de largeur normale vers chokepoint
                local progress = (1.0 - t) / CHOKEPOINT_LENGTH_PCT
                road_width = math.floor(CHOKEPOINT_WIDTH + (max_road_width - CHOKEPOINT_WIDTH) * progress)
            end
        end

        -- Mark cells with width around the curve point
        for dr_offset = -road_width, road_width do
            for dc_offset = -road_width, road_width do
                local row = point.row + dr_offset
                local col = point.col + dc_offset

                -- Mark empty cells (and carve slightly into bases for connectivity)
                local cell_type = get_cell(row, col)
                if cell_type == CELL_EMPTY or cell_type == CELL_BASE then
                    set_cell(row, col, CELL_ROAD)
                    table.insert(road_cells, {row = row, col = col})
                end
            end
        end
    end

    -- Store road metadata
    table.insert(roads, {
        base_a_id = base_a.id,
        base_b_id = base_b.id,
        cells = road_cells
    })

    -- Increment connection counts
    base_a.connections = base_a.connections + 1
    base_b.connections = base_b.connections + 1
end

-- Get N nearest bases to the central hub
local function get_nearest_bases_to_hub(count)
    local hub = bases[1]
    local candidates = {}

    -- Calculate distance from hub to all other bases
    for i = 2, #bases do
        local base = bases[i]
        local dist = calculate_distance(
            {row = hub.center_row, col = hub.center_col},
            {row = base.center_row, col = base.center_col}
        )
        table.insert(candidates, {base = base, distance = dist})
    end

    -- Sort by distance (ascending)
    table.sort(candidates, function(a, b) return a.distance < b.distance end)

    -- Return the nearest N bases
    local nearest = {}
    for i = 1, math.min(count, #candidates) do
        table.insert(nearest, candidates[i].base)
    end

    return nearest
end

-- Build adjacency list from roads for graph traversal
local function build_adjacency_list()
    local adj = {}

    -- Initialize adjacency list for all bases
    for _, base in ipairs(bases) do
        adj[base.id] = {}
    end

    -- Add edges from roads
    for _, road in ipairs(roads) do
        local id_a = road.base_a_id
        local id_b = road.base_b_id

        -- Add bidirectional edge
        table.insert(adj[id_a], id_b)
        table.insert(adj[id_b], id_a)
    end

    return adj
end

-- Build adjacency list including both bases AND entrances (for full connectivity validation)
local function build_full_adjacency_list()
    local adj = {}

    -- Initialize adjacency list for all bases
    for _, base in ipairs(bases) do
        adj[base.id] = {}
    end

    -- Initialize adjacency list for all entrances (negative IDs)
    for i, entrance in ipairs(entrances) do
        adj[-i] = {}
    end

    -- Add edges from base-to-base roads
    for _, road in ipairs(roads) do
        table.insert(adj[road.base_a_id], road.base_b_id)
        table.insert(adj[road.base_b_id], road.base_a_id)
    end

    -- Add edges from entrance-to-base connections
    for _, conn in ipairs(entrance_connections) do
        table.insert(adj[conn.entrance_id], conn.base_id)
        table.insert(adj[conn.base_id], conn.entrance_id)
    end

    -- Add edges from entrance-to-entrance ring connections
    for _, link in ipairs(entrance_links) do
        table.insert(adj[link.entrance_a_id], link.entrance_b_id)
        table.insert(adj[link.entrance_b_id], link.entrance_a_id)
    end

    return adj
end

-- Validate connectivity using BFS from hub
local function validate_connectivity()
    if #bases < 2 then
        return true, {}  -- Only hub exists, trivially connected
    end

    print("[PROCGEN] Validating connectivity with BFS...")

    -- Build full adjacency list (bases + entrances)
    local adj = build_full_adjacency_list()

    -- BFS from hub (base ID 1)
    local visited = {}
    local queue = {1}  -- Start from hub ID
    local queue_start = 1
    local queue_end = 1
    visited[1] = true

    -- BFS traversal
    while queue_start <= queue_end do
        local current_id = queue[queue_start]
        queue_start = queue_start + 1

        -- Visit all neighbors
        if adj[current_id] then
            for _, neighbor_id in ipairs(adj[current_id]) do
                if not visited[neighbor_id] then
                    visited[neighbor_id] = true
                    queue_end = queue_end + 1
                    queue[queue_end] = neighbor_id
                end
            end
        end
    end

    -- Count visited bases and collect isolated bases
    local visited_count = 0
    local isolated_bases = {}

    for _, base in ipairs(bases) do
        if visited[base.id] then
            visited_count = visited_count + 1
        else
            table.insert(isolated_bases, base)
        end
    end

    print("[PROCGEN] BFS reached " .. visited_count .. "/" .. #bases .. " bases")

    -- Check if all bases are reachable
    if visited_count < #bases then
        print("[PROCGEN] ERROR: Connectivity validation FAILED!")
        print("[PROCGEN] Isolated bases:")

        for _, base in ipairs(isolated_bases) do
            print("[PROCGEN]   - Base #" .. base.id .. " (" .. base.size .. ") at (" ..
                  base.center_row .. ", " .. base.center_col .. ") - NOT REACHABLE")
        end

        return false, isolated_bases
    else
        print("[PROCGEN] SUCCESS: All bases are reachable from hub!")
        return true, {}
    end
end

-- Get list of bases connected to the hub (base ID 1)
local function get_connected_bases_from_hub()
    local adj = build_full_adjacency_list()
    local visited = {}
    local queue = {1}
    local queue_start = 1
    local queue_end = 1
    visited[1] = true

    while queue_start <= queue_end do
        local current_id = queue[queue_start]
        queue_start = queue_start + 1

        if adj[current_id] then
            for _, neighbor_id in ipairs(adj[current_id]) do
                if not visited[neighbor_id] then
                    visited[neighbor_id] = true
                    queue_end = queue_end + 1
                    queue[queue_end] = neighbor_id
                end
            end
        end
    end

    local connected_bases = {}
    for _, base in ipairs(bases) do
        if visited[base.id] then
            table.insert(connected_bases, base)
        end
    end

    return connected_bases
end

-- Validate that all entrances can reach the hub (and thus all bases)
local function validate_entrance_connectivity()
    if #entrances == 0 then
        return true, {}
    end

    print("[PROCGEN] Validating entrance connectivity...")

    -- Build full adjacency list (bases + entrances)
    local adj = build_full_adjacency_list()

    -- BFS from hub (base ID 1) to find all reachable nodes
    local visited = {}
    local queue = {1}  -- Start from hub
    local queue_start = 1
    local queue_end = 1
    visited[1] = true

    while queue_start <= queue_end do
        local current_id = queue[queue_start]
        queue_start = queue_start + 1

        if adj[current_id] then
            for _, neighbor_id in ipairs(adj[current_id]) do
                if not visited[neighbor_id] then
                    visited[neighbor_id] = true
                    queue_end = queue_end + 1
                    queue[queue_end] = neighbor_id
                end
            end
        end
    end

    -- Check which entrances are NOT reachable
    local isolated_entrances = {}
    for i, entrance in ipairs(entrances) do
        local entrance_id = -i
        if not visited[entrance_id] then
            table.insert(isolated_entrances, {
                index = i,
                id = entrance_id,
                entrance = entrance
            })
        end
    end

    if #isolated_entrances > 0 then
        print("[PROCGEN] ERROR: " .. #isolated_entrances .. " entrances NOT reachable from hub!")
        for _, isolated in ipairs(isolated_entrances) do
            print("[PROCGEN]   - Entrance #" .. isolated.index .. " (" ..
                  isolated.entrance.direction .. ") at (" ..
                  isolated.entrance.row .. ", " .. isolated.entrance.col .. ")")
        end
        return false, isolated_entrances
    else
        print("[PROCGEN] SUCCESS: All " .. #entrances .. " entrances can reach the hub!")
        return true, {}
    end
end

-- Force-connect isolated bases to the nearest connected base
local function force_connect_isolated_bases(isolated_bases)
    if #isolated_bases == 0 then
        return
    end

    print("[PROCGEN] Force-connecting " .. #isolated_bases .. " isolated bases...")

    -- Build set of connected base IDs (reuse BFS)
    local adj = build_full_adjacency_list()
    local visited = {}
    local queue = {1}
    local queue_start = 1
    local queue_end = 1
    visited[1] = true

    while queue_start <= queue_end do
        local current_id = queue[queue_start]
        queue_start = queue_start + 1

        if adj[current_id] then
            for _, neighbor_id in ipairs(adj[current_id]) do
                if not visited[neighbor_id] then
                    visited[neighbor_id] = true
                    queue_end = queue_end + 1
                    queue[queue_end] = neighbor_id
                end
            end
        end
    end

    -- Get list of connected bases
    local connected_bases = {}
    for _, base in ipairs(bases) do
        if visited[base.id] then
            table.insert(connected_bases, base)
        end
    end

    -- Connect each isolated base to nearest connected base
    for _, isolated_base in ipairs(isolated_bases) do
        local min_distance = math.huge
        local nearest_connected_base = nil

        for _, connected_base in ipairs(connected_bases) do
            local dist = calculate_distance(
                {row = isolated_base.center_row, col = isolated_base.center_col},
                {row = connected_base.center_row, col = connected_base.center_col}
            )

            if dist < min_distance then
                min_distance = dist
                nearest_connected_base = connected_base
            end
        end

        if nearest_connected_base then
            print("[PROCGEN] Connecting isolated base #" .. isolated_base.id ..
                  " to base #" .. nearest_connected_base.id .. " (distance: " ..
                  math.floor(min_distance * 10) / 10 .. ")")
            create_road(isolated_base, nearest_connected_base)
        else
            print("[PROCGEN] ERROR: Could not find nearest connected base for base #" .. isolated_base.id)
        end
    end

    print("[PROCGEN] Force-connection complete!")
end

-- Carve a corridor between two points on the grid
local function carve_corridor(r1, c1, r2, c2, road_width, entrance_radius_start, entrance_radius_end)
    local pathway_cells = {}
    local dr = r2 - r1
    local dc = c2 - c1
    local samples = 50

    local radius_start = entrance_radius_start or 0
    local radius_end = entrance_radius_end or 0
    local radius_start_sq = radius_start * radius_start
    local radius_end_sq = radius_end * radius_end

    local p0 = {row = r1, col = c1}
    local p1 = {row = r1 + dr * 0.3, col = c1 + dc * 0.3}
    local p2 = {row = r1 + dr * 0.7, col = c1 + dc * 0.7}
    local p3 = {row = r2, col = c2}

    for i = 0, samples do
        local t = i / samples
        local point = catmull_rom_interpolate(p0, p1, p2, p3, t)

        for dr_offset = -road_width, road_width do
            for dc_offset = -road_width, road_width do
                local row = point.row + dr_offset
                local col = point.col + dc_offset

                if row >= 1 and row <= GRID_SIZE and col >= 1 and col <= GRID_SIZE then
                    local cell_type = get_cell(row, col)

                    if cell_type == CELL_ENTRANCE then
                        table.insert(pathway_cells, {row = row, col = col})
                    elseif cell_type == CELL_EMPTY or cell_type == CELL_BASE or cell_type == CELL_ROAD then
                        local drs = row - r1
                        local dcs = col - c1
                        local dre = row - r2
                        local dce = col - c2

                        local is_start = radius_start_sq > 0 and ((drs * drs + dcs * dcs) <= radius_start_sq)
                        local is_end = radius_end_sq > 0 and ((dre * dre + dce * dce) <= radius_end_sq)

                        if is_start or is_end then
                            set_cell(row, col, CELL_ENTRANCE)
                        else
                            set_cell(row, col, CELL_ROAD)
                        end

                        table.insert(pathway_cells, {row = row, col = col})
                    end
                end
            end
        end
    end

    return pathway_cells
end

-- Direct connection helper: Create pathway from entrance to specific base and track connection
local function connect_entrance_to_base_direct(entrance_pos, entrance_id, target_base, pathway_width)
    local road_width = math.max(1, math.floor((pathway_width or 3) / 2))
    local cells = carve_corridor(
        entrance_pos.row,
        entrance_pos.col,
        target_base.center_row,
        target_base.center_col,
        road_width,
        5,
        0
    )

    table.insert(entrance_connections, {
        entrance_id = entrance_id,
        entrance_index = math.abs(entrance_id),  -- Convert -1 → 1, -2 → 2
        base_id = target_base.id,
        cells = cells
    })

    target_base.connections = (target_base.connections or 0) + 1
end

-- Connect two entrances as part of the ring network
local function connect_entrance_to_entrance(entrance_a, entrance_b, pathway_width)
    local road_width = math.max(1, math.floor((pathway_width or 3) / 2))
    local cells = carve_corridor(
        entrance_a.row,
        entrance_a.col,
        entrance_b.row,
        entrance_b.col,
        road_width,
        5,
        5
    )

    table.insert(entrance_links, {
        entrance_a_id = entrance_a.id,
        entrance_b_id = entrance_b.id,
        cells = cells
    })
end

-- Force-connect isolated entrances to the nearest connected base
local function force_connect_isolated_entrances(isolated_entrances, pathway_width)
    if #isolated_entrances == 0 then
        return
    end

    print("[PROCGEN] Force-connecting " .. #isolated_entrances .. " isolated entrances...")

    -- Build set of connected base IDs (reuse BFS from hub)
    local adj = build_full_adjacency_list()
    local visited = {}
    local queue = {1}
    local queue_start = 1
    local queue_end = 1
    visited[1] = true

    while queue_start <= queue_end do
        local current_id = queue[queue_start]
        queue_start = queue_start + 1

        if adj[current_id] then
            for _, neighbor_id in ipairs(adj[current_id]) do
                if not visited[neighbor_id] then
                    visited[neighbor_id] = true
                    queue_end = queue_end + 1
                    queue[queue_end] = neighbor_id
                end
            end
        end
    end

    -- Get list of connected bases
    local connected_bases = {}
    for _, base in ipairs(bases) do
        if visited[base.id] then
            table.insert(connected_bases, base)
        end
    end

    -- Connect each isolated entrance to nearest connected base
    for _, isolated in ipairs(isolated_entrances) do
        local entrance = isolated.entrance
        local min_distance = math.huge
        local nearest_connected_base = nil

        for _, connected_base in ipairs(connected_bases) do
            local dist = calculate_distance(
                {row = entrance.row, col = entrance.col},
                {row = connected_base.center_row, col = connected_base.center_col}
            )

            if dist < min_distance then
                min_distance = dist
                nearest_connected_base = connected_base
            end
        end

        if nearest_connected_base then
            print("[PROCGEN] Connecting isolated entrance #" .. isolated.index ..
                  " (" .. entrance.direction .. ") to base #" ..
                  nearest_connected_base.id)

            -- Create additional connection
            connect_entrance_to_base_direct(entrance, isolated.id, nearest_connected_base, pathway_width)
        else
            print("[PROCGEN] ERROR: Could not find connected base for entrance #" .. isolated.index)
        end
    end

    print("[PROCGEN] Entrance force-connection complete!")
end

-- Order entrances clockwise around the map edge
local function order_entrances_for_ring()
    local north, east, south, west = {}, {}, {}, {}

    for _, entrance in ipairs(entrances) do
        if entrance.direction == "north" then
            table.insert(north, entrance)
        elseif entrance.direction == "east" then
            table.insert(east, entrance)
        elseif entrance.direction == "south" then
            table.insert(south, entrance)
        else
            table.insert(west, entrance)
        end
    end

    table.sort(north, function(a, b) return a.col < b.col end)
    table.sort(east, function(a, b) return a.row < b.row end)
    table.sort(south, function(a, b) return a.col > b.col end)
    table.sort(west, function(a, b) return a.row > b.row end)

    local ordered = {}
    for _, entrance in ipairs(north) do table.insert(ordered, entrance) end
    for _, entrance in ipairs(east) do table.insert(ordered, entrance) end
    for _, entrance in ipairs(south) do table.insert(ordered, entrance) end
    for _, entrance in ipairs(west) do table.insert(ordered, entrance) end

    return ordered
end

-- Build a ring network by connecting entrances around the perimeter
local function build_entrance_ring(pathway_width)
    local ordered = order_entrances_for_ring()

    if #ordered < 2 then
        return
    end

    for i = 1, #ordered do
        local a = ordered[i]
        local next_index = (i == #ordered) and 1 or (i + 1)
        local b = ordered[next_index]
        connect_entrance_to_entrance(a, b, pathway_width)
    end

    print("[PROCGEN] Entrance ring built (" .. #ordered .. " entrances)")
end

-- Connect the hub to the ring (one entrance per side, closest to center)
local function connect_hub_to_ring(pathway_width)
    local hub = bases[1]
    if not hub or #entrances == 0 then
        return
    end

    local center_row = math.floor(GRID_SIZE / 2)
    local center_col = math.floor(GRID_SIZE / 2)
    local targets = {north = nil, east = nil, south = nil, west = nil}

    local function consider(entrance, metric)
        local dir = entrance.direction
        local current = targets[dir]
        if not current or metric < current.metric then
            targets[dir] = {entrance = entrance, metric = metric}
        end
    end

    for _, entrance in ipairs(entrances) do
        if entrance.direction == "north" or entrance.direction == "south" then
            consider(entrance, math.abs(entrance.col - center_col))
        else
            consider(entrance, math.abs(entrance.row - center_row))
        end
    end

    for _, target in pairs(targets) do
        if target and target.entrance then
            connect_entrance_to_base_direct(target.entrance, target.entrance.id, hub, pathway_width)
        end
    end

    print("[PROCGEN] Hub connected to entrance ring")
end

-- Connect each base to the closest network node (hub or entrance)
local function connect_bases_to_network(pathway_width)
    if #bases < 2 then
        return
    end

    local nodes = {}
    local hub = bases[1]
    if hub then
        table.insert(nodes, {type = "hub", row = hub.center_row, col = hub.center_col, hub = hub})
    end
    for _, entrance in ipairs(entrances) do
        table.insert(nodes, {type = "entrance", row = entrance.row, col = entrance.col, entrance = entrance})
    end

    for i = 2, #bases do
        local base = bases[i]
        local min_distance = math.huge
        local nearest = nil

        for _, node in ipairs(nodes) do
            local dist = calculate_distance(
                {row = base.center_row, col = base.center_col},
                {row = node.row, col = node.col}
            )
            if dist < min_distance then
                min_distance = dist
                nearest = node
            end
        end

        if nearest then
            if nearest.type == "entrance" then
                connect_entrance_to_base_direct(nearest.entrance, nearest.entrance.id, base, pathway_width)
            else
                create_road(base, nearest.hub)
            end
        end
    end

    print("[PROCGEN] Bases connected to network")
end

-- Generate road network using MST (Prim's algorithm)
local function add_secondary_base_connections(extra_connections)
    if extra_connections <= 0 then
        return
    end

    local road_set = {}
    for _, road in ipairs(roads) do
        local a = road.base_a_id
        local b = road.base_b_id
        local key = (a < b) and (a .. ":" .. b) or (b .. ":" .. a)
        road_set[key] = true
    end

    local added = 0
    for _, base in ipairs(bases) do
        local candidates = {}
        for _, other in ipairs(bases) do
            if other.id ~= base.id then
                local key = (base.id < other.id) and (base.id .. ":" .. other.id) or (other.id .. ":" .. base.id)
                if not road_set[key] then
                    local dist = calculate_distance(
                        {row = base.center_row, col = base.center_col},
                        {row = other.center_row, col = other.center_col}
                    )
                    table.insert(candidates, {base = other, distance = dist, key = key})
                end
            end
        end

        table.sort(candidates, function(a, b) return a.distance < b.distance end)

        local connections = 0
        for i = 1, #candidates do
            if connections >= extra_connections then
                break
            end

            local candidate = candidates[i]
            if not road_set[candidate.key] then
                create_road(base, candidate.base)
                road_set[candidate.key] = true
                connections = connections + 1
                added = added + 1
            end
        end
    end

    print("[PROCGEN] Added " .. added .. " secondary roads (extra connections per base: " .. extra_connections .. ")")
end

-- Generate road network using MST (Prim's algorithm)
local function generate_road_network()
    if #bases < 2 then
        print("[PROCGEN] Not enough bases to connect")
        return
    end

    print("[PROCGEN] Generating road network (hub + MST)...")
    print("[PROCGEN] Total bases to connect: " .. #bases)

    local hub = bases[1]
    local config = DungeonConfig.get_current_config()
    local radial_count = config.hub_connections or 10
    current_road_width = config.road_width or Constants.ROAD_WIDTH_NORMAL or 3

    -- PHASE 1: Create radial roads from hub to nearest bases
    print("[PROCGEN] Creating " .. radial_count .. " radial roads from hub...")
    local connected_to_hub = get_nearest_bases_to_hub(radial_count)
    local connected = {hub}  -- Start with hub in connected set

    for _, base in ipairs(connected_to_hub) do
        create_road(hub, base)
        base.connected_to_hub = true
        table.insert(connected, base)
    end

    print("[PROCGEN] Created " .. #connected_to_hub .. " radial connections from hub")
    print("[PROCGEN] Connected bases: " .. #connected .. " (hub + radials)")

    -- PHASE 2: MST for remaining bases (skip hub and hub-connected bases)
    local unconnected = {}
    for i = 2, #bases do
        if not bases[i].connected_to_hub then
            table.insert(unconnected, bases[i])
        end
    end

    print("[PROCGEN] Unconnected bases before MST: " .. #unconnected)
    print("[PROCGEN] Connecting remaining bases with MST...")

    -- Connect all remaining bases using MST
    local mst_iterations = 0
    while #unconnected > 0 do
        mst_iterations = mst_iterations + 1

        -- Safety check to prevent infinite loops
        if mst_iterations > #bases * 2 then
            print("[PROCGEN] ERROR: MST iteration limit exceeded! Breaking to prevent infinite loop.")
            print("[PROCGEN] Remaining unconnected bases: " .. #unconnected)
            for _, base in ipairs(unconnected) do
                print("[PROCGEN]   - Isolated base #" .. base.id .. " at (" .. base.center_row .. ", " .. base.center_col .. ")")
            end
            break
        end

        local min_distance = math.huge
        local closest_pair = nil
        local closest_index = nil

        -- Find closest (connected, unconnected) pair
        for _, base_a in ipairs(connected) do
            -- Validate base_a
            if base_a and base_a.center_row and base_a.center_col then
                for i, base_b in ipairs(unconnected) do
                    -- Validate base_b
                    if base_b and base_b.center_row and base_b.center_col then
                        local dist = calculate_distance(
                            {row = base_a.center_row, col = base_a.center_col},
                            {row = base_b.center_row, col = base_b.center_col}
                        )

                        if dist < min_distance then
                            min_distance = dist
                            closest_pair = {base_a, base_b}
                            closest_index = i
                        end
                    else
                        print("[PROCGEN] WARNING: Invalid base_b at index " .. i .. " in unconnected list")
                    end
                end
            else
                print("[PROCGEN] WARNING: Invalid base_a in connected list")
            end
        end

        -- Connect the closest pair
        if closest_pair then
            local base_a, base_b = closest_pair[1], closest_pair[2]
            create_road(base_a, base_b)

            -- Move base_b from unconnected to connected
            table.insert(connected, base_b)
            table.remove(unconnected, closest_index)

            local remainder = mst_iterations - math.floor(mst_iterations / 5) * 5
            if remainder == 0 then
                print("[PROCGEN]   MST iteration " .. mst_iterations .. ": " .. #unconnected .. " bases remaining")
            end
        else
            print("[PROCGEN] ERROR: MST failed to find next connection!")
            print("[PROCGEN]   Connected bases: " .. #connected)
            print("[PROCGEN]   Unconnected bases: " .. #unconnected)

            -- Debug: List unconnected bases
            for i, base in ipairs(unconnected) do
                if base then
                    print("[PROCGEN]   - Unconnected base #" .. (base.id or "nil") ..
                          " at (" .. (base.center_row or "nil") .. ", " .. (base.center_col or "nil") .. ")")
                else
                    print("[PROCGEN]   - Unconnected base at index " .. i .. " is nil!")
                end
            end
            break
        end
    end

    print("[PROCGEN] MST completed in " .. mst_iterations .. " iterations")
    print("[PROCGEN] Connected " .. #connected .. "/" .. #bases .. " bases with " .. #roads .. " roads")

    -- Validate connectivity (basic check)
    if #connected < #bases then
        print("[PROCGEN] WARNING: Not all bases are connected! " .. (#bases - #connected) .. " bases are isolated!")
    else
        print("[PROCGEN] SUCCESS: All bases are connected!")
    end

    -- Validate connectivity (graph traversal check)
    local is_connected, isolated_bases = validate_connectivity()
    if not is_connected then
        print("[PROCGEN] CRITICAL: Graph validation detected isolated bases!")

        -- Force-connect isolated bases to the network
        force_connect_isolated_bases(isolated_bases)

        -- Re-validate after force-connection
        print("[PROCGEN] Re-validating connectivity after force-connection...")
        local final_check, remaining_isolated = validate_connectivity()

        if final_check then
            print("[PROCGEN] SUCCESS: All isolated bases have been connected!")
        else
            print("[PROCGEN] CRITICAL ERROR: " .. #remaining_isolated .. " bases remain isolated after force-connection!")
        end
    end

    -- Add secondary roads for redundancy
    local extra_connections = config.extra_road_connections or Constants.EXTRA_ROAD_CONNECTIONS or 0
    add_secondary_base_connections(extra_connections)

end

-- =============================================================================
-- ENTRANCE GENERATION
-- =============================================================================

-- Calculate entrance positions on map edges
local function calculate_entrance_positions(spacing_cells)
    local positions = {}
    local spacing = math.max(1, math.floor(spacing_cells or 10))

    local function build_edge_positions(edge_length)
        local usable = math.max(1, edge_length - 2)  -- avoid corners
        local count = math.max(1, math.floor((usable - 1) / spacing) + 1)
        local used = (count - 1) * spacing
        local offset = math.floor((usable - 1 - used) / 2)
        local points = {}
        for i = 0, count - 1 do
            table.insert(points, 2 + offset + (i * spacing))
        end
        return points
    end

    local edge_points = build_edge_positions(GRID_SIZE)

    -- North edge (row = 1)
    for _, col in ipairs(edge_points) do
        table.insert(positions, {row = 1, col = col, direction = "north"})
    end

    -- East edge (col = GRID_SIZE)
    for _, row in ipairs(edge_points) do
        table.insert(positions, {row = row, col = GRID_SIZE, direction = "east"})
    end

    -- South edge (row = GRID_SIZE)
    for _, col in ipairs(edge_points) do
        table.insert(positions, {row = GRID_SIZE, col = col, direction = "south"})
    end

    -- West edge (col = 1)
    for _, row in ipairs(edge_points) do
        table.insert(positions, {row = row, col = 1, direction = "west"})
    end

    return positions
end

-- Calculate spawn angle for entrance direction
local function calculate_spawn_angle(direction)
    -- Return angle facing toward map center
    if direction == "north" then
        return 270  -- Face south
    elseif direction == "east" then
        return 180  -- Face west
    elseif direction == "south" then
        return 90   -- Face north
    else  -- west
        return 0    -- Face east
    end
end

-- Find nearest base to entrance position
local function find_nearest_base_to_entrance(entrance_pos, candidate_bases)
    local min_distance = math.huge
    local nearest_base = nil

    local base_list = candidate_bases or bases
    for _, base in ipairs(base_list) do
        local dist = calculate_distance(
            {row = entrance_pos.row, col = entrance_pos.col},
            {row = base.center_row, col = base.center_col}
        )

        if dist < min_distance then
            min_distance = dist
            nearest_base = base
        end
    end

    return nearest_base
end

-- Connect entrance to nearest base using curved road
local function connect_entrance_to_network(entrance_pos, pathway_width)
    -- Find nearest base to this entrance
    local nearest_base = find_nearest_base_to_entrance(entrance_pos)

    if not nearest_base then
        print("[PROCGEN] WARNING: No base found for entrance!")
        return false
    end

    -- Create a "virtual base" object for the entrance to use create_road()
    local entrance_node = {
        id = -1,  -- Negative ID to distinguish from real bases
        center_row = entrance_pos.row,
        center_col = entrance_pos.col,
        connections = 0
    }

    local r1, c1 = entrance_node.center_row, entrance_node.center_col
    local r2, c2 = nearest_base.center_row, nearest_base.center_col
    local dr = r2 - r1
    local dc = c2 - c1

    -- Define Catmull-Rom control points for smooth curve
    local p0 = {row = r1, col = c1}
    local p1 = {row = r1 + dr * 0.3, col = c1 + dc * 0.3}
    local p2 = {row = r1 + dr * 0.7, col = c1 + dc * 0.7}
    local p3 = {row = r2, col = c2}

    local samples = 50
    local road_width = math.max(1, math.floor((pathway_width or 3) / 2))

    -- Generate curved path from entrance to base
    for i = 0, samples do
        local t = i / samples
        local point = catmull_rom_interpolate(p0, p1, p2, p3, t)

        -- Mark cells with width around the curve point
        for dr_offset = -road_width, road_width do
            for dc_offset = -road_width, road_width do
                local row = point.row + dr_offset
                local col = point.col + dc_offset

                if row >= 1 and row <= GRID_SIZE and col >= 1 and col <= GRID_SIZE then
                    local cell_type = get_cell(row, col)

                    -- Mark as ENTRANCE near the entrance point, ROAD elsewhere
                    local dist_from_entrance = calculate_distance(
                        {row = row, col = col},
                        {row = r1, col = c1}
                    )

                    if cell_type == CELL_EMPTY then
                        if dist_from_entrance < 5 then
                            set_cell(row, col, CELL_ENTRANCE)
                        else
                            set_cell(row, col, CELL_ROAD)
                        end
                    end
                end
            end
        end
    end

    print("[PROCGEN] Connected entrance (" .. entrance_pos.direction .. ") to base #" .. nearest_base.id)
    return true
end

-- Generate entrances from map edges
local function generate_entrances(spacing_cells)
    local entrance_positions = calculate_entrance_positions(spacing_cells)
    local entrance_count = #entrance_positions

    print("[PROCGEN] Generating " .. entrance_count .. " entrances (spacing: " .. spacing_cells .. " cells)...")

    for entrance_index, entrance_pos in ipairs(entrance_positions) do
        local entrance_id = -entrance_index

        local world_x, world_y = grid_to_world(entrance_pos.row, entrance_pos.col)
        local angle = calculate_spawn_angle(entrance_pos.direction)

        set_cell(entrance_pos.row, entrance_pos.col, CELL_ENTRANCE)

        table.insert(entrances, {
            id = entrance_id,  -- Negative ID for graph connectivity
            row = entrance_pos.row,
            col = entrance_pos.col,
            direction = entrance_pos.direction,
            world_x = world_x,
            world_y = world_y,
            spawn_angle = angle
        })
    end

    print("[PROCGEN] Created " .. entrance_count .. " entrances")
end

-- Expand road corridors to keep paths clear of destructibles
local function expand_road_clearance(clearance)
    local clearance_cells = math.floor(clearance or 0)
    if clearance_cells <= 0 then
        return
    end

    local mark = {}

    for row = 1, GRID_SIZE do
        for col = 1, GRID_SIZE do
            local cell_type = grid[row][col]
            if cell_type == CELL_ROAD or cell_type == CELL_ENTRANCE then
                for dr = -clearance_cells, clearance_cells do
                    for dc = -clearance_cells, clearance_cells do
                        local r = row + dr
                        local c = col + dc
                        if r >= 1 and r <= GRID_SIZE and c >= 1 and c <= GRID_SIZE then
                            local target = grid[r][c]
                            if target == CELL_EMPTY or target == CELL_BASE then
                                mark[r] = mark[r] or {}
                                mark[r][c] = true
                            end
                        end
                    end
                end
            end
        end
    end

    local count = 0
    for r, row_marks in pairs(mark) do
        for c, _ in pairs(row_marks) do
            set_cell(r, c, CELL_ROAD)
            count = count + 1
        end
    end

    print("[PROCGEN] Expanded road clearance by " .. clearance_cells .. " cells (" .. count .. " cells)")
end

-- =============================================================================
-- WALL GENERATION
-- =============================================================================

-- Mark walls adjacent to bases, roads, and entrances
local function generate_walls()
    local wall_count = 0

    for row = 1, GRID_SIZE do
        for col = 1, GRID_SIZE do
            if grid[row][col] == CELL_EMPTY then
                -- Check if adjacent to base, road, or entrance
                local adjacent = false

                for dr = -1, 1 do
                    for dc = -1, 1 do
                        if dr ~= 0 or dc ~= 0 then  -- Skip center cell
                            local check_row = row + dr
                            local check_col = col + dc

                            if check_row >= 1 and check_row <= GRID_SIZE and
                               check_col >= 1 and check_col <= GRID_SIZE then
                                local cell_type = grid[check_row][check_col]
                                -- Check adjacency to navigable areas
                                if cell_type == CELL_BASE or
                                   cell_type == CELL_ROAD or
                                   cell_type == CELL_ENTRANCE then
                                    adjacent = true
                                    break
                                end
                            end
                        end
                    end
                    if adjacent then break end
                end

                if adjacent then
                    set_cell(row, col, CELL_WALL)
                    wall_count = wall_count + 1
                end
            end
        end
    end

    print("[PROCGEN] Marked " .. wall_count .. " wall cells")
end

-- =============================================================================
-- FOREST FILLING
-- =============================================================================

-- Fill all remaining empty cells with forest
local function fill_forest()
    local forest_count = 0

    for row = 1, GRID_SIZE do
        for col = 1, GRID_SIZE do
            if grid[row][col] == CELL_EMPTY then
                set_cell(row, col, CELL_FOREST)
                forest_count = forest_count + 1
            end
        end
    end

    print("[PROCGEN] Marked " .. forest_count .. " forest cells")
    return forest_count
end

-- =============================================================================
-- DESTRUCTIBLE PLACEMENT
-- =============================================================================

-- Place destructibles on walls and forest
local function place_destructibles()
    local config = DungeonConfig.get_current_config()
    local wall_type = DungeonWalls.get(config.wall_type)
    local forest_type = DungeonWalls.get(config.forest_type or config.wall_type)
    local terrain_type = config.terrain_type  -- Get terrain type for this biome

    if not wall_type then
        print("[PROCGEN] ERROR: Invalid wall type: " .. tostring(config.wall_type))
        return
    end

    if not forest_type then
        print("[PROCGEN] ERROR: Invalid forest type: " .. tostring(config.forest_type))
        return
    end

    local wall_count = 0
    local forest_count = 0
    local entrance_count = 0
    local terrain_tiles_modified = 0

    for row = 1, GRID_SIZE do
        for col = 1, GRID_SIZE do
            local cell_type = grid[row][col]
            local x, y = grid_to_world(row, col)

            if cell_type == CELL_WALL then
                -- Apply terrain texture before placing destructible
                if terrain_type then
                    SetTerrainType(x, y, terrain_type, -1, 1, 0)
                    terrain_tiles_modified = terrain_tiles_modified + 1
                end

                -- Place wall destructible
                local destructible = DungeonWalls.select_weighted_destructible(wall_type.destructibles)
                local scale = MathUtils.random_float(destructible.scale_min, destructible.scale_max)
                local angle = math.random() * 360

                local dest = CreateDestructable(destructible.fourcc, x, y, angle, scale, 0)
                if dest then
                    wall_count = wall_count + 1
                end

            elseif cell_type == CELL_FOREST then
                -- Apply terrain texture before placing destructible
                if terrain_type then
                    SetTerrainType(x, y, terrain_type, -1, 1, 0)
                    terrain_tiles_modified = terrain_tiles_modified + 1
                end

                -- Place forest destructible with random offset for organic look
                local destructible = DungeonWalls.select_weighted_destructible(forest_type.destructibles)
                local scale = MathUtils.random_float(destructible.scale_min, destructible.scale_max)
                local angle = math.random() * 360

                -- Random offset within cell (±32 units = 1/4 cell size)
                local offset_x = MathUtils.random_float(-32, 32)
                local offset_y = MathUtils.random_float(-32, 32)

                local dest = CreateDestructable(
                    destructible.fourcc,
                    x + offset_x,
                    y + offset_y,
                    angle,
                    scale,
                    0
                )
                if dest then
                    forest_count = forest_count + 1
                end

            elseif cell_type == CELL_ENTRANCE then
                -- Entrance corridors stay clear (no destructibles)
                entrance_count = entrance_count + 1
            end
        end
    end

    destructible_count = wall_count + forest_count

    print("[PROCGEN] Placed " .. wall_count .. " wall destructibles")
    print("[PROCGEN] Placed " .. forest_count .. " forest destructibles")
    print("[PROCGEN] Cleared " .. entrance_count .. " entrance cells")
    print("[PROCGEN] Modified " .. terrain_tiles_modified .. " terrain tiles")
    print("[PROCGEN] Total destructibles: " .. destructible_count)
end

-- =============================================================================
-- MAIN GENERATION FUNCTION
-- =============================================================================

-- =============================================================================
-- BSP HELPER FUNCTIONS
-- =============================================================================

-- Convert room to base (for compatibility with existing systems)
local function create_base_from_room(room, is_hub)
    local connection_count = 0
    if type(room.connections) == "number" then
        connection_count = room.connections
    elseif type(room.connections) == "table" then
        connection_count = #room.connections
    end

    -- Estimate base size based on room dimensions
    local size = Constants.BASE_SIZE_HUB
    if not is_hub then
        local area = room.width * room.height
        if area < 30 then
            size = Constants.BASE_SIZE_SMALL
        elseif area < 60 then
            size = Constants.BASE_SIZE_MEDIUM
        else
            size = Constants.BASE_SIZE_LARGE
        end
    end

    local center_x, center_y = grid_to_world(room.center_row, room.center_col)

    return {
        id = room.id,
        size = size,
        center_row = room.center_row,
        center_col = room.center_col,
        center_x = center_x,
        center_y = center_y,
        connections = connection_count,
        room_type = room.room_type
    }
end

-- Find room by type
local function find_room_by_type(rooms, room_type)
    for _, room in ipairs(rooms) do
        if room.room_type == room_type then
            return room
        end
    end
    return nil
end

-- =============================================================================
-- MAIN GENERATION FUNCTION (BSP-BASED)
-- =============================================================================

-- Generate dungeon using BSP + Rooms & Corridors
function ProcGen.generate_dungeon()
    Profiler.start("ProcGen.generate_dungeon")

    print("[PROCGEN] Starting terrain generation (BSP Rooms + Corridors)...")

    -- Initialize random seed for unique generation each game
    initialize_random_seed()

    -- Get configuration
    local config = DungeonConfig.get_current_config()
    print("[PROCGEN] Configuration: " .. config.name)

    -- Initialize map size/grid and state
    initialize_map_dimensions()
    initialize_grid()
    bases = {}
    roads = {}
    entrances = {}
    entrance_connections = {}
    entrance_links = {}

    -- NEW SYSTEM: BSP-based generation
    -- 1. Generate BSP tree
    print("[PROCGEN] Generating BSP tree...")
    local bsp_depth = config.bsp_depth or Constants.BSP_MAX_DEPTH or 6
    local bsp_tree = BSPGenerator.generate_tree(GRID_SIZE, bsp_depth)

    -- 2. Create rooms in BSP partitions
    print("[PROCGEN] Creating rooms...")
    local room_padding_min = config.room_padding_min or config.room_padding or Constants.ROOM_PADDING_MIN
    local room_padding_max = config.room_padding_max or config.room_padding or Constants.ROOM_PADDING_MAX
    local room_min_size = config.room_min_size or Constants.ROOM_MIN_SIZE
    local rooms = RoomGenerator.create_rooms(bsp_tree, grid, room_padding_min, room_padding_max, room_min_size)

    -- 3. Generate corridors between rooms
    print("[PROCGEN] Generating corridors...")
    local corridor_width = config.corridor_width or 3
    local corridors = CorridorGenerator.generate(bsp_tree, corridor_width)

    -- 4. Assign room types (hub, arena, chokepoint, junction, dead_end)
    print("[PROCGEN] Assigning room types...")
    RoomGenerator.assign_room_types(rooms, GRID_SIZE)

    -- 5. Add secondary loop connections
    print("[PROCGEN] Adding secondary loops...")
    local loop_count = config.loop_count or Constants.CORRIDOR_SECONDARY_COUNT or 5
    CorridorGenerator.add_secondary_loops(rooms, corridors, loop_count)

    -- 6. Add hub radial connections
    local hub = find_room_by_type(rooms, "hub")
    if hub then
        print("[PROCGEN] Adding hub radial connections...")
        local hub_connections = config.hub_connections or 6
        CorridorGenerator.add_hub_radial_connections(hub, rooms, corridors, hub_connections)
    end

    -- 7. Mark grid cells for rooms and corridors
    print("[PROCGEN] Marking grid cells...")
    RoomGenerator.mark_grid_cells(rooms, grid, CELL_BASE)
    CorridorGenerator.mark_grid_cells(corridors, grid, CELL_ROAD)

    -- 8. Convert rooms to bases (for compatibility)
    print("[PROCGEN] Converting rooms to bases...")
    if hub then
        table.insert(bases, create_base_from_room(hub, true))
    end
    for _, room in ipairs(rooms) do
        if room.room_type ~= "hub" then
            table.insert(bases, create_base_from_room(room, false))
        end
    end

    -- 9. Generate entrances from map edges and build the network ring
    local entrance_spacing = config.entrance_spacing_cells or Constants.ENTRANCE_SPACING_CELLS or 10
    local entrance_width = config.entrance_width or Constants.ENTRANCE_PATHWAY_WIDTH or 3
    current_road_width = config.road_width or Constants.ROAD_WIDTH_NORMAL or 3
    generate_entrances(entrance_spacing)

    build_entrance_ring(entrance_width)
    connect_hub_to_ring(current_road_width)
    connect_bases_to_network(current_road_width)

    local extra_connections = config.extra_road_connections or Constants.EXTRA_ROAD_CONNECTIONS or 0
    add_secondary_base_connections(extra_connections)

    local road_clearance = config.road_clearance_cells or Constants.ROAD_CLEARANCE_CELLS or 0
    expand_road_clearance(road_clearance)

    -- 10. Validate entrance connectivity
    local entrances_connected, isolated_entrances = validate_entrance_connectivity()
    if not entrances_connected then
        print("[PROCGEN] CRITICAL: Entrance validation detected isolated entrances!")
        force_connect_isolated_entrances(isolated_entrances, entrance_width)

        print("[PROCGEN] Re-validating entrance connectivity...")
        local final_check, remaining_isolated = validate_entrance_connectivity()

        if final_check then
            print("[PROCGEN] SUCCESS: All isolated entrances have been connected!")
        else
            print("[PROCGEN] CRITICAL ERROR: " .. #remaining_isolated ..
                  " entrances remain isolated after force-connection!")
        end
    end

    -- 11. Mark walls around rooms, corridors, and entrances
    generate_walls()

    -- 12. Fill remaining empty space with forest
    fill_forest()

    -- 13. Place destructibles (walls + forest)
    place_destructibles()

    local duration = Profiler.stop("ProcGen.generate_dungeon")
    print("[PROCGEN] Generation time: " .. Profiler.format_duration(duration))
    print("[PROCGEN] Generation complete!")
    print("[PROCGEN] Rooms: " .. #rooms)
    print("[PROCGEN] Corridors: " .. #corridors)
    print("[PROCGEN] Bases: " .. #bases)
    print("[PROCGEN] Entrances: " .. #entrances)
end

-- =============================================================================
-- EXPORT FUNCTIONS
-- =============================================================================

-- Get spawn location (center of map for now)
function ProcGen.get_spawn_location()
    local center_row = math.floor(GRID_SIZE / 2)
    local center_col = math.floor(GRID_SIZE / 2)
    return grid_to_world(center_row, center_col)
end

-- Get entrance positions for wave spawning
function ProcGen.get_entrance_positions()
    return entrances
end

-- Get base metadata for visualization/selection
function ProcGen.get_bases()
    return bases
end

-- Get entrance-to-base connections for debugging/visualization
function ProcGen.get_entrance_connections()
    return entrance_connections
end

-- =============================================================================
-- DEBUG FUNCTIONS
-- =============================================================================

-- Debug: Display connectivity information for all bases
function ProcGen.debug_connectivity()
    print("=======================================")
    print("  PROCGEN CONNECTIVITY DEBUG")
    print("=======================================")

    print("[DEBUG] Total bases: " .. #bases)
    print("[DEBUG] Total roads: " .. #roads)
    print("[DEBUG] Total entrances: " .. #entrances)
    print("[DEBUG] Total entrance connections: " .. #entrance_connections)

    -- Build FULL adjacency list (bases + entrances)
    local adj = build_full_adjacency_list()

    -- BFS from hub to find all reachable nodes (bases + entrances)
    local visited = {}
    local queue = {1}
    local queue_start = 1
    local queue_end = 1
    visited[1] = true

    while queue_start <= queue_end do
        local current_id = queue[queue_start]
        queue_start = queue_start + 1

        if adj[current_id] then
            for _, neighbor_id in ipairs(adj[current_id]) do
                if not visited[neighbor_id] then
                    visited[neighbor_id] = true
                    queue_end = queue_end + 1
                    queue[queue_end] = neighbor_id
                end
            end
        end
    end

    -- Display base connectivity
    print("\n[DEBUG] Base connectivity:")
    for _, base in ipairs(bases) do
        local status = visited[base.id] and "CONNECTED" or "ISOLATED"
        local connected_to = {}

        if adj[base.id] then
            for _, neighbor_id in ipairs(adj[base.id]) do
                if neighbor_id < 0 then
                    -- Negative ID = entrance
                    table.insert(connected_to, "Entrance#" .. math.abs(neighbor_id))
                else
                    -- Positive ID = base
                    table.insert(connected_to, "#" .. neighbor_id)
                end
            end
        end

        print("  Base #" .. base.id .. " (" .. base.size .. ") at (" ..
              base.center_row .. ", " .. base.center_col .. ") - " .. status ..
              " - Neighbors: " .. #connected_to .. " - Connected to: " ..
              (next(connected_to) and table.concat(connected_to, ", ") or "NONE"))
    end

    -- Display entrance connectivity
    print("\n[DEBUG] Entrance connectivity:")
    for i, entrance in ipairs(entrances) do
        local entrance_id = -i
        local status = visited[entrance_id] and "CONNECTED" or "ISOLATED"
        local connected_to = {}

        if adj[entrance_id] then
            for _, neighbor_id in ipairs(adj[entrance_id]) do
                table.insert(connected_to, "#" .. neighbor_id)
            end
        end

        print("  Entrance #" .. i .. " (" .. entrance.direction .. ") at (" ..
              entrance.row .. ", " .. entrance.col .. ") - " .. status ..
              " - Connected to: " .. (next(connected_to) and table.concat(connected_to, ", ") or "NONE"))
    end

    print("\n=======================================")
end

-- Debug: Mark base centers with visual effects (for testing)
function ProcGen.debug_mark_bases()
    print("[DEBUG] Marking all base centers with visual effects...")

    for _, base in ipairs(bases) do
        -- Create a visual effect at base center
        local x, y = base.center_x, base.center_y
        AddSpecialEffect("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl", x, y)

        -- Color based on hub status
        if base.is_hub then
            -- Hub: gold effect
            print("[DEBUG] Hub #" .. base.id .. " marked at (" .. x .. ", " .. y .. ")")
        else
            print("[DEBUG] Base #" .. base.id .. " marked at (" .. x .. ", " .. y .. ")")
        end
    end

    print("[DEBUG] All bases marked!")
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function ProcGen.initialize()
    print("[PROCGEN] Initialized (Organic Base + Road Network Generator)")
end

print("[PROCGEN] Loaded successfully (Organic Base System)")
