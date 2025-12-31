--[[
    systems/proc-gen-bsp.lua

    Binary Space Partitioning (BSP) tree generator

    Features:
    - Recursive space partitioning
    - Random split axis selection with aspect ratio preference
    - Configurable depth and minimum partition size
    - Leaf node collection for room placement

    Usage:
    local root = BSPGenerator.generate_tree(grid_size, max_depth)
    local leaves = BSPGenerator.collect_leaf_nodes(root)
--]]

BSPGenerator = {}

-- =============================================================================
-- LOCAL STATE
-- =============================================================================

local node_id_counter = 0

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

-- Generate unique node ID
local function get_next_node_id()
    node_id_counter = node_id_counter + 1
    return node_id_counter
end

-- Reset node ID counter
local function reset_node_counter()
    node_id_counter = 0
end

-- Choose split axis based on partition aspect ratio
-- Prefer splitting along the longer dimension
local function choose_split_axis(bounds)
    local width = bounds.col_max - bounds.col_min + 1
    local height = bounds.row_max - bounds.row_min + 1

    -- If significantly wider, prefer vertical split (split along columns)
    if width > height * 1.25 then
        return "vertical"
    -- If significantly taller, prefer horizontal split (split along rows)
    elseif height > width * 1.25 then
        return "horizontal"
    else
        -- Otherwise, random choice
        return math.random() < 0.5 and "horizontal" or "vertical"
    end
end

-- Generate random split position within 40-60 percent range
local function random_split_position(bounds, axis)
    if axis == "horizontal" then
        local height = bounds.row_max - bounds.row_min + 1
        local min_pos = bounds.row_min + math.floor(height * 0.4)
        local max_pos = bounds.row_min + math.floor(height * 0.6)
        return math.random(min_pos, max_pos)
    else  -- vertical
        local width = bounds.col_max - bounds.col_min + 1
        local min_pos = bounds.col_min + math.floor(width * 0.4)
        local max_pos = bounds.col_min + math.floor(width * 0.6)
        return math.random(min_pos, max_pos)
    end
end

-- Split partition into two child partitions
local function split_partition(bounds, axis, split_pos)
    local left_child, right_child

    if axis == "horizontal" then
        -- Split horizontally (split along rows)
        left_child = {
            row_min = bounds.row_min,
            row_max = split_pos - 1,
            col_min = bounds.col_min,
            col_max = bounds.col_max
        }
        right_child = {
            row_min = split_pos,
            row_max = bounds.row_max,
            col_min = bounds.col_min,
            col_max = bounds.col_max
        }
    else  -- vertical
        -- Split vertically (split along columns)
        left_child = {
            row_min = bounds.row_min,
            row_max = bounds.row_max,
            col_min = bounds.col_min,
            col_max = split_pos - 1
        }
        right_child = {
            row_min = bounds.row_min,
            row_max = bounds.row_max,
            col_min = split_pos,
            col_max = bounds.col_max
        }
    end

    return left_child, right_child
end

-- Create a leaf node (no children)
local function create_leaf_node(bounds)
    return {
        id = get_next_node_id(),
        is_leaf = true,
        bounds = bounds,
        room = nil,  -- Will be filled by RoomGenerator
        left_child = nil,
        right_child = nil,
        parent = nil,
        split_axis = nil,
        split_position = nil
    }
end

-- =============================================================================
-- BSP TREE GENERATION
-- =============================================================================

-- Recursive BSP tree generation
local function generate_bsp_tree_recursive(bounds, depth, max_depth, parent)
    -- Base case 1: Max depth reached
    if depth >= max_depth then
        local leaf = create_leaf_node(bounds)
        leaf.parent = parent
        return leaf
    end

    -- Calculate partition dimensions
    local width = bounds.col_max - bounds.col_min + 1
    local height = bounds.row_max - bounds.row_min + 1

    -- Base case 2: Partition too small to split
    local min_size = Constants.BSP_MIN_PARTITION_SIZE
    if width < min_size * 2 or height < min_size * 2 then
        local leaf = create_leaf_node(bounds)
        leaf.parent = parent
        return leaf
    end

    -- Choose split axis and position
    local axis = choose_split_axis(bounds)
    local split_pos = random_split_position(bounds, axis)

    -- Split partition
    local left_bounds, right_bounds = split_partition(bounds, axis, split_pos)

    -- Create node
    local node = {
        id = get_next_node_id(),
        is_leaf = false,
        bounds = bounds,
        room = nil,
        left_child = nil,
        right_child = nil,
        parent = parent,
        split_axis = axis,
        split_position = split_pos
    }

    -- Recursively generate children
    node.left_child = generate_bsp_tree_recursive(left_bounds, depth + 1, max_depth, node)
    node.right_child = generate_bsp_tree_recursive(right_bounds, depth + 1, max_depth, node)

    return node
end

-- =============================================================================
-- PUBLIC API
-- =============================================================================

-- Generate BSP tree
-- grid_size: Size of the grid (assumes square grid)
-- max_depth: Maximum recursion depth
-- Returns: Root BSPNode
function BSPGenerator.generate_tree(grid_size, max_depth)
    reset_node_counter()

    print("[BSP] Generating tree (grid_size=" .. grid_size .. ", max_depth=" .. max_depth .. ")...")

    local bounds = {
        row_min = 1,
        row_max = grid_size,
        col_min = 1,
        col_max = grid_size
    }

    local root = generate_bsp_tree_recursive(bounds, 0, max_depth, nil)

    print("[BSP] Tree generated with " .. node_id_counter .. " nodes")

    return root
end

-- Collect all leaf nodes from BSP tree
-- root: Root BSPNode
-- Returns: Array of leaf BSPNodes
function BSPGenerator.collect_leaf_nodes(root)
    local leaves = {}

    local function traverse(node)
        if node.is_leaf then
            table.insert(leaves, node)
        else
            if node.left_child then traverse(node.left_child) end
            if node.right_child then traverse(node.right_child) end
        end
    end

    traverse(root)

    print("[BSP] Collected " .. #leaves .. " leaf nodes")

    return leaves
end

-- Debug: Print BSP tree structure
function BSPGenerator.print_tree(node, indent)
    indent = indent or ""

    if node.is_leaf then
        print(indent .. "Leaf #" .. node.id ..
              " bounds=[" .. node.bounds.row_min .. "," .. node.bounds.row_max ..
              " x " .. node.bounds.col_min .. "," .. node.bounds.col_max .. "]")
    else
        print(indent .. "Node #" .. node.id ..
              " split=" .. node.split_axis ..
              " pos=" .. node.split_position)
        if node.left_child then
            BSPGenerator.print_tree(node.left_child, indent .. "  ")
        end
        if node.right_child then
            BSPGenerator.print_tree(node.right_child, indent .. "  ")
        end
    end
end

print("[BSP GENERATOR] Loaded successfully")
