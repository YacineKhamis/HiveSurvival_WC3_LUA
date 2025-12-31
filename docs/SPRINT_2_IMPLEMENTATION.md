# Sprint 2 : Génération Organique des Bases (Perlin Noise)

**Durée estimée :** 4-6 heures
**Complexité :** MOYENNE
**Dépendances :** Aucune

---

## Vue d'ensemble

Ce sprint implémente la déformation organique des contours de bases en utilisant du bruit de Perlin. Les bases passeront de rectangles stricts à des formes ondulées naturelles.

**Objectif :** Remplacer les rectangles par des formes organiques tout en préservant :
- La connectivité (validation BFS doit passer)
- Le centre des rooms (pour les connexions corridors)
- La performance (< 5 secondes génération totale)

---

## Contexte technique

### Algorithme de Perlin Noise

**Concept :**
- Fonction de bruit 2D qui génère des valeurs pseudo-aléatoires lisses
- Utilisée pour déformer les bordures des rectangles
- Multi-octaves (fractal) pour plus de détail

**Paramètres clés :**
- `scale` : Taille des "ondulations" (plus grand = ondulations plus larges)
- `strength` : Amplitude de la déformation (en cellules)
- `octaves` : Niveaux de détail (2-4 recommandé)
- `persistence` : Diminution d'amplitude entre octaves

### Architecture procédurale actuelle

**Pipeline :**
1. BSP Tree → partitions
2. `RoomGenerator.create_rooms()` → rectangles dans partitions
3. **Modification ici** : Au lieu de remplir rectangle complet, tester chaque cellule
4. Corridors connectent via `center_row/col`

**Fichiers concernés :**
- `src/utils/math.lua` (241 lignes) - Ajouter Perlin noise
- `src/systems/proc-gen-rooms.lua` (345 lignes) - Modifier génération

---

## Fichiers à lire en premier

1. **`src/utils/math.lua`**
   - Structure actuelle : distance, collision, géométrie, random
   - Fin du fichier (ligne 241) : où ajouter Perlin noise

2. **`src/systems/proc-gen-rooms.lua`**
   - Lignes 56-89 : `fill_rectangular_room_cells()` - fonction à modifier
   - Lignes 69-78 : Boucle de remplissage rectangulaire actuelle

3. **`src/config/constants.lua`** (référence)
   - Ligne 84-86 : `ROOM_PADDING_MIN/MAX`, `ROOM_MIN_SIZE`

---

## Partie 1 : Implémentation Perlin Noise

### État actuel de math.lua

**Fichier : `src/utils/math.lua` (241 lignes)**

**Lignes 239-241 : fin du fichier AVANT modification**
```lua
    end
end

print("[MATH] Loaded successfully")
```

---

### Implémentation détaillée

#### Étape 1.1 : Ajouter Perlin 2D de base

**Localisation :** Insérer AVANT la ligne 241 (`print("[MATH] Loaded successfully")`)

**Code à ajouter :**

```lua
-- =============================================================================
-- PERLIN NOISE (2D)
-- =============================================================================

-- Perlin noise namespace
MathUtils.perlin_noise = {}

-- Perlin 2D simplifié avec interpolation smooth
-- Retourne une valeur entre -1 et 1
-- x, y: coordonnées (peuvent être float)
-- seed: graine pour reproductibilité (optionnel)
function MathUtils.perlin_noise_2d(x, y, seed)
    seed = seed or 0

    -- Hash function simple (pseudo-random gradient)
    -- Utilise des nombres premiers pour éviter patterns
    local function hash(ix, iy)
        local h = (ix * 374761393 + iy * 668265263 + seed) % 4294967296
        return (h / 4294967296) * 2 - 1  -- Normalise à [-1, 1]
    end

    -- Interpolation smoothstep (courbe S)
    -- Évite les discontinuités aux bordures de grille
    local function smoothstep(t)
        return t * t * (3 - 2 * t)  -- 3t² - 2t³
    end

    -- Coordonnées de grille (entiers)
    local ix = math.floor(x)
    local iy = math.floor(y)

    -- Position fractionnelle dans la cellule [0, 1)
    local fx = x - ix
    local fy = y - iy

    -- Hash des 4 coins de la cellule de grille
    local g00 = hash(ix,     iy)      -- Bas-gauche
    local g10 = hash(ix + 1, iy)      -- Bas-droite
    local g01 = hash(ix,     iy + 1)  -- Haut-gauche
    local g11 = hash(ix + 1, iy + 1)  -- Haut-droite

    -- Interpolation bilinéaire avec smoothstep
    local sx = smoothstep(fx)  -- Interpolation X smooth
    local sy = smoothstep(fy)  -- Interpolation Y smooth

    -- Interpoler horizontalement
    local a = g00 * (1 - sx) + g10 * sx  -- Bas
    local b = g01 * (1 - sx) + g11 * sx  -- Haut

    -- Interpoler verticalement
    return a * (1 - sy) + b * sy
end
```

