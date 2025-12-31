# Sprint 3 : Goulots d'Étranglement (Chokepoints)

**Durée estimée :** 3-5 heures
**Complexité :** MOYENNE
**Dépendances :** Aucune

---

## Vue d'ensemble

Ce sprint ajoute des goulots d'étranglement (chokepoints) de 2 cellules de largeur (256×256 units) :
1. **Aux entrées de TOUTES les bases** (priorité HAUTE)
2. **Aléatoirement dans les corridors longs** (priorité BASSE, optionnel)

**Objectif :** Créer des points stratégiques défensifs sans casser la connectivité.

---

## Contexte technique

### Architecture actuelle des chemins

**Types de chemins :**
1. **Corridors L-shaped** : Connectent salles BSP adjacentes
   - Largeur actuelle : 3-5 cells (configurable)
   - Générés par `proc-gen-corridors.lua`

2. **Routes MST** : Connectent toutes les bases via hub
   - Largeur actuelle : 2-3 cells
   - Générés par `proc-gen.lua` avec Catmull-Rom splines

**Pipeline génération :**
1. BSP → Rooms
2. **Corridors L-shaped** → connectent rooms adjacentes
3. **Roads MST** → connectent toutes bases au hub
4. Grid marking → CELL_ROAD
5. Destructibles → arbres autour

---

## Fichiers à lire en premier

1. **`src/systems/proc-gen-corridors.lua`** (360 lignes)
   - Lignes 128-175 : `create_L_corridor()` - fonction principale
   - Regarder comment sont ajoutés les segments

2. **`src/systems/proc-gen.lua`** (2010 lignes)
   - Lignes 446-494 : `create_road()` - génération routes MST
   - Lignes 424-443 : `catmull_rom_interpolate()` - courbes

3. **`src/config/constants.lua`** (référence)
   - Ligne 94-95 : CORRIDOR_WIDTH_MIN/MAX
   - Ligne 66 : ROAD_WIDTH_NORMAL

---

## Partie 1 : Chokepoints aux entrées de bases

### Approche

**Concept :**
- Au lieu de largeur constante, varier la largeur selon position
- Aux extrémités (près doors) : 2 cells width
- Au milieu : largeur normale

**Pour corridors :** Modifier segments L
**Pour routes :** Modifier samples Catmull-Rom

---

### Implémentation Corridors (proc-gen-corridors.lua)

#### État actuel

**Fichier : `src/systems/proc-gen-corridors.lua`**

**Note importante sur la structure :**
Le fichier utilise des fonctions helper pour ajouter segments. Localiser :
- `add_horizontal_segment()` - ajoute segment horizontal
- `add_vertical_segment()` - ajoute segment vertical
- `create_L_corridor()` - fonction principale utilisant les helpers

---

#### Étape 1.1 : Ajouter constantes

**Localisation :** Début du fichier, après la déclaration du module (ligne ~17)

**Code à ajouter :**

```lua
-- =============================================================================
-- CHOKEPOINT CONFIGURATION
-- =============================================================================

-- Chokepoint parameters
local CHOKEPOINT_WIDTH = 2       -- Largeur chokepoint (cells)
                                 -- 2 cells = 256 units

local CHOKEPOINT_LENGTH = 4      -- Longueur chokepoint (cells)
                                 -- Appliqué aux 4 cells près de chaque door
```

---

#### Étape 1.2 : Créer helper pour segment avec chokepoint

**Localisation :** Avant `create_L_corridor()` (probablement ligne ~120-125)

**Code à ajouter :**

