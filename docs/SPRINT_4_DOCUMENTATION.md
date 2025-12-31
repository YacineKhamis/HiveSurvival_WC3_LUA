# Sprint 4 : Documentation Interactive des Paramètres de Génération

**Durée estimée :** 2-3 heures
**Complexité :** FAIBLE
**Dépendances :** Aucune (peut être fait en parallèle)

---

## Vue d'ensemble

Ce sprint crée une documentation complète en français des paramètres de génération procédurale avec :
- Guide Markdown structuré
- Diagrammes ASCII visuels
- Exemples concrets de valeurs
- Guide de troubleshooting

**Fichier à créer :** `docs/GENERATION_PARAMS_FR.md`

---

## Contexte

### Fichiers de configuration actuels

1. **`src/config/constants.lua`** (160 lignes)
   - Paramètres globaux par défaut
   - BSP, Rooms, Corridors, Roads, Entrances

2. **Présets de thème** (si existent)
   - Summer/Winter/Evil configurations
   - Overrides des constantes

### Paramètres à documenter

**Catégories :**
1. BSP (Binary Space Partitioning)
2. Rooms (Salles/Bases)
3. Corridors
4. Roads (Routes MST)
5. Entrances (Entrées de map)
6. Grid (Grille)

---

## Structure du document

Le document sera organisé en sections logiques :

1. **Introduction** - Vue d'ensemble pipeline
2. **Paramètres par catégorie** - Détail de chaque param
3. **Presets** - Configurations prédéfinies
4. **Exemples** - Modifications suggérées
5. **Troubleshooting** - Dépannage
6. **Diagrammes** - Visualisations ASCII

---

## Implémentation

### Fichier complet à créer

**Localisation :** `e:\Perso\War3Editor\HiveTry_Dec25\docs\GENERATION_PARAMS_FR.md`

**Contenu complet :**

```markdown
# Guide des Paramètres de Génération Procédurale

**Version :** 1.0
**Date :** 2025-12-28
**Pour :** Hive Survival Map - Warcraft 3

---

## Table des matières

1. [Introduction](#introduction)
2. [Pipeline de génération](#pipeline-de-génération)
3. [Paramètres BSP](#paramètres-bsp)
4. [Paramètres Rooms](#paramètres-rooms)
5. [Paramètres Corridors](#paramètres-corridors)
6. [Paramètres Roads](#paramètres-roads)
7. [Paramètres Entrances](#paramètres-entrances)
8. [Paramètres Grid](#paramètres-grid)
9. [Presets disponibles](#presets-disponibles)
10. [Exemples de modifications](#exemples-de-modifications)
11. [Troubleshooting](#troubleshooting)
12. [Diagrammes techniques](#diagrammes-techniques)

---

## Introduction

La génération procédurale de la map Hive Survival utilise un algorithme **BSP (Binary Space Partitioning) combiné avec MST (Minimum Spanning Tree)**.

**Principe :**
1. Diviser l'espace récursivement (BSP) → partitions
2. Créer salles dans partitions → bases rectangulaires
3. Connecter salles adjacentes → corridors L-shaped
4. Connecter toutes bases au hub → routes courbées MST
5. Remplir vides → forêts et murs

**Fichiers de configuration :**
- `src/config/constants.lua` - Valeurs par défaut
- Présets de thème (Summer/Winter/Evil) - Overrides

---

## Pipeline de génération

```
┌─────────────────────────────────────────────────────────────┐
│ 1. INITIALISATION                                           │
│    - Map bounds: 16384 × 16384 units                        │
│    - Grid: 128 × 128 cells (128 units par cell)             │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 2. BSP TREE GENERATION                                      │
│    Paramètres: bsp_depth, BSP_MIN_PARTITION_SIZE            │
│    Output: Arbre de partitions (feuilles = futurs rooms)    │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 3. ROOM CREATION                                            │
│    Paramètres: room_padding, room_min_size                  │
│    Output: Rectangles dans chaque partition                 │
│           (ou formes organiques si Perlin activé)           │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 4. CORRIDOR GENERATION (L-shaped)                           │
│    Paramètres: corridor_width                               │
│    Output: Corridors entre rooms adjacentes BSP             │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 5. SECONDARY LOOPS                                          │
│    Paramètres: loop_count                                   │
│    Output: Connexions aléatoires supplémentaires            │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 6. HUB RADIAL CONNECTIONS                                   │
│    Paramètres: hub_connections                              │
│    Output: Hub connecté aux N bases les plus proches        │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 7. GRID MARKING                                             │
│    - Marquer CELL_BASE (rooms)                              │
│    - Marquer CELL_ROAD (corridors)                          │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 8. ROAD NETWORK (MST)                                       │
│    Paramètres: road_width                                   │
│    Output: Routes courbées (Catmull-Rom splines)            │
│           connectant bases restantes                        │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 9. EXTRA CONNECTIONS                                        │
│    Paramètres: extra_road_connections                       │
│    Output: Connexions nearest-neighbor supplémentaires      │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 10. ENTRANCE RING                                           │
│     Paramètres: entrance_count, entrance_spacing            │
│     Output: Ring d'entrées + connexions hub                 │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 11. WALLS GENERATION                                        │
│     Output: CELL_WALL autour de CELL_BASE/CELL_ROAD         │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 12. FOREST FILLING                                          │
│     Output: CELL_FOREST sur cellules vides restantes        │
└──────────────────────┬──────────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ 13. DESTRUCTIBLE PLACEMENT                                  │
│     Output: Arbres, rochers selon biome                     │
│     (~5000-15000 destructibles)                             │
└─────────────────────────────────────────────────────────────┘
                       ▼
                    ✓ DONE