**Position exacte :** Insérer entre ligne 238 et ligne 241

---

#### Étape 1.2 : Ajouter Perlin multi-octaves (fractal)

**Localisation :** Juste après `perlin_noise_2d()`, avant `print("[MATH]")`

**Code à ajouter (suite du précédent) :**

```lua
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
```

---

### Checkpoints validation Partie 1

**✓ Checkpoint 1.1 :** Après ajout perlin_noise_2d
- [ ] Code inséré avant `print("[MATH]")`
- [ ] Fonctions `hash()` et `smoothstep()` locales
- [ ] Retourne valeur entre -1 et 1

**✓ Checkpoint 1.2 :** Après ajout perlin_octaves
- [ ] Fonction prend 6 paramètres
- [ ] Boucle for de 1 à octaves
- [ ] Normalisation finale `total / max_value`

**✓ Checkpoint 1.3 :** Test syntaxique
```lua
-- Tester en ajoutant temporairement avant print("[MATH]"):
local test_value = MathUtils.perlin_octaves(10, 20, 3, 0.5, 1.0, 42)
print("[MATH] Perlin test value: " .. test_value)  -- Devrait être entre -1 et 1
```

---

## Partie 2 : Déformation organique des rooms

### État actuel de proc-gen-rooms.lua

**Fichier : `src/systems/proc-gen-rooms.lua`**

**Lignes 53-54 : AVANT les fonctions AVANT modification**
```lua
end

-- Generate room cells for a rectangular room
local function fill_rectangular_room_cells(room, partition)
```

**Lignes 56-89 : fill_rectangular_room_cells() AVANT modification**
```lua
local function fill_rectangular_room_cells(room, partition)
    local cells = {}

    -- Calculate room position in partition (with padding)
    local padding = math.random(room_padding_min, room_padding_max)

    local width = partition.bounds.col_max - partition.bounds.col_min + 1 - (padding * 2)
    local height = partition.bounds.row_max - partition.bounds.row_min + 1 - (padding * 2)

    -- Clamp to minimum size
    width = math.max(width, room_min_size)
    height = math.max(height, room_min_size)

    -- Calculate starting position (centered in partition)
    local start_row = partition.bounds.row_min + padding
    local start_col = partition.bounds.col_min + padding

    -- Fill cells
    for row = start_row, start_row + height - 1 do
        for col = start_col, start_col + width - 1 do
            table.insert(cells, {row, col})  -- TOUS les cells inclus (rectangle)
        end
    end

    -- Update room properties
    room.width = width
    room.height = height
    room.center_row = start_row + math.floor(height / 2)
    room.center_col = start_col + math.floor(width / 2)
    room.cells = cells

    -- Initialize doors array (will be filled by corridor generator)
    room.doors = {}
end
```

**Problème actuel :** Tous les cells du rectangle sont ajoutés inconditionnellement.

---

### Implémentation détaillée

#### Étape 2.1 : Ajouter configuration organique

**Localisation :** Après ligne 53 (après `end` de `choose_room_shape()`), avant ligne 55

**Code à ajouter :**

