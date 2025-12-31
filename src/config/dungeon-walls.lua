--[[
    config/dungeon-walls.lua

    Wall type definitions for dungeon generation

    Contains:
    - Destructible types for walls
    - Weighted selection for variety
    - Scale ranges for visual diversity
--]]

DungeonWalls = {}

-- =============================================================================
-- WALL TYPE: SUMMER (Summer Forest theme)
-- =============================================================================
--
-- IMPORTANT: Replace 'FTtw' with your custom destructible FOURCC from the World Editor
-- To find your FOURCC: Object Editor → Destructibles → Your Custom Tree → Raw Data (4-char code)
--
DungeonWalls.summer = {
    name = "Summer Forest",
    destructibles = {
        -- TODO: Replace FourCC('FTtw') with your custom summer tree FOURCC
        -- Example: FourCC('Tsmt') for a tree named "Tree Summer"
        {fourcc = FourCC('FTtw'), weight = 100, scale_min = 0.6, scale_max = 1.0},
    }
}

-- =============================================================================
-- WALL TYPE: WINTER (Winter Forest theme)
-- =============================================================================
--
-- IMPORTANT: Replace 'WTtw' with your custom destructible FOURCC from the World Editor
--
DungeonWalls.winter = {
    name = "Winter Forest",
    destructibles = {
        -- TODO: Replace FourCC('WTtw') with your custom winter tree FOURCC
        -- Example: FourCC('Twin') for a tree named "Tree Winter"
        {fourcc = FourCC('WTtw'), weight = 100, scale_min = 0.6, scale_max = 1.0},
    }
}

-- =============================================================================
-- WALL TYPE: EVIL (Evil/Dark Forest theme)
-- =============================================================================
--
-- IMPORTANT: Replace 'ATtr' with your custom destructible FOURCC from the World Editor
--
DungeonWalls.evil = {
    name = "Evil Forest",
    destructibles = {
        -- TODO: Replace FourCC('ATtr') with your custom evil tree FOURCC
        -- Example: FourCC('Tevl') for a tree named "Tree Evil"
        {fourcc = FourCC('ATtr'), weight = 100, scale_min = 0.6, scale_max = 1.0},
    }
}

-- =============================================================================
-- WEIGHTED SELECTION ALGORITHM
-- =============================================================================

-- Select a random destructible from the list using weighted probabilities
function DungeonWalls.select_weighted_destructible(destructible_list)
    -- Calculate total weight
    local total_weight = 0
    for _, destructible in ipairs(destructible_list) do
        total_weight = total_weight + destructible.weight
    end

    -- Random selection based on weight
    local random_value = math.random() * total_weight
    local cumulative_weight = 0

    for _, destructible in ipairs(destructible_list) do
        cumulative_weight = cumulative_weight + destructible.weight
        if random_value <= cumulative_weight then
            return destructible
        end
    end

    -- Fallback (should never happen)
    return destructible_list[1]
end

-- =============================================================================
-- ACCESSOR FUNCTIONS
-- =============================================================================

-- Get wall type by key
function DungeonWalls.get(wall_type_key)
    return DungeonWalls[wall_type_key]
end

-- Get all wall type keys
function DungeonWalls.get_all_keys()
    return {"summer", "winter", "evil"}
end

-- Get wall type display name
function DungeonWalls.get_name(wall_type_key)
    local wall_type = DungeonWalls[wall_type_key]
    return wall_type and wall_type.name or "Unknown"
end

print("[DUNGEON WALLS] Loaded successfully (3 forest types: summer, winter, evil)")