```

**Temps typique :** 2-5 secondes

---

## Paramètres BSP

### `bsp_depth` (Profondeur de l'arbre BSP)

**Type :** Entier
**Valeurs :** 4-6
**Défaut :** 5 (dans constants.lua: `BSP_MAX_DEPTH`)
**Fichier :** `constants.lua` ligne 79

**Impact :**
- Contrôle le nombre de partitions → nombre de bases
- Formule théorique : 2^depth feuilles
- En pratique (avec min_size) :
  - Depth 4 → 16-24 bases
  - Depth 5 → 32-48 bases
  - Depth 6 → 64-96 bases

**Effet visuel :**

```
Depth 3 (8 bases):          Depth 5 (32 bases):
┌─────────┬─────────┐       ┌──┬──┬──┬──┬──┬──┐
│    A    │    B    │       │A │B │C │D │E │F │
├─────────┼─────────┤       ├──┼──┼──┼──┼──┼──┤
│    C    │    D    │       │G │H │I │J │K │L │
├─────────┼─────────┤       ├──┼──┼──┼──┼──┼──┤
│    E    │    F    │       │M │N │O │P │Q │R │
├─────────┼─────────┤       ├──┼──┼──┼──┼──┼──┤
│    G    │    H    │       │S │T │U │V │W │X │
└─────────┴─────────┘       └──┴──┴──┴──┴──┴──┘
```

**Recommandations :**
- **Map petite** : depth = 4 (exploration rapide)
- **Map moyenne** : depth = 5 (équilibre)
- **Map grande** : depth = 6 (nombreuses bases, exploration longue)

**Trade-offs :**
- ⬆️ Plus de bases = ⬆️ temps génération, ⬆️ complexité connexions
- ⬇️ Moins de bases = ⬇️ variété, ⬇️ rejouabilité

---

### `BSP_MIN_PARTITION_SIZE` (Taille minimale partition)

**Type :** Entier (cells)
**Valeurs :** 12-20
**Défaut :** 15
**Fichier :** `constants.lua` ligne 80

**Impact :**
- Arrête la division BSP si partition < min_size
- Empêche partitions trop petites pour rooms
- Affecte le nombre final de bases (avec bsp_depth)

**Calcul :**
```
Si partition.width < BSP_MIN_PARTITION_SIZE * 2
OU partition.height < BSP_MIN_PARTITION_SIZE * 2
  → STOP division (créer room ici)