```lua
-- =============================================================================
-- ORGANIC ROOM CONFIGURATION
-- =============================================================================

-- Feature flag pour activer/désactiver déformation organique
local ORGANIC_ENABLED = true

-- Paramètres de déformation
local ORGANIC_NOISE_SCALE = 3.0      -- Taille des ondulations (cells)
                                     -- Plus grand = ondulations plus larges
                                     -- 3.0 = ondulations ~3 cells de large

local ORGANIC_NOISE_STRENGTH = 2.0   -- Amplitude déformation (cells)
                                     -- Force de la déformation aux bords
                                     -- 2.0 = ±2 cells de variation

local ORGANIC_MIN_CENTER_RADIUS = 3  -- Rayon centre toujours inclus (cells)
                                     -- Zone safe jamais déformée
                                     -- Garantit connexions corridors
```

**Position exacte :** Entre lignes 53 et 55

---

#### Étape 2.2 : Créer fonction de test organique

**Localisation :** Juste après les constantes, avant `fill_rectangular_room_cells()`

**Code à ajouter :**

```lua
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
    -- Utilise 3 octaves pour détail suffisant
    local noise = MathUtils.perlin_octaves(
        row,                      -- X coordinate
        col,                      -- Y coordinate
        3,                        -- octaves (détail)
        0.5,                      -- persistence
        ORGANIC_NOISE_SCALE,      -- scale (taille ondulations)
        noise_seed                -- seed unique par room
    )

    -- Facteur de déformation plus fort aux bords
    -- edge_factor = 0 au centre, 1 aux bords
    local edge_factor = 1 - normalized_dist_to_edge

    -- Seuil de déformation
    -- Aux bords: ±ORGANIC_NOISE_STRENGTH * noise
    -- Au centre: ~0 (pas de déformation)
    local threshold = ORGANIC_NOISE_STRENGTH * edge_factor * noise

    -- Inclure si au-dessus du seuil
    -- threshold négatif = exclure cellule (creuse le bord)
    -- threshold positif = inclure cellule (étend le bord)
    -- -0.3 = ajustement pour forme générale
    return threshold > -0.3
end
```

**Points clés de l'algorithme :**
1. **Centre safe** : Rayon de 3 cells toujours inclus
2. **Bounds check** : Pas de débordement hors rectangle de base
3. **Noise sampling** : 3 octaves pour détail
4. **Edge factor** : Déformation progressive (forte aux bords, nulle au centre)
5. **Threshold** : -0.3 ajustement empirique pour formes raisonnables

---

#### Étape 2.3 : Modifier fill_rectangular_room_cells()

**Localisation :** Remplacer lignes 56-89 (fonction complète)

**Code AVANT (lignes 56-89) :**
```lua
local function fill_rectangular_room_cells(room, partition)
    local cells = {}

    -- Calculate room position in partition (with padding)
    local padding = math.random(room_padding_min, room_padding_max)

    local width = partition.bounds.col_max - partition.bounds.col_min + 1 - (padding * 2)
    local height = partition.bounds.row_max - partition.bounds.row_min + 1 - (padding * 2)

    -- Clamp to minimum size
    width = math.max(width, room_min_size)
    height = math.max(height, room_min_size)

    -- Calculate starting position (centered in partition)
    local start_row = partition.bounds.row_min + padding
    local start_col = partition.bounds.col_min + padding

    -- Fill cells
    for row = start_row, start_row + height - 1 do
        for col = start_col, start_col + width - 1 do
            table.insert(cells, {row, col})
        end
    end

    -- Update room properties
    room.width = width
    room.height = height
    room.center_row = start_row + math.floor(height / 2)
    room.center_col = start_col + math.floor(width / 2)
    room.cells = cells

    -- Initialize doors array (will be filled by corridor generator)
    room.doors = {}
end
```