```lua
-- Ajoute un segment horizontal avec chokepoints aux extrémités
-- cells: table où ajouter les cellules
-- from_col, to_col: colonnes début/fin
-- row: ligne fixe
-- normal_width: largeur normale au milieu
-- choke_width: largeur aux extrémités (défaut: CHOKEPOINT_WIDTH)
-- choke_length: longueur chokepoint (défaut: CHOKEPOINT_LENGTH)
local function add_horizontal_segment_with_chokepoints(cells, from_col, to_col, row,
                                                       normal_width, choke_width, choke_length)
    choke_width = choke_width or CHOKEPOINT_WIDTH
    choke_length = choke_length or CHOKEPOINT_LENGTH

    local start_col = math.min(from_col, to_col)
    local end_col = math.max(from_col, to_col)
    local total_length = end_col - start_col + 1

    -- Parcourir chaque position du segment
    for col = start_col, end_col do
        local dist_from_start = col - start_col
        local dist_from_end = end_col - col

        -- Déterminer largeur selon position
        local current_width = normal_width

        -- Chokepoint au début
        if dist_from_start < choke_length then
            current_width = choke_width
        -- Chokepoint à la fin
        elseif dist_from_end < choke_length then
            current_width = choke_width
        end

        -- Ajouter cellules avec largeur appropriée
        -- Centré sur row
        local half_width = math.floor(current_width / 2)
        for w = -half_width, half_width do
            table.insert(cells, {row + w, col})
        end
    end
end

-- Ajoute un segment vertical avec chokepoints aux extrémités
local function add_vertical_segment_with_chokepoints(cells, from_row, to_row, col,
                                                     normal_width, choke_width, choke_length)
    choke_width = choke_width or CHOKEPOINT_WIDTH
    choke_length = choke_length or CHOKEPOINT_LENGTH

    local start_row = math.min(from_row, to_row)
    local end_row = math.max(from_row, to_row)
    local total_length = end_row - start_row + 1

    for row = start_row, end_row do
        local dist_from_start = row - start_row
        local dist_from_end = end_row - row

        local current_width = normal_width

        if dist_from_start < choke_length then
            current_width = choke_width
        elseif dist_from_end < choke_length then
            current_width = choke_width
        end

        local half_width = math.floor(current_width / 2)
        for w = -half_width, half_width do
            table.insert(cells, {row, col + w})
        end
    end
end
```

**Note :** Ces fonctions remplacent ou complètent les helpers existants.

---

#### Étape 1.3 : Localiser et comprendre create_L_corridor

**IMPORTANT :** Lire `create_L_corridor()` pour comprendre structure :

```lua
local function create_L_corridor(room_a, room_b, width)
    -- ... trouve door_a et door_b
    -- ... crée segments horizontal et vertical
    -- ... utilise add_horizontal_segment() et add_vertical_segment()
end
```

**Modification nécessaire :** Remplacer appels à `add_horizontal_segment` et `add_vertical_segment` par versions `_with_chokepoints`.

---

#### Étape 1.4 : Modifier create_L_corridor pour utiliser chokepoints

**Localisation :** Dans `create_L_corridor()`, trouver les appels aux helpers

**Code AVANT (exemple typique) :**
```lua
-- Segment horizontal
add_horizontal_segment(cells, door_a.col, door_b.col, door_a.row, width)

-- Segment vertical
add_vertical_segment(cells, door_a.row, door_b.row, door_b.col, width)
```

**Code APRÈS (remplacer ces appels) :**
```lua
-- Segment horizontal AVEC chokepoints
add_horizontal_segment_with_chokepoints(
    cells,
    door_a.col, door_b.col, door_a.row,
    width,                  -- largeur normale
    CHOKEPOINT_WIDTH,       -- largeur chokepoint
    CHOKEPOINT_LENGTH       -- longueur chokepoint
)

-- Segment vertical AVEC chokepoints
add_vertical_segment_with_chokepoints(
    cells,
    door_a.row, door_b.row, door_b.col,
    width,
    CHOKEPOINT_WIDTH,
    CHOKEPOINT_LENGTH
)
```

**Note :** La structure exacte dépend de `create_L_corridor()`. Adapter selon code réel.

---

### Checkpoints Corridors

**✓ Checkpoint 1.1 :** Après ajout constantes
- [ ] CHOKEPOINT_WIDTH = 2
- [ ] CHOKEPOINT_LENGTH = 4

**✓ Checkpoint 1.2 :** Après ajout helpers
- [ ] `add_horizontal_segment_with_chokepoints` existe
- [ ] `add_vertical_segment_with_chokepoints` existe
- [ ] Logique : `if dist_from_start < choke_length`

**✓ Checkpoint 1.3 :** Après modification create_L_corridor
- [ ] Appels à `_with_chokepoints` au lieu de helpers originaux
- [ ] Paramètres : cells, positions, width, choke_width, choke_length

---

### Implémentation Routes MST (proc-gen.lua)

#### État actuel

**Fichier : `src/systems/proc-gen.lua`**