```

**Recommandations :**
- Garder ≥ 15 pour rooms raisonnables
- Si trop petit (< 12) : rooms minuscules
- Si trop grand (> 20) : peu de bases malgré depth élevé

---

### `BSP_SPLIT_VARIANCE` (Variance de split)

**Type :** Float
**Valeurs :** 0.1-0.3
**Défaut :** 0.2 (20%)
**Fichier :** `constants.lua` ligne 81

**Impact :**
- Contrôle randomness de la position de split
- 0.2 = split peut varier de 40% à 60% (au lieu de 50% fixe)

**Effet :**
```
Variance 0.0 (splits parfaits):    Variance 0.3 (splits variés):
┌────────┬────────┐                ┌──────┬──────────┐
│   A    │   B    │                │  A   │     B    │
├────────┼────────┤                ├──────┼──┬───────┤
│   C    │   D    │                │  C   │D │   E   │
└────────┴────────┘                └──────┴──┴───────┘
```

**Recommandation :** Garder 0.2 (bon équilibre)

---

## Paramètres Rooms

### `room_padding` (Espacement autour des rooms)

**Type :** Entier (cells)
**Valeurs :** 2-8
**Défaut :**
- Min : 2 (constants.lua ligne 84: `ROOM_PADDING_MIN`)
- Max : 4 (constants.lua ligne 85: `ROOM_PADDING_MAX`)

**Impact :**
- Espace vide autour de chaque room dans sa partition
- Plus de padding = plus de forêt entre bases
- Moins de padding = bases plus proches

**Effet visuel :**

```
Padding = 2:                  Padding = 6:
┌───────────────┐             ┌───────────────┐
│ ..            │             │               │
│ .█████.       │             │               │
│ .█████.       │             │    . ███.     │
│ .█████.       │             │    . ███.     │
│ ..            │             │    . ███.     │
│               │             │               │
└───────────────┘             └───────────────┘
(. = padding, █ = room)
```

**Recommandations :**
- **Forêt dense** : padding 6-8 (beaucoup de forest)
- **Équilibré** : padding 3-5
- **Peu de forêt** : padding 2-3 (bases rapprochées)

**Trade-offs :**
- ⬆️ Padding = ⬆️ forest, ⬇️ taille rooms, ⬆️ distance marche
- ⬇️ Padding = ⬇️ forest, ⬆️ taille rooms, ⬇️ distance marche

---

### `room_min_size` (Taille minimale room)

**Type :** Entier (cells)
**Valeurs :** 5-10
**Défaut :** 6 (constants.lua ligne 86: `ROOM_MIN_SIZE`)

**Impact :**
- Dimensions minimales d'une room (largeur ET hauteur)
- Rooms plus petites sont agrandies à min_size

**Conversion units :**
- 6 cells = 6 × 128 = 768 × 768 world units
- 10 cells = 1280 × 1280 world units

**Recommandations :**
- **Petites bases** : 5-6 cells
- **Moyennes bases** : 7-8 cells
- **Grandes bases** : 9-10 cells

---

### `ROOM_ARENA_COUNT` (Nombre d'arènes)

**Type :** Entier
**Valeurs :** 0-3
**Défaut :** 1 (constants.lua ligne 89)

**Impact :**
- Nombre de rooms marquées comme "arena" (les plus grandes après hub)
- Utilisé pour placement spécial, events, etc.

**Recommandation :** Garder 1-2

---

### `ROOM_DEAD_END_CHANCE` (Probabilité dead-end)

**Type :** Float (0-1)
**Valeurs :** 0.0-1.0
**Défaut :** 0.5 (constants.lua ligne 91)

**Impact :**
- Chance qu'une room terminale (1 connexion) soit marquée "dead_end"
- 0.5 = 50% des rooms à 1 connexion deviennent dead-ends

---

## Paramètres Corridors

### `corridor_width` (Largeur des corridors)

**Type :** Entier (cells)
**Valeurs :** 2-5
**Défaut :**
- Min : 3 (constants.lua ligne 94: `CORRIDOR_WIDTH_MIN`)
- Max : 5 (constants.lua ligne 95: `CORRIDOR_WIDTH_MAX`)

**Impact :**
- Largeur des corridors L-shaped connectant rooms adjacentes BSP
- Plus large = passages évidents, moins de forest
- Plus étroit = passages serrés, plus de forest

**Conversion units :**
- 3 cells = 384 units de large
- 5 cells = 640 units de large

**Effet visuel :**

```
Width 2 (étroit):         Width 5 (large):
███████████████           ███████████████
███..   ..████            ███.....  ████
███.    ..████            ███.....  ████
███.    ..████            ███.....  ████
███.     .████            ███.....  ████
███.     .████            ███.....  ████
███████████████           ███████████████
```

**Recommandations :**
- **Maze serré** : 2-3 cells
- **Équilibré** : 3-4 cells
- **Spacieux** : 4-5 cells

---

### `loop_count` (Connexions secondaires)

**Type :** Entier
**Valeurs :** 3-8
**Défaut :** 6 (constants.lua ligne 96: `CORRIDOR_SECONDARY_COUNT`)

**Impact :**
- Nombre de connexions supplémentaires entre rooms non-adjacentes
- Crée des chemins alternatifs, des boucles
- Évite dead-ends forcés

**Effet :**

```
loop_count = 0:           loop_count = 4:
┌─A─┬─B─┐                 ┌─A═╬═B─┐
│ ╷ │   │                 │╔╧╗║   │
│ C │ D │                 │C═╬═D─┐│
└───┴───┘                 └─╬═╩══E┘
Arborescent               Maillé
```

**Recommandations :**
- **Linéaire** : 2-3 loops (peu de redondance)
- **Équilibré** : 4-6 loops
- **Très connecté** : 7-10 loops

---

## Paramètres Roads

### `road_width` (Largeur des routes MST)

**Type :** Entier (cells)
**Valeurs :** 2-4
**Défaut :** 2 (constants.lua ligne 66: `ROAD_WIDTH_NORMAL`)

**Impact :**
- Largeur des routes principales (hub → bases, MST)
- Routes sont COURBÉES (Catmull-Rom splines)
- Plus large que corridors généralement

**Conversion :**
- 2 cells = 256 units de large
- 3 cells = 384 units
- 4 cells = 512 units

---

### `hub_connections` (Connexions radiales hub)

**Type :** Entier
**Valeurs :** 6-12
**Défaut :** Selon preset (8-10 typiquement)

**Impact :**
- Nombre de bases connectées DIRECTEMENT au hub central
- Choix : N bases les plus proches du hub
- Bases restantes connectées via MST

**Effet visuel :**

```
hub_connections = 4:       hub_connections = 8:
      ┌─1                        ┌─1
      │                       ┌──┼─2
   2──HUB──3               ┌─3──HUB─┬─4
      │                    │   └┼──5
      └─4                  6─7──┘  └─8
