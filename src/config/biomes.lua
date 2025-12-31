--[[
    config/biomes.lua

    Biome configurations for procedural generation

    Contains:
    - 4 biomes: Forest, Desert, Winter, Volcanic
    - Weighted destructible selection
    - Cluster parameters for natural distribution
    - Visual density configurations
--]]

Biomes = {}

-- =============================================================================
-- FOREST BIOME (Dense, Easy Difficulty)
-- =============================================================================

Biomes.forest = {
    name = "Forêt Dense",

    destructibles = {
        -- Summer Tree Wall (most common)
        {fourcc = FourCC('LTlt'), weight = 40, scale_min = 0.8, scale_max = 1.5},
        -- Felwood Tree Wall
        {fourcc = FourCC('FTtw'), weight = 30, scale_min = 0.9, scale_max = 1.3},
        -- Bush
        {fourcc = FourCC('LTbs'), weight = 20, scale_min = 0.7, scale_max = 1.0},
        -- Ashenvale Tree
        {fourcc = FourCC('ATtr'), weight = 10, scale_min = 0.9, scale_max = 1.4},
    },

    -- Placement parameters
    cluster_density = 0.8,          -- 80\x25 map coverage (very dense)
    cluster_size_min = 4,           -- 4-15 destructibles per cluster
    cluster_size_max = 15,
    cluster_radius = 200,           -- Cluster spread radius
    placement_probability = 0.85    -- 85\x25 chance per grid position
}

-- =============================================================================
-- DESERT BIOME (Sparse, Hard Difficulty)
-- =============================================================================

Biomes.desert = {
    name = "Désert Aride",

    destructibles = {
        -- Stone/Rock (most common)
        {fourcc = FourCC('WTst'), weight = 50, scale_min = 0.9, scale_max = 1.2},
        -- Dead Tree
        {fourcc = FourCC('DTfx'), weight = 30, scale_min = 0.8, scale_max = 1.1},
        -- Cactus
        {fourcc = FourCC('CTtr'), weight = 20, scale_min = 0.7, scale_max = 1.0},
    },

    -- Placement parameters
    cluster_density = 0.3,          -- 30\x25 coverage (very sparse)
    cluster_size_min = 2,           -- 2-8 destructibles per cluster
    cluster_size_max = 8,
    cluster_radius = 150,
    placement_probability = 0.60    -- 60\x25 chance per grid position
}

-- =============================================================================
-- WINTER BIOME (Medium Density, Medium Difficulty)
-- =============================================================================

Biomes.winter = {
    name = "Toundra Glacée",

    destructibles = {
        -- Snowy Tree Wall (most common)
        {fourcc = FourCC('WTtw'), weight = 50, scale_min = 0.9, scale_max = 1.4},
        -- Ice Tree Wall
        {fourcc = FourCC('ITtw'), weight = 30, scale_min = 0.8, scale_max = 1.2},
        -- Northrend Tree Wall
        {fourcc = FourCC('NTtw'), weight = 20, scale_min = 0.7, scale_max = 1.0},
    },

    -- Placement parameters
    cluster_density = 0.5,          -- 50\x25 coverage (medium)
    cluster_size_min = 3,           -- 3-12 destructibles per cluster
    cluster_size_max = 12,
    cluster_radius = 180,
    placement_probability = 0.70    -- 70\x25 chance per grid position
}

-- =============================================================================
-- VOLCANIC BIOME (Medium-High Density, Medium Difficulty)
-- =============================================================================

Biomes.volcanic = {
    name = "Terres Volcaniques",

    destructibles = {
        -- Burning Tree (medium common)
        {fourcc = FourCC('FTtw'), weight = 40, scale_min = 1.0, scale_max = 1.6},
        -- Lava Rock
        {fourcc = FourCC('Bdrg'), weight = 30, scale_min = 0.9, scale_max = 1.3},
        -- Burnt Rock
        {fourcc = FourCC('Bdrn'), weight = 30, scale_min = 0.8, scale_max = 1.2},
    },

    -- Placement parameters
    cluster_density = 0.6,          -- 60\x25 coverage (medium-high)
    cluster_size_min = 5,           -- 5-14 destructibles per cluster
    cluster_size_max = 14,
    cluster_radius = 220,
    placement_probability = 0.75    -- 75\x25 chance per grid position
}

-- =============================================================================
-- WEIGHTED SELECTION ALGORITHM
-- =============================================================================

-- Select a random destructible from the list using weighted probabilities
function Biomes.select_weighted_destructible(destructible_list)
    -- Calculate total weight
    local total_weight = 0
    for _, d in ipairs(destructible_list) do
        total_weight = total_weight + d.weight
    end

    -- Random value between 0 and total_weight
    local random_value = math.random() * total_weight
    local current_weight = 0

    -- Find which destructible this random value falls into
    for _, d in ipairs(destructible_list) do
        current_weight = current_weight + d.weight
        if random_value <= current_weight then
            return d
        end
    end

    -- Fallback (should never happen)
    return destructible_list[1]
end

-- =============================================================================
-- SCALE GENERATION
-- =============================================================================

-- Generate random scale within destructible's range
function Biomes.random_scale(destructible)
    return destructible.scale_min + math.random() * (destructible.scale_max - destructible.scale_min)
end

-- =============================================================================
-- UTILITY FUNCTIONS
-- =============================================================================

-- Get biome by key
function Biomes.get(biome_key)
    return Biomes[biome_key]
end

-- Get all biome keys
function Biomes.get_all_keys()
    return {"forest", "desert", "winter", "volcanic"}
end

-- Get biome display name
function Biomes.get_name(biome_key)
    local biome = Biomes[biome_key]
    return biome and biome.name or "Unknown"
end

print("[BIOMES] Loaded successfully (4 biomes configured)")