**Lignes 446-494 : create_road() AVANT modification**

Structure typique :
```lua
local function create_road(base_a, base_b)
    -- ... calcul courbe Catmull-Rom
    local samples = 50
    for i = 0, samples do
        local t = i / samples
        local point = catmull_rom_interpolate(...)

        -- Marquer cellules avec road_width constant
        for dr = -road_width, road_width do
            for dc = -road_width, road_width do
                set_cell(row, col, CELL_ROAD)
            end
        end
    end
end
```

---

#### Étape 1.5 : Modifier create_road pour chokepoints

**Localisation :** Dans `create_road()`, trouver la boucle de samples

**Concept :** Les 10% premiers et derniers samples = chokepoint

**Code AVANT (lignes ~460-485 typiquement) :**
```lua
    local samples = 50
    local road_width = Constants.ROAD_WIDTH_NORMAL or 2

    for i = 0, samples do
        local t = i / samples
        local point = catmull_rom_interpolate(p0, p1, p2, p3, t)

        -- Marquer cellules
        for dr = -road_width, road_width do
            for dc = -road_width, road_width do
                -- ... set_cell
            end
        end
    end
```

**Code APRÈS (remplacer la boucle) :**
```lua
    local samples = 50
    local normal_road_width = math.max(1, math.floor((Constants.ROAD_WIDTH_NORMAL or 2) / 2))
    local choke_road_width = 1  -- 2 cells total (±1)
    local CHOKEPOINT_SAMPLES = 5  -- 10% de 50 = ~10% du path

    for i = 0, samples do
        local t = i / samples
        local point = catmull_rom_interpolate(p0, p1, p2, p3, t)

        -- Déterminer si chokepoint (début ou fin)
        local is_chokepoint = (i < CHOKEPOINT_SAMPLES) or
                              (i > samples - CHOKEPOINT_SAMPLES)

        -- Largeur selon position
        local road_width = is_chokepoint and choke_road_width or normal_road_width

        -- Marquer cellules avec largeur appropriée
        for dr = -road_width, road_width do
            for dc = -road_width, road_width do
                local row = point.row + dr
                local col = point.col + dc

                -- Marquer cellule (identique à avant)
                local cell_type = get_cell(row, col)
                if cell_type == CELL_EMPTY or cell_type == CELL_BASE then
                    set_cell(row, col, CELL_ROAD)
                end
            end
        end
    end
```

**Changements clés :**
1. `normal_road_width` et `choke_road_width` séparés
2. `CHOKEPOINT_SAMPLES = 5` (10% de 50)
3. `is_chokepoint` test : début (i < 5) ou fin (i > 45)
4. `road_width` varie selon `is_chokepoint`

---

### Checkpoints Routes

**✓ Checkpoint 1.5 :** Après modification create_road
- [ ] Variables `normal_road_width` et `choke_road_width`
- [ ] `CHOKEPOINT_SAMPLES = 5`
- [ ] Test `is_chokepoint` dans boucle
- [ ] `road_width` variable

---

## Tests Partie 1

### Test 1 : Syntaxe

```bash
# Charger map, vérifier aucune erreur
```

---

### Test 2 : Visualisation corridors

**Procédure :**
1. Générer map
2. Observer corridors entre bases
3. Chercher visuellement rétrécissements

**Attentes :**
- [ ] Corridors visibles
- [ ] Rétrécissements aux entrées de bases
- [ ] Largeur ~2 cells aux chokepoints
- [ ] Largeur normale au milieu

---

### Test 3 : Visualisation routes

**Procédure :**
1. Observer routes (chemins courbés)
2. Regarder connexions hub ↔ bases

**Attentes :**
- [ ] Routes courbées visibles
- [ ] Rétrécissements aux extrémités (près bases)
- [ ] Largeur normale au milieu

---

### Test 4 : Connectivité

**CRITIQUE** - Vérifier BFS :

```
[PROC GEN] BFS validation PASSED
```

Si échec :
- Chokepoints trop étroits (augmenter à 3 cells)
- Longueur trop longue (réduire CHOKEPOINT_LENGTH à 3)

---

### Test 5 : Pathfinding

**In-game test :**
1. Sélectionner une unité
2. Ordonner déplacement à travers chokepoint
3. Vérifier que l'unité passe