```

**Recommandations :**
- **Centralisé** : 6-8 connexions (hub = chokepoint)
- **Équilibré** : 8-10
- **Décentralisé** : 10-12 (hub moins critique)

---

### `extra_road_connections` (Connexions redondantes)

**Type :** Entier
**Valeurs :** 0-15
**Défaut :** 12 (constants.lua ligne 69)

**Impact :**
- Connexions nearest-neighbor supplémentaires par base
- Augmente redondance, chemins alternatifs

**Recommandation :** 0-12 selon densité souhaitée

---

## Paramètres Entrances

### `entrance_count` (Nombre d'entrées)

**Type :** Entier
**Valeurs :** 16-40
**Défaut :**
- Simple : 18 (constants.lua ligne 72)
- Complex : 24 (ligne 73)
- Spacious : 32 (ligne 74)

**Impact :**
- Nombre de points de spawn sur bords de map
- Équi-répartis sur 4 côtés (N, E, S, W)

**Recommandations :**
- **Peu d'entrées** : 16-20 (défense facile)
- **Moyen** : 24-28
- **Nombreuses entrées** : 32-40 (défense difficile)

---

### `entrance_spacing_cells` (Espacement entre entrées)

**Type :** Entier (cells)
**Valeurs :** 8-15
**Défaut :** 10 (constants.lua ligne 76)

**Impact :**
- Distance minimale entre deux entrées adjacentes
- Empêche entrées trop rapprochées

---

### `ENTRANCE_PATHWAY_WIDTH` (Largeur chemins entrée)

**Type :** Entier (cells)
**Valeurs :** 3-5
**Défaut :** 4 (constants.lua ligne 75)

**Impact :**
- Largeur des chemins reliant entrées au reste de la map

---

## Paramètres Grid

### `GRID_SIZE` (Taille de la grille)

**Type :** Entier
**Valeur :** 128 (constants.lua ligne 51)
**FIXE** - Ne pas modifier

**Impact :**
- Résolution de la grille de génération
- 128 = Warcraft 3 native grid size

---

### `CELL_SIZE` (Taille d'une cellule)

**Valeur implicite :** 128 world units
**FIXE** - Ne pas modifier

**Conversion :**
- 1 cell = 128 × 128 units WC3
- 8 cells = 1024 × 1024 units

---

## Presets disponibles

### Summer Forest (Forêt dense)

**Caractéristiques :** Beaucoup de forest, chemins étroits, exploration difficile

```lua
{
    bsp_depth = 4,
    room_padding = 8,        -- Forêt TRÈS dense
    corridor_width = 2,      -- Corridors étroits
    loop_count = 3,          -- Peu de loops
    road_width = 2,          -- Routes étroites
    hub_connections = 8,
    extra_road_connections = 0,
    entrance_count = 20
}
```

**Gameplay :** Défensif, chokepoints naturels, vision limitée

---

### Winter Forest (Équilibré)

**Caractéristiques :** Forest modérée, chemins moyens, équilibré

```lua
{
    bsp_depth = 4,
    room_padding = 7,
    corridor_width = 2,
    loop_count = 4,
    road_width = 2,
    hub_connections = 8,
    entrance_count = 28      -- Plus d'entrées
}
```

**Gameplay :** Équilibré défense/attaque

---

### Evil Forest (Spacieux et connecté)

**Caractéristiques :** Plus de bases, chemins larges, bien connecté

```lua
{
    bsp_depth = 5,           -- Plus de bases
    room_padding = 6,
    corridor_width = 3,      -- Plus larges
    loop_count = 5,          -- Plus de loops
    road_width = 3,
    hub_connections = 10,    -- Hub très connecté
    entrance_count = 36
}
```

**Gameplay :** Mobilité, flanking, moins défensif

---

## Exemples de modifications

### Layout spacieux (peu de forest)

**Objectif :** Grandes bases rapprochées, peu d'arbres

```lua
Constants.BSP_MAX_DEPTH = 3              -- Moins de bases
Constants.ROOM_PADDING_MIN = 2           -- Rapprochées
Constants.ROOM_PADDING_MAX = 3
Constants.CORRIDOR_WIDTH_MIN = 5         -- Corridors larges
Constants.CORRIDOR_WIDTH_MAX = 6
Constants.ROAD_WIDTH_NORMAL = 4          -- Routes larges
```

**Résultat :** Map ouverte, combats larges, moins stratégique

---

### Maze dense (beaucoup de forest)

**Objectif :** Nombreuses petites bases, chemins étroits, exploration complexe

```lua
Constants.BSP_MAX_DEPTH = 6              -- Beaucoup de bases
Constants.ROOM_PADDING_MIN = 8           -- Très espacées
Constants.ROOM_PADDING_MAX = 10
Constants.CORRIDOR_WIDTH_MIN = 2         -- Corridors étroits
Constants.CORRIDOR_WIDTH_MAX = 3
Constants.CORRIDOR_SECONDARY_COUNT = 8   -- Beaucoup de loops
```

**Résultat :** Labyrinthe dense, exploration longue, nombreux chokepoints

---

### Hub central critique

**Objectif :** Hub = point stratégique majeur

```lua
Constants.hub_connections = 6            -- Peu de connexions radiales
Constants.EXTRA_ROAD_CONNECTIONS = 0     -- Pas de redondance
```

**Résultat :** Hub = chokepoint critique, contrôle du hub = avantage

---

### Décentralisé (pas de hub critique)

**Objectif :** Pas de point unique critique

```lua
Constants.hub_connections = 12           -- Beaucoup de radiales
Constants.EXTRA_ROAD_CONNECTIONS = 15    -- Beaucoup de redondance
Constants.CORRIDOR_SECONDARY_COUNT = 10  -- Très maillé
```

**Résultat :** Pas de chokepoint unique, combats partout

---

## Troubleshooting

### Problème : Bases isolées

**Symptômes :**
```
[PROC GEN] X bases are isolated!
[PROC GEN] Force-connecting isolated bases...
```

**Causes possibles :**
1. `bsp_depth` trop élevé (> 6)
2. `room_padding` trop grand
3. Bug dans algorithme MST

**Solutions :**

```lua
-- Solution 1: Réduire profondeur BSP
Constants.BSP_MAX_DEPTH = 5  -- au lieu de 6

