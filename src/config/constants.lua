--[[
    config/constants.lua

    Global constants for Hive Survival Map

    Contains:
    - GameCache save parameters (CACHE_NAME, CODE_VERSION)
    - Wave and enemy parameters
    - FourCC codes
    - Rank system definitions
    - Map generation parameters
--]]

Constants = {}

-- =============================================================================
-- GAMECACHE SAVE/LOAD SYSTEM
-- =============================================================================

Constants.CACHE_NAME = "HiveSurvival"
Constants.CACHE_MISSION_KEY = "SaveData"
Constants.CODE_VERSION = 1  -- Increment when save format changes

-- =============================================================================
-- ENEMIES AND WAVES
-- =============================================================================

-- FourCC codes for enemies (wrapped with FourCC())
Constants.ZOMBIE_FOURCC = FourCC('nzom')  -- Zombie
Constants.BOSS_FOURCC = FourCC('nabo')    -- Abomination (boss)

-- Wave parameters
Constants.DEFAULT_WAVE_INTERVAL = 45      -- Seconds between waves
Constants.DEFAULT_TOTAL_WAVES = 60        -- Total number of waves
Constants.BOSS_WAVE_INTERVAL = 5          -- Boss every N waves

-- Enemy scaling
Constants.ZOMBIE_BASE_HP = 100            -- Base HP for zombies
Constants.ZOMBIE_HP_SCALING = 1.15        -- HP multiplier per wave
Constants.ZOMBIE_BASE_COUNT = 10          -- Base number of zombies
Constants.ZOMBIE_COUNT_SCALING = 1.08     -- Count multiplier per wave
Constants.BOSS_HP_MULTIPLIER = 10         -- Boss HP = zombie HP × 10

-- Rewards
Constants.PREMIUM_PER_BOSS = 5            -- Souls gained per boss kill

-- =============================================================================
-- PROCEDURAL GENERATION
-- =============================================================================

Constants.GRID_SIZE = 128                 -- WC3 native grid size
Constants.BATCH_SIZE = 50                 -- Destructibles per batch (OP limit)
Constants.BORDER_WIDTH = 500              -- Border without destructibles

-- Base sizes (in cells)
Constants.BASE_SIZE_SMALL = 2             -- Small base: 3x3 cells (384x384 units)
Constants.BASE_SIZE_MEDIUM = 3            -- Medium base: 5x5 cells (640x640 units)
Constants.BASE_SIZE_LARGE = 5             -- Large base: 8x8 cells (1024x1024 units)
Constants.BASE_SIZE_HUB = 8              -- Central hub: 12x12 cells (1536x1536 units)

-- Base placement constraints
Constants.BASE_MIN_SPACING = 16           -- Minimum distance between bases (1536 units)
Constants.BASE_EDGE_MARGIN = 6            -- Margin from map edges (768 units)

-- Road system
Constants.ROAD_WIDTH_NORMAL = 2           -- Normal road width (384 units)
Constants.ROAD_WIDTH_MAIN = 3             -- Main road width (512 units)
Constants.ROAD_CLEARANCE_CELLS = 1        -- Extra clearance around roads (cells)
Constants.EXTRA_ROAD_CONNECTIONS = 12      -- Extra nearest connections per base

-- Entrance system (from map edges)
Constants.ENTRANCE_COUNT_SIMPLE = 18       -- Summer: 8 entrances
Constants.ENTRANCE_COUNT_COMPLEX = 24     -- Winter: 12 entrances
Constants.ENTRANCE_COUNT_SPACIOUS = 32    -- Evil: 16 entrances
Constants.ENTRANCE_PATHWAY_WIDTH = 4      -- Width in cells (384 units)
Constants.ENTRANCE_SPACING_CELLS = 10     -- Min spacing between entrances (cells)

-- BSP (Binary Space Partitioning) Generation
Constants.BSP_MAX_DEPTH = 5               -- 32-64 bases (good balance)
Constants.BSP_MIN_PARTITION_SIZE = 15     -- Larger partitions for bigger rooms
Constants.BSP_SPLIT_VARIANCE = 0.2        -- Split randomness (40-60 range)

-- Room Generation (BALANCED: larger rooms, visible corridors)
Constants.ROOM_PADDING_MIN = 2            -- Moderate spacing for balanced layout
Constants.ROOM_PADDING_MAX = 4            -- Rooms get more space, less forest
Constants.ROOM_MIN_SIZE = 6               -- Larger minimum room size

-- Room Types
Constants.ROOM_ARENA_COUNT = 1            -- Only 1 arena (besides hub)
Constants.ROOM_CHOKEPOINT_RATIO = 0.3     -- pct of rooms that are chokepoints
Constants.ROOM_DEAD_END_CHANCE = 0.5      -- Chance terminal room is dead-end

-- Corridors
Constants.CORRIDOR_WIDTH_MIN = 3          -- Clear, visible corridors
Constants.CORRIDOR_WIDTH_MAX = 5          -- Wide enough to be prominent
Constants.CORRIDOR_SECONDARY_COUNT = 6    -- More connections for denser network

-- =============================================================================
-- RANK SYSTEM
-- =============================================================================

Constants.RANKS = {
    {kills = 0, name = "Recrue"},
    {kills = 100, name = "Survivant"},
    {kills = 500, name = "Vétéran"},
    {kills = 1000, name = "Élite"},
    {kills = 2500, name = "Maître"},
    {kills = 5000, name = "Légende"}
}

-- =============================================================================
-- PLAYERS
-- =============================================================================

Constants.MAX_PLAYERS = 8                 -- Max supported players
Constants.STARTING_GOLD = 500             -- Starting gold
Constants.STARTING_LUMBER = 250           -- Starting lumber
Constants.STARTING_LIVES = 20             -- Starting lives per player

-- =============================================================================
-- GAME TIMING
-- =============================================================================

Constants.PREP_TIME = 20                 -- Preparation time (3 minutes)
Constants.CAMERA_DISTANCE = 3300          -- Camera distance (zoom level)

-- =============================================================================
-- UTILITY FUNCTIONS
-- =============================================================================

-- Get rank name based on kills
function Constants.get_rank_name(total_kills)
    local rank_name = Constants.RANKS[1].name

    for i = #Constants.RANKS, 1, -1 do
        if total_kills >= Constants.RANKS[i].kills then
            rank_name = Constants.RANKS[i].name
            break
        end
    end

    return rank_name
end

-- Get rank index based on kills
function Constants.get_rank_index(total_kills)
    local rank_index = 1

    for i = #Constants.RANKS, 1, -1 do
        if total_kills >= Constants.RANKS[i].kills then
            rank_index = i
            break
        end
    end

    return rank_index
end

print("[CONSTANTS] Loaded successfully (Version " .. Constants.CODE_VERSION .. ")")