**Attentes :**
- [ ] Unité petite (peasant) passe
- [ ] Unité moyenne passe
- [ ] Pas de blocage

---

## Partie 2 : Chokepoints aléatoires (OPTIONNEL)

**Priorité :** BASSE
**Complexité :** MOYENNE
**Note :** Implémenter seulement après validation Partie 1

---

### Concept

Ajouter 1-3 chokepoints aléatoires dans corridors longs (>100 cells).

---

### Implémentation

#### Étape 2.1 : Fonction chokepoints aléatoires

**Localisation :** Dans `proc-gen-corridors.lua`, après `create_L_corridor()`

**Code à ajouter :**

```lua
-- Ajoute chokepoints aléatoires dans un corridor long
-- corridor: objet corridor avec corridor.cells
local function add_random_chokepoints_to_corridor(corridor)
    -- Seulement pour corridors longs
    if #corridor.cells < 100 then
        return
    end

    local segment_length = #corridor.cells
    local num_chokepoints = math.random(1, 3)

    -- Positions aléatoires entre 20% et 80%
    local chokepoint_positions = {}
    for i = 1, num_chokepoints do
        local pos = math.random(
            math.floor(segment_length * 0.2),
            math.floor(segment_length * 0.8)
        )
        table.insert(chokepoint_positions, pos)
    end

    -- TODO: Recalculer cellules avec largeur réduite aux positions
    -- Note: Complexe car nécessite reconstruction segments
    -- Recommandation: Implémenter seulement si temps disponible
end
```

**Note :** Implémentation complète complexe. Évaluer temps disponible.

---

#### Étape 2.2 : Appeler fonction

**Localisation :** Dans fonction publique qui génère tous les corridors

Ajouter après génération :

```lua
-- Ajouter chokepoints aléatoires
for _, corridor in ipairs(corridors) do
    add_random_chokepoints_to_corridor(corridor)
end
```

---

## Récapitulatif Sprint 3

### Fichiers modifiés

**Partie 1 (REQUISE) :**

1. **`src/systems/proc-gen-corridors.lua`**
   - Ajout : Constantes CHOKEPOINT (ligne ~17)
   - Ajout : `add_horizontal_segment_with_chokepoints()` (avant create_L_corridor)
   - Ajout : `add_vertical_segment_with_chokepoints()` (avant create_L_corridor)
   - Modification : `create_L_corridor()` - utiliser nouveaux helpers

2. **`src/systems/proc-gen.lua`**
   - Modification : `create_road()` (lignes ~446-494)
   - Ajouter variables width, test is_chokepoint

**Partie 2 (OPTIONNELLE) :**

3. **`src/systems/proc-gen-corridors.lua`**
   - Ajout : `add_random_chokepoints_to_corridor()` (si temps)

---

### Checklist finale Partie 1

- [ ] Constantes CHOKEPOINT ajoutées
- [ ] Helpers `_with_chokepoints` créés
- [ ] `create_L_corridor` modifié
- [ ] `create_road` modifié avec is_chokepoint
- [ ] Génération réussit
- [ ] Connectivité BFS PASSED
- [ ] Chokepoints visibles visuellement
- [ ] Largeur ~2 cells mesurée
- [ ] Pathfinding fonctionne

---

### Checklist finale Partie 2 (optionnel)

- [ ] `add_random_chokepoints_to_corridor` implémenté
- [ ] Appelé après génération corridors
- [ ] Corridors longs ont chokepoints aléatoires
- [ ] Connectivité toujours OK

---

## Dépannage

### Problème : Chokepoints bloquent pathfinding

**Solution :**
```lua
local CHOKEPOINT_WIDTH = 3  -- Augmenter à 3 cells
```

---

### Problème : Bases isolées après ajout chokepoints

**Solution :**
```lua
local CHOKEPOINT_LENGTH = 3  -- Réduire longueur
-- OU
local CHOKEPOINT_WIDTH = 3   -- Augmenter largeur
```

---

### Problème : Chokepoints pas visibles

**Vérification :**
1. Vérifier `is_chokepoint` se déclenche
2. Ajouter print debug :
```lua
if is_chokepoint then
    print("Chokepoint at sample " .. i .. ", width=" .. road_width)
end
```

---

**Version :** 1.0
**Date :** 2025-12-28
**Statut :** Prêt pour implémentation autonome