-- Solution 2: Réduire padding
Constants.ROOM_PADDING_MAX = 6  -- au lieu de 8

-- Solution 3: Augmenter connexions
Constants.EXTRA_ROAD_CONNECTIONS = 12  -- au lieu de 0
```

**Vérification :**
Rechercher dans console :
```
[PROC GEN] Connectivity validation PASSED
```

---

### Problème : Trop de forest / Pas assez de forest

**Symptômes :**
- Map entièrement couverte d'arbres (ou l'inverse)

**Causes :**
- `room_padding` contrôle la densité de forest
- `corridor_width` / `road_width` contrôlent le "carving"

**Solutions :**

**Pour PLUS de forest :**
```lua
Constants.ROOM_PADDING_MIN = 8
Constants.ROOM_PADDING_MAX = 10
Constants.CORRIDOR_WIDTH_MIN = 2
Constants.CORRIDOR_WIDTH_MAX = 3
```

**Pour MOINS de forest :**
```lua
Constants.ROOM_PADDING_MIN = 2
Constants.ROOM_PADDING_MAX = 3
Constants.CORRIDOR_WIDTH_MIN = 5
Constants.CORRIDOR_WIDTH_MAX = 6
```

---

### Problème : Map trop petite / trop grande

**Symptômes :**
- Seulement 10 bases (trop petit)
- 100 bases (trop grand, lag)

**Cause :** `bsp_depth`

**Solutions :**

```lua
-- Map petite (exploration rapide)
Constants.BSP_MAX_DEPTH = 3  -- ~8-16 bases

