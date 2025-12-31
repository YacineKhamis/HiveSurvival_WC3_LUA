--[[
    utils/math.lua

    Mathematical utility functions
    Simplified from W3LuaEnv (removed distance caching for simplicity)

    Contains:
    - Distance calculations
    - Collision detection (circle, rectangle)
    - Geometric functions
    - Random generation utilities
    - Math helpers (clamp, lerp, round)
--]]

MathUtils = {}

-- =============================================================================
-- DISTANCE CALCULATIONS
-- =============================================================================

-- Calculate distance between two points
function MathUtils.calculate_distance(pos1, pos2)
    local dx = pos2.x - pos1.x
    local dy = pos2.y - pos1.y
    return math.sqrt(dx * dx + dy * dy)
end

-- Calculate distance without using position tables (faster)
function MathUtils.calculate_distance_raw(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

-- Calculate distance squared (faster, useful for comparisons)
function MathUtils.calculate_distance_squared(pos1, pos2)
    local dx = pos2.x - pos1.x
    local dy = pos2.y - pos1.y
    return dx * dx + dy * dy
end

-- =============================================================================
-- COLLISION DETECTION - CIRCLES
-- =============================================================================

-- Check if two circles overlap
-- circle = {x, y, radius}
function MathUtils.check_collision_circle_circle(circle1, circle2)
    local distance = MathUtils.calculate_distance(
        {x = circle1.x, y = circle1.y},
        {x = circle2.x, y = circle2.y}
    )
    return distance < (circle1.radius + circle2.radius)
end

-- Check if a point is inside a circle
-- point = {x, y}, circle = {x, y, radius}
function MathUtils.point_in_circle(point, circle)
    local dx = point.x - circle.x
    local dy = point.y - circle.y
    local distance_squared = dx * dx + dy * dy
    return distance_squared <= (circle.radius * circle.radius)
end

-- =============================================================================
-- COLLISION DETECTION - RECTANGLES
-- =============================================================================

-- Check if two rectangles overlap (AABB - Axis-Aligned Bounding Box)
-- rect = {x (center), y (center), width, height}
function MathUtils.check_collision_rect_rect(rect1, rect2)
    local half_width1 = rect1.width / 2
    local half_height1 = rect1.height / 2
    local half_width2 = rect2.width / 2
    local half_height2 = rect2.height / 2

    local overlap_x = math.abs(rect1.x - rect2.x) < (half_width1 + half_width2)
    local overlap_y = math.abs(rect1.y - rect2.y) < (half_height1 + half_height2)

    return overlap_x and overlap_y
end

-- Check if a point is inside a rectangle
-- point = {x, y}, rect = {x (center), y (center), width, height}
function MathUtils.point_in_rect(point, rect)
    local half_width = rect.width / 2
    local half_height = rect.height / 2

    local in_x = point.x >= (rect.x - half_width) and point.x <= (rect.x + half_width)
    local in_y = point.y >= (rect.y - half_height) and point.y <= (rect.y + half_height)

    return in_x and in_y
end

-- =============================================================================
-- COLLISION DETECTION - CIRCLE vs RECTANGLE
-- =============================================================================

-- Check if a circle and rectangle overlap
function MathUtils.check_collision_circle_rect(circle, rect)
    local half_width = rect.width / 2
    local half_height = rect.height / 2

    -- Find closest point on rectangle to circle center
    local closest_x = math.max(rect.x - half_width, math.min(circle.x, rect.x + half_width))
    local closest_y = math.max(rect.y - half_height, math.min(circle.y, rect.y + half_height))

    -- Calculate distance from closest point to circle center
    local dx = circle.x - closest_x
    local dy = circle.y - closest_y
    local distance_squared = dx * dx + dy * dy

    return distance_squared < (circle.radius * circle.radius)
end

-- =============================================================================
-- GEOMETRIC FUNCTIONS
-- =============================================================================

-- Calculate angle between two points (in degrees)
-- 0° = East, 90° = North, 180° = West, 270° = South
function MathUtils.calculate_angle(from_pos, to_pos)
    local dx = to_pos.x - from_pos.x
    local dy = to_pos.y - from_pos.y
    local angle_rad = math.atan(dy, dx)  -- Lua 5.3+ uses math.atan with 2 args
    local angle_deg = math.deg(angle_rad)
    return angle_deg
end

-- Normalize angle to 0-360 range
function MathUtils.normalize_angle(angle)
    while angle < 0 do
        angle = angle + 360
    end
    while angle >= 360 do
        angle = angle - 360
    end
    return angle
end

-- Calculate a point at a given distance and angle from a start position
-- Uses POLAR OFFSET (Hiveworkshop recommended pattern)
function MathUtils.point_from_angle_distance(start_pos, angle_deg, distance)
    local angle_rad = math.rad(angle_deg)
    return {
        x = start_pos.x + distance * math.cos(angle_rad),
        y = start_pos.y + distance * math.sin(angle_rad)
    }
end

-- =============================================================================
-- RANDOM GENERATION
-- =============================================================================

-- Generate random float between min and max
function MathUtils.random_float(min_val, max_val)
    return min_val + math.random() * (max_val - min_val)
end

-- Generate random integer between min and max (inclusive)
function MathUtils.random_int(min_val, max_val)
    return math.floor(MathUtils.random_float(min_val, max_val + 0.9999))
end

-- Generate random offset within a radius (POLAR distribution)
-- Returns {x, y} offset from center
function MathUtils.random_offset_in_radius(max_radius)
    local angle = math.random() * 2 * math.pi
    local radius = math.random() * max_radius
    return {
        x = radius * math.cos(angle),
        y = radius * math.sin(angle)
    }
end

-- Generate random position within a rectangle
function MathUtils.random_position_in_rect(rect)
    local half_width = rect.width / 2
    local half_height = rect.height / 2
    return {
        x = MathUtils.random_float(rect.x - half_width, rect.x + half_width),
        y = MathUtils.random_float(rect.y - half_height, rect.y + half_height)
    }
end

-- Generate random position within a circle
function MathUtils.random_position_in_circle(circle)
    local offset = MathUtils.random_offset_in_radius(circle.radius)
    return {
        x = circle.x + offset.x,
        y = circle.y + offset.y
    }
end

-- =============================================================================
-- MATH UTILITIES
-- =============================================================================

-- Clamp a value between min and max
function MathUtils.clamp(value, min_val, max_val)
    return math.max(min_val, math.min(value, max_val))
end

-- Linear interpolation between two values
function MathUtils.lerp(a, b, t)
    return a + (b - a) * MathUtils.clamp(t, 0, 1)
end

-- Modulo operation (handles negative numbers correctly)
function MathUtils.mod(a, b)
    return a - math.floor(a / b) * b
end

-- Round to N decimal places
function MathUtils.round(value, decimals)
    local mult = 10 ^ (decimals or 0)
    return math.floor(value * mult + 0.5) / mult
end

-- =============================================================================
-- VALIDATION TEST (3-4-5 Triangle)
-- =============================================================================

-- Test function: 3-4-5 right triangle should have hypotenuse of 5
function MathUtils.test_distance_calculation()
    local point1 = {x = 0, y = 0}
    local point2 = {x = 300, y = 400}
    local distance = MathUtils.calculate_distance(point1, point2)
    local expected = 500

    if MathUtils.round(distance, 0) == expected then
        print("[MATH] Distance test PASSED (3-4-5 triangle = 500)")
        return true
    else
        print("[MATH] Distance test FAILED (expected " .. expected .. ", got " .. distance .. ")")
        return false
    end
end

-- =============================================================================
-- PERLIN NOISE (2D)
-- =============================================================================

-- Bruit pseudo-aléatoire 2D simple et robuste
-- Retourne une valeur entre -1 et 1 GARANTIE
-- x, y: coordonnées (peuvent être float)
-- seed: graine pour reproductibilité (optionnel)
function MathUtils.perlin_noise_2d(x, y, seed)
    seed = seed or 0

    -- Fonction de hash ultra-simple qui GARANTIT [-1, 1]
    local function noise_hash(ix, iy, s)
        -- Combiner les coordonnées et le seed
        local n = ix + iy * 57 + s * 131
        -- Générer pseudo-random entre 0 et 1
        n = (n * n * 15731 + 789221) % 2147483647
        local val = (n % 10000) / 10000.0  -- Entre 0 et 1
        return val * 2.0 - 1.0  -- Convertir à [-1, 1]
    end

    -- Interpolation cosinus (plus smooth que linéaire)
    local function interpolate(a, b, t)
        local ft = t * 3.1415927
        local f = (1.0 - math.cos(ft)) * 0.5
        return a * (1.0 - f) + b * f
    end

    -- Coordonnées de grille (entiers)
    local ix = math.floor(x)
    local iy = math.floor(y)

    -- Position fractionnelle dans la cellule [0, 1)
    local fx = x - ix
    local fy = y - iy

    -- Valeurs aux 4 coins
    local v1 = noise_hash(ix,     iy,     seed)
    local v2 = noise_hash(ix + 1, iy,     seed)
    local v3 = noise_hash(ix,     iy + 1, seed)
    local v4 = noise_hash(ix + 1, iy + 1, seed)

    -- Interpoler en X
    local i1 = interpolate(v1, v2, fx)
    local i2 = interpolate(v3, v4, fx)

    -- Interpoler en Y
    local result = interpolate(i1, i2, fy)

    -- GARANTIR que le résultat est entre -1 et 1
    if result > 1.0 then result = 1.0 end
    if result < -1.0 then result = -1.0 end

    return result
end

-- Bruit de Perlin multi-octaves (fractal)
-- Combine plusieurs fréquences pour plus de détail
--
-- Paramètres:
-- x, y: coordonnées
-- octaves: nombre de niveaux de détail (défaut: 3)
--          Plus = plus de détails fins, mais plus lent
-- persistence: diminution d'amplitude par octave (défaut: 0.5)
--              0.5 = chaque octave a la moitié de l'amplitude précédente
-- scale: taille des features (défaut: 1.0)
--        Plus grand = ondulations plus larges
-- seed: graine (défaut: 0)
--
-- Retourne: valeur entre -1 et 1 (normalisée)
function MathUtils.perlin_octaves(x, y, octaves, persistence, scale, seed)
    octaves = octaves or 3
    persistence = persistence or 0.5
    scale = scale or 1.0
    seed = seed or 0

    local total = 0
    local frequency = 1
    local amplitude = 1
    local max_value = 0  -- Pour normalisation

    -- Accumuler les octaves
    for i = 1, octaves do
        -- Sample avec fréquence croissante
        total = total + MathUtils.perlin_noise_2d(
            x * frequency / scale,
            y * frequency / scale,
            seed + i  -- Seed différente par octave
        ) * amplitude

        -- Accumuler amplitude max pour normalisation
        max_value = max_value + amplitude

        -- Prochaine octave : 2x fréquence, amplitude réduite
        amplitude = amplitude * persistence
        frequency = frequency * 2
    end

    -- Normaliser à [-1, 1]
    return total / max_value
end

print("[MATH] Loaded successfully")