**Code APRÈS (remplacer entièrement lignes 56-89) :**
```lua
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
    -- Utilise room ID * grand nombre pour éviter patterns
    local noise_seed = room.id * 12345

    -- Calculate starting position
    local start_row = center_row - math.floor(height / 2)
    local start_col = center_col - math.floor(width / 2)

    -- Fill cells avec déformation organique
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

    -- Update room properties
    room.width = width
    room.height = height
    room.center_row = center_row  -- IMPORTANT: utilisé par corridors
    room.center_col = center_col  -- IMPORTANT: utilisé par corridors
    room.cells = cells

    -- Initialize doors array (will be filled by corridor generator)
    room.doors = {}
end
```

**Changements clés :**
1. Ligne 71: `center_row/col` calculés EN PREMIER (pas `start_row/col`)
2. Ligne 75: Seed unique `room.id * 12345`
3. Ligne 78: `start_row/col` dérivés du centre
4. Ligne 83-92: Test organique pour chaque cellule
5. Ligne 95: Ajout conditionnel (`if include_cell`)
6. Ligne 102-103: `center_row/col` préservés (corridors utilisent ça)

---

### Checkpoints validation Partie 2

**✓ Checkpoint 2.1 :** Après ajout configuration
- [ ] Constantes entre lignes 54-67 environ
- [ ] `ORGANIC_ENABLED = true`
- [ ] 3 paramètres : SCALE, STRENGTH, MIN_CENTER_RADIUS

**✓ Checkpoint 2.2 :** Après ajout is_cell_in_organic_room
- [ ] Fonction prend 7 paramètres
- [ ] Utilise `MathUtils.perlin_octaves()`
- [ ] 3 règles : centre safe, bounds check, noise test

**✓ Checkpoint 2.3 :** Après modification fill_rectangular_room_cells
- [ ] `center_row/col` calculés avant `start_row/col`
- [ ] Boucle contient `if ORGANIC_ENABLED`
- [ ] Appel à `is_cell_in_organic_room()`
- [ ] Ajout conditionnel `if include_cell`

---

## Tests de validation

### Test 1 : Syntaxe et chargement

```bash
# Compiler la map ou charger dans World Editor
# Vérifier aucune erreur Lua au chargement
```

**Attentes :**
- Aucune erreur syntaxe
- Message "[MATH] Loaded successfully"
- Message "[ROOM GENERATOR] Loaded successfully"

---

### Test 2 : Génération basique

**Procédure :**
1. Charger la map
2. Attendre fin génération (~3-5 secondes)
3. Observer la map

**Vérifications :**
- [ ] Génération se termine (pas de freeze)
- [ ] Temps < 5 secondes (check console)
- [ ] Bases visibles sur la map
- [ ] Formes apparaissent organiques (pas rectangles parfaits)

---

### Test 3 : Connectivité (CRITIQUE)

**Procédure :**
1. Charger la map
2. Vérifier console pour messages BFS validation

**Messages attendus :**
```
[PROC GEN] Validating connectivity...
[PROC GEN] BFS from hub: X bases reached
[PROC GEN] Connectivity validation PASSED
```

**Si échec :**
- Message "X bases are isolated"
- Check `ORGANIC_MIN_CENTER_RADIUS` (augmenter à 4-5)
- Check `ORGANIC_NOISE_STRENGTH` (réduire à 1.5)

---

### Test 4 : Comparaison visuelle

**Test Avant/Après :**

1. **Désactiver organic** :
   ```lua
   local ORGANIC_ENABLED = false
   ```
   Générer map → voir rectangles stricts

2. **Activer organic** :
   ```lua
   local ORGANIC_ENABLED = true
   ```
   Générer map → voir formes ondulées

**Critères :**
- [ ] Formes clairement différentes
- [ ] Organic = contours irréguliers
- [ ] Centre toujours visible/accessible
- [ ] Densité de forêt autour raisonnable

---

### Test 5 : Ajustement paramètres

Tester différentes valeurs pour comprendre l'effet :

**Test 5.1 : Amplitude**
```lua
ORGANIC_NOISE_STRENGTH = 1.0  -- Déformation subtle
ORGANIC_NOISE_STRENGTH = 3.0  -- Déformation forte
```

**Test 5.2 : Échelle**
```lua
ORGANIC_NOISE_SCALE = 1.5  -- Ondulations serrées
ORGANIC_NOISE_SCALE = 5.0  -- Ondulations larges
```