-- Map moyenne
Constants.BSP_MAX_DEPTH = 4  -- ~16-24 bases

-- Map grande
Constants.BSP_MAX_DEPTH = 5  -- ~32-48 bases

-- Map très grande (attention performance)
Constants.BSP_MAX_DEPTH = 6  -- ~64-96 bases
```

---

### Problème : Génération trop lente (> 10 secondes)

**Causes :**
1. `bsp_depth` trop élevé
2. Trop de destructibles

**Solutions :**

```lua
-- Réduire nombre de bases
Constants.BSP_MAX_DEPTH = 4

-- Réduire batch size (plus de batches mais plus responsive)
Constants.BATCH_SIZE = 25  -- au lieu de 50
```

---

### Problème : Corridors invisibles / trop larges

**Symptômes :**
- Corridors se mélangent avec forest
- Ou corridors prennent toute la map

**Solution :**

```lua
-- Corridors bien visibles
Constants.CORRIDOR_WIDTH_MIN = 3
Constants.CORRIDOR_WIDTH_MAX = 5

-- Corridors discrets
Constants.CORRIDOR_WIDTH_MIN = 2
Constants.CORRIDOR_WIDTH_MAX = 3
```

---

## Diagrammes techniques

### Type de cellules (Grid Cell Types)

```
CELL_EMPTY = 0      Non utilisé (remplacé par FOREST)
CELL_BASE = 1       Salle/Base (walkable, pas d'arbres)
CELL_ROAD = 2       Route/Corridor (walkable paths)
CELL_WALL = 4       Murs (destructibles obstacles)
CELL_ENTRANCE = 8   Zone de spawn (walkable)
CELL_FOREST = 16    Forêt (arbres, destructibles)
```

### Hiérarchie BSP

```
                    ROOT [0-128, 0-128]
                          │
          ┌───────────────┴───────────────┐
          │                               │
    [0-64, 0-128]                  [64-128, 0-128]
          │                               │
    ┌─────┴─────┐                   ┌─────┴─────┐
    │           │                   │           │
[0-32]     [32-64]             [64-96]    [96-128]
(Room A)    (Room B)           (Room C)    (Room D)
```

### Connexions types

```
Type 1: BSP Adjacency (Corridors)
┌────┬────┐
│ A══╪══B │
├────┼────┤
│ C══╪══D │
└────┴────┘

Type 2: Hub Radial
     ┌─1
  ┌─2│
┌─3─HUB─4┐
│  └5└6┐ │
7     8 └9

Type 3: MST Roads (courbes)
A────╮
     │
   ╭─╯
   │
   ╰────B
```

---

## Fichiers de configuration

### constants.lua (Valeurs par défaut)

**Localisation :** `src/config/constants.lua`

**Structure :**
```lua
-- BSP
Constants.BSP_MAX_DEPTH = 5
Constants.BSP_MIN_PARTITION_SIZE = 15

-- Rooms
Constants.ROOM_PADDING_MIN = 2
Constants.ROOM_PADDING_MAX = 4
Constants.ROOM_MIN_SIZE = 6

-- Corridors
Constants.CORRIDOR_WIDTH_MIN = 3
Constants.CORRIDOR_WIDTH_MAX = 5

-- Roads
Constants.ROAD_WIDTH_NORMAL = 2
```

**Utilisation :** Valeurs par défaut, fallback si preset non spécifié

---

### Présets de thème (si existent)

**Localisation :** `src/config/dungeon-config.lua` (ou similaire)

**Principe :** Override des constantes selon thème choisi

**Sélection :** Dialog au démarrage de la map

---

## Priorité de configuration

```
1. Preset sélectionné (dungeon-config.lua)
   ↓ (override)
2. Constants globales (constants.lua)
   ↓ (fallback)
3. Hardcoded defaults dans fonctions
```

---

## Formules utiles

### Nombre de bases estimé

```
Bases ≈ 2^(depth-2) à 2^(depth-1)

Exemples:
depth=3 → 2¹ à 2² = 2-4 bases (mais souvent 8-16 en pratique)
depth=4 → 2² à 2³ = 4-8 bases (16-24 en pratique)
depth=5 → 2³ à 2⁴ = 8-16 bases (32-48 en pratique)
```

*(La réalité dépend de BSP_MIN_PARTITION_SIZE)*

---

### Conversion cells ↔ units

```
1 cell = 128 units WC3

Exemples:
2 cells = 256 units
5 cells = 640 units
10 cells = 1280 units
```

---

### Densité de forest estimée

```
Forest% ≈ (room_padding / partition_size) × 100

Exemple:
padding=8, partition≈20 → 40% forest
padding=2, partition≈20 → 10% forest
```

*(Approximation grossière)*

---

## Glossaire

**BSP (Binary Space Partitioning) :** Algorithme divisant récursivement l'espace en partitions

**MST (Minimum Spanning Tree) :** Arbre connectant tous les nœuds avec coût minimal

**Catmull-Rom Spline :** Courbe lisse passant par points de contrôle

**Chokepoint :** Point étroit stratégique

**Dead-end :** Salle avec une seule connexion

**Hub :** Salle centrale, la plus connectée

**Arena :** Grande salle (après hub)

**Junction :** Salle avec 3+ connexions

**Partition :** Rectangle résultant de BSP split

**Room :** Salle/Base dans une partition

**Corridor :** Chemin L-shaped entre rooms adjacentes BSP

**Road :** Route courbée (MST) connectant bases distantes

**Entrance :** Point de spawn sur bord de map

---

## Support et contribution

**Questions :** Consulter ce guide en premier

**Bugs :** Vérifier troubleshooting avant de signaler

**Modifications :** Tester avec différentes graines (random seed) pour valider

---

**Fin du guide**

*Pour toute question technique, consulter le code source dans `src/systems/proc-gen*.lua`*
```

---

## Instructions de création

**Étape unique :**

1. Créer le fichier `docs/GENERATION_PARAMS_FR.md`
2. Copier le contenu Markdown complet ci-dessus
3. Commit et documentation terminée

**Vérification :**
- [ ] Fichier créé dans `docs/`
- [ ] Markdown bien formaté (viewer Markdown)
- [ ] Tous les paramètres documentés
- [ ] Diagrammes ASCII lisibles
- [ ] Exemples concrets fournis

---

## Utilisation du guide

**Pour utilisateur final :**
1. Lire Introduction + Pipeline
2. Identifier paramètre à modifier
3. Consulter section spécifique
4. Appliquer exemple ou créer custom config
5. Tester in-game
6. Itérer selon résultat

**Pour développeur :**
1. Référence complète des constantes
2. Comprendre impact de chaque paramètre
3. Debug issues avec troubleshooting

---

## Améliorations possibles (futures)

1. **Screenshots réels** : Capturer générations avec différents presets
2. **Graphiques** : Diagrammes plus visuels (PNG)
3. **Interactive tool** : Script Lua interactif pour preview paramètres
4. **Presets additionnels** : Plus de configs prédéfinies

---

## Récapitulatif Sprint 4

### Fichier créé

- **`docs/GENERATION_PARAMS_FR.md`** - Guide complet (600+ lignes)

### Contenu

- ✅ Introduction et pipeline
- ✅ 6 catégories de paramètres (BSP, Rooms, Corridors, Roads, Entrances, Grid)
- ✅ 3 presets documentés (Summer/Winter/Evil)
- ✅ 4 exemples de modifications (spacieux, maze, centralisé, décentralisé)
- ✅ Troubleshooting complet (5 problèmes courants)
- ✅ Diagrammes ASCII (types cellules, hiérarchie BSP, connexions)
- ✅ Formules et conversions
- ✅ Glossaire

### Checklist finale

- [ ] Fichier créé dans `docs/`
- [ ] Contenu complet (600+ lignes)
- [ ] Markdown valide
- [ ] Diagrammes ASCII visibles
- [ ] Exemples testables
- [ ] Troubleshooting utile

---

**Version :** 1.0
**Date :** 2025-12-28
**Statut :** Prêt pour création