**Test 5.3 : Centre safe**
```lua
ORGANIC_MIN_CENTER_RADIUS = 2  -- Centre petit (risqué)
ORGANIC_MIN_CENTER_RADIUS = 5  -- Centre large (safe)
```

---

### Test 6 : Performance

**Procédure :**
1. Charger map avec bsp_depth = 5 (32-48 bases)
2. Mesurer temps génération
3. Charger map avec bsp_depth = 6 (64-96 bases)
4. Mesurer temps génération

**Cibles :**
- Depth 5 : < 5 secondes
- Depth 6 : < 8 secondes

**Si trop lent :**
- Réduire octaves de 3 à 2 dans `is_cell_in_organic_room()`
- Réduire `ORGANIC_NOISE_SCALE` (moins de calculs)

---

## Dépannage (Troubleshooting)

### Problème : Bases isolées

**Symptôme :** Message "X bases are isolated"

**Causes possibles :**
1. Déformation trop forte coupe corridors
2. Centre safe trop petit

**Solutions :**
```lua
-- Solution 1: Augmenter zone safe
local ORGANIC_MIN_CENTER_RADIUS = 4  -- ou 5

-- Solution 2: Réduire amplitude
local ORGANIC_NOISE_STRENGTH = 1.5

-- Solution 3: Désactiver temporairement
local ORGANIC_ENABLED = false
```

---

### Problème : Formes trop rectangulaires

**Symptôme :** Formes organic ressemblent encore aux rectangles

**Causes possibles :**
1. `NOISE_STRENGTH` trop faible
2. `NOISE_SCALE` inadapté

**Solutions :**
```lua
-- Augmenter amplitude
local ORGANIC_NOISE_STRENGTH = 3.0

-- Ajuster échelle
local ORGANIC_NOISE_SCALE = 2.5
```

---

### Problème : Formes bizarres/cassées

**Symptôme :** Bases avec trous, formes non connexes

**Causes possibles :**
1. Threshold trop restrictif
2. Edge factor incorrect

**Solutions :**
```lua
-- Dans is_cell_in_organic_room(), ligne ~104:
-- Ajuster threshold de -0.3 à -0.5 (plus permissif)
return threshold > -0.5  -- au lieu de -0.3
```

---

### Problème : Performance dégradée

**Symptôme :** Génération > 10 secondes

**Solutions :**
```lua
-- Dans is_cell_in_organic_room():
-- Réduire octaves de 3 à 2
local noise = MathUtils.perlin_octaves(
    row, col,
    2,  -- 3 → 2 octaves
    0.5, ORGANIC_NOISE_SCALE, noise_seed
)
```

---

## Récapitulatif Sprint 2

### Fichiers modifiés

1. **`src/utils/math.lua`**
   - Ajout : `perlin_noise_2d()` (avant ligne 241)
   - Ajout : `perlin_octaves()` (avant ligne 241)
   - ~80 lignes de code ajoutées

2. **`src/systems/proc-gen-rooms.lua`**
   - Ajout : Configuration ORGANIC (après ligne 53)
   - Ajout : `is_cell_in_organic_room()` (après config)
   - Modification : `fill_rectangular_room_cells()` (lignes 56-89)
   - ~90 lignes de code ajoutées/modifiées

### Checklist finale

- [ ] Perlin noise ajouté à math.lua
- [ ] Configuration ORGANIC ajoutée
- [ ] Fonction is_cell_in_organic_room implémentée
- [ ] fill_rectangular_room_cells modifié
- [ ] Génération réussit sans erreur
- [ ] Connectivité BFS passe
- [ ] Temps génération < 5 secondes (depth 5)
- [ ] Formes visuellement organiques
- [ ] Centre des rooms préservé
- [ ] Tests paramètres effectués

### Prochaines étapes

- **Sprint 3** : Goulots d'étranglement (chokepoints)
- **Sprint 4** : Documentation FR

---

**Version :** 1.0
**Date :** 2025-12-28
**Statut :** Prêt pour implémentation autonome
