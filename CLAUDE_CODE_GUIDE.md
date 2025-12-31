# Guide Claude Code - Hive Survival WC3 Lua

**⚠️ LIRE CE FICHIER EN PRIORITÉ APRÈS /clear**

Ce document contient toutes les informations critiques pour comprendre et continuer le développement du projet sans avoir à réexpliquer le contexte.

---

## 🎯 Vue d'ensemble du projet

**Nom:** Hive Survival - Warcraft 3 Lua Map
**Type:** Map de survival avec génération procédurale
**Langage:** Lua (Warcraft 3 1.33+)
**Repository:** https://github.com/YacineKhamis/HiveSurvival_WC3_LUA.git
**Branche principale:** main

### Objectif
Créer une map de survival Warcraft 3 avec génération procédurale de terrain, système de vagues d'ennemis, progression des joueurs, et save/load persistant.

---

## ⚠️ RÈGLES CRITIQUES - À RESPECTER ABSOLUMENT

### 1. INTERDICTION DU CARACTÈRE `%` DANS LES STRINGS

**PROBLÈME:** En Lua Warcraft 3, le caractère `%` dans les strings cause des crashes ou comportements imprévisibles car il est interprété comme un pattern de formatage.

**❌ JAMAIS FAIRE:**
```lua
print("[ORGANIC] 24.5% excluded")  -- CRASH!
local text = "Progress: 50%"        -- CRASH!
```

**✅ TOUJOURS FAIRE:**
```lua
print("[ORGANIC] 24.5 pct excluded")  -- OK
local text = "Progress: 50 pct"       -- OK
-- ou
print("[ORGANIC] " .. (24.5) .. " pct excluded")  -- OK
```

**RAPPEL:** Vérifier TOUS les prints, messages, et strings avant de valider le code.

### 2. Convention de nommage des fichiers

**Format:** `nom-descriptif.lua` (kebab-case, tout en minuscules)

**Exemples:**
- ✅ `proc-gen-rooms.lua`
- ✅ `save-load.lua`
- ✅ `player-manager.lua`
- ❌ `ProcGenRooms.lua`
- ❌ `SaveLoad.lua`

### 3. Ordre de chargement des scripts dans World Editor

Les fichiers doivent être chargés dans un ordre précis via des préfixes numériques:

```
00-OnInit.lua           # Total Initialization (TOUJOURS EN PREMIER)
01-DebugUtils.lua       # Debug utilities
10-constants.lua        # Configuration globale
11-dungeon-walls.lua    # Walls config
12-waves.lua            # Waves config
20-math.lua             # Math utilities
21-player.lua           # Player utilities
22-profiler.lua         # Profiler
30-save-load.lua        # Save/load system
31-player-manager.lua   # Player manager
32-dungeon-config.lua   # Dungeon config
33-proc-gen-bsp.lua     # BSP generation
34-proc-gen-rooms.lua   # Room generation
35-proc-gen-corridors.lua # Corridor generation
36-proc-gen.lua         # Main proc-gen orchestrator
37-game-state.lua       # Game state
38-wave-manager.lua     # Wave manager
39-multiboard.lua       # UI multiboard
40-base-commands.lua    # Chat commands
99-main.lua             # Point d'entrée (TOUJOURS EN DERNIER)
```

**IMPORTANT:** Toujours respecter cet ordre lors de l'ajout de nouveaux fichiers.

### 4. Structure du code Lua WC3

**Namespace pattern:**
```lua
-- Créer un namespace global
if not MathUtils then MathUtils = {} end

-- Fonction publique
function MathUtils.distance(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

-- Fonction locale (privée au fichier)
local function helper_function()
    -- ...
end

-- Message de confirmation de chargement
print("[MATH] Loaded successfully")
```

### 5. Workflow Copy-Paste vers World Editor

Le projet utilise un workflow **manuel** (pas de build tools):

1. Éditer fichier dans VSCode (`src/systems/proc-gen.lua`)
2. `Ctrl + A` pour sélectionner tout
3. `Ctrl + C` pour copier
4. Ouvrir World Editor
5. `Ctrl + U` pour Module Manager
6. Trouver le Script Document correspondant (`36-proc-gen`)
7. `Ctrl + A` pour sélectionner tout
8. `Ctrl + V` pour coller
9. `Ctrl + S` pour sauvegarder la map
10. `F9` pour tester

**IMPORTANT:** Toujours donner la liste des fichiers modifiés à la fin de chaque réponse pour faciliter ce workflow.

---

## 📁 Structure du projet

```
E:\Perso\War3Editor\HiveTry_Dec25\
├── .claude/                    # Configuration Claude Code
├── .git/                       # Git repository
├── libraries/                  # Bibliothèques tierces
│   ├── OnInit.lua             # Total Initialization (critical)
│   ├── DebugUtils.lua         # Debug utilities
│   ├── Blizzard.1.33.v2.lua   # Blizzard API natives
│   ├── common.1.33.v2.lua     # Common.j en Lua
│   └── IngameConsole.lua      # Console ingame
├── src/
│   ├── config/                # Configuration files
│   │   ├── constants.lua      # Constantes globales (BSP, rooms, etc.)
│   │   ├── biomes.lua         # 4 biomes (Forest, Desert, Winter, Volcanic)
│   │   ├── dungeon-walls.lua  # Types de murs par thème
│   │   └── waves.lua          # Configuration des vagues
│   ├── utils/                 # Utilitaires réutilisables
│   │   ├── math.lua           # Distance, collision, Perlin noise
│   │   ├── player.lua         # Joueurs actifs, couleurs, messages
│   │   └── profiler.lua       # Performance profiling
│   └── systems/               # Systèmes de jeu
│       ├── save-load.lua      # GameCache save/load (multiplayer-safe)
│       ├── player-manager.lua # Kills, souls, rank, lives
│       ├── dungeon-config.lua # Sélection Summer/Winter/Evil
│       ├── proc-gen-bsp.lua   # BSP tree generation
│       ├── proc-gen-rooms.lua # Room generation (organic shapes)
│       ├── proc-gen-corridors.lua # L-shaped corridors avec chokepoints
│       ├── proc-gen.lua       # MST roads, entrances, orchestration
│       ├── game-state.lua     # États de jeu (prep, combat)
│       ├── wave-manager.lua   # Spawn et scaling des vagues
│       ├── multiboard.lua     # UI multiboard
│       └── base-commands.lua  # Commandes chat (-base)
├── docs/                      # Documentation complète
│   ├── SPRINT_1_IMPLEMENTATION.md  # BSP + génération bases
│   ├── SPRINT_2_IMPLEMENTATION.md  # Perlin noise (formes organiques)
│   ├── SPRINT_3_IMPLEMENTATION.md  # Chokepoints
│   ├── SPRINT_4_DOCUMENTATION.md   # Documentation FR
│   ├── GENERATION_PARAMS_FR.md     # Guide complet des paramètres
│   └── README_IMPLEMENTATION.md    # Notes d'implémentation
├── WorldEditorMap/            # Maps de test (.w3x)
│   ├── 28Dec2025.w3x          # Version actuelle
│   └── LuaDebugUtils_v2.5b.w3x # Map debug
├── README.md                  # Documentation principale
├── INSTALLATION.md            # Guide d'installation
├── CLAUDE_CODE_GUIDE.md       # CE FICHIER
├── PROJECT_CONTEXT.md         # Contexte détaillé du projet
└── .gitignore                 # Fichiers à ignorer
```

---

## 🏗️ Architecture technique

### Pipeline de génération procédurale

```
1. BSP Tree Generation (proc-gen-bsp.lua)
   ↓
2. Room Creation (proc-gen-rooms.lua)
   - Rectangles dans partitions
   - Déformation organique (Perlin noise)
   ↓
3. Corridor Generation (proc-gen-corridors.lua)
   - L-shaped corridors entre rooms adjacentes BSP
   - Chokepoints aux entrées (2 cells width)
   - Chokepoints aléatoires dans longs corridors
   ↓
4. Road Network - MST (proc-gen.lua)
   - Prim's algorithm
   - Routes courbées (Catmull-Rom splines)
   - Chokepoints aux entrées de bases
   ↓
5. Entrance Ring (proc-gen.lua)
   - 8-36 entrées selon config
   - Connexions au réseau
   ↓
6. Forest Filling (proc-gen.lua)
   - Cellules vides → forêt
   - ~10,000-15,000 destructibles
```

### Systèmes de jeu

**Save/Load:**
- GameCache (multiplayer-safe, pas de GetLocalPlayer)
- Versioning (CODE_VERSION)
- Hash des noms de joueurs
- Auto-save tous les 10 kills

**Player Manager:**
- Tracking: kills, souls, rank, lives
- 6 rangs: Recrue → Survivant → Vétéran → Élite → Maître → Légende
- Notifications de rank-up

**Wave Manager:**
- 60 vagues avec scaling
- Boss toutes les 5 vagues
- Spawn depuis entrées

**Game State:**
- Phases: Prep time → Combat → Victory/Defeat
- Timer de préparation
- Conditions de victoire/défaite

---

## 📊 État actuel du projet

### ✅ Sprints complétés

**Sprint 1: Architecture BSP + Génération de bases**
- BSP tree avec profondeur configurable (4-6)
- Génération de 15-48 bases selon profondeur
- Connexions via corridors L-shaped
- Réseau de routes MST (Prim's algorithm)
- **Fichiers:** proc-gen-bsp.lua, proc-gen-rooms.lua (version rectangulaire)

**Sprint 2: Génération Organique (Perlin Noise)**
- Perlin noise 2D multi-octaves dans math.lua
- Déformation organique des contours de bases
- Paramètres: ORGANIC_NOISE_SCALE (2.0), ORGANIC_NOISE_STRENGTH (2.5)
- Zone safe au centre (ORGANIC_MIN_CENTER_RADIUS = 2.0)
- **Fichiers modifiés:** src/utils/math.lua, src/systems/proc-gen-rooms.lua
- **Problème résolu:** Overflow du seed (room.id * 12345 → room.id * 137)

**Sprint 3: Chokepoints (Goulots d'étranglement)**
- Chokepoints aux entrées de bases (2 cells width)
- Transition progressive sur 25% de la longueur du corridor
- Chokepoints aléatoires dans corridors longs (≥12 cells, 50% chance)
- Implémenté dans corridors L-shaped ET routes MST
- **Fichiers modifiés:** src/systems/proc-gen-corridors.lua, src/systems/proc-gen.lua

**Sprint 4: Documentation FR complète**
- Guide exhaustif des paramètres de génération (1026 lignes)
- Diagrammes ASCII, exemples, troubleshooting
- Documentation de tous les paramètres BSP/Rooms/Corridors/Roads
- **Fichier créé:** docs/GENERATION_PARAMS_FR.md

### 🔄 Systèmes partiellement implémentés

**Wave Manager:**
- Structure en place
- Config des vagues définie (waves.lua)
- À implémenter: spawn automatique, scaling

**Game State:**
- États définis (prep, combat, victory, defeat)
- À implémenter: transitions, timers

**Multiboard:**
- Structure en place
- À implémenter: mise à jour en temps réel

---

## 🔧 Paramètres de génération clés

### BSP (Binary Space Partitioning)

```lua
-- src/config/constants.lua
Constants.BSP_MAX_DEPTH = 5              -- Profondeur arbre (4-6)
Constants.BSP_MIN_PARTITION_SIZE = 15    -- Taille min partition (cells)
Constants.BSP_SPLIT_VARIANCE = 0.2       -- Variance split (0.1-0.3)
```

**Impact:**
- Depth 4 → 16-24 bases
- Depth 5 → 32-48 bases
- Depth 6 → 64-96 bases

### Rooms (Bases)

```lua
-- src/config/constants.lua
Constants.ROOM_PADDING_MIN = 2           -- Espacement min (cells)
Constants.ROOM_PADDING_MAX = 4           -- Espacement max (cells)
Constants.ROOM_MIN_SIZE = 6              -- Taille min room (cells)
```

**Organic deformation:**
```lua
-- src/systems/proc-gen-rooms.lua
local ORGANIC_ENABLED = true
local ORGANIC_NOISE_SCALE = 2.0          -- Taille ondulations
local ORGANIC_NOISE_STRENGTH = 2.5       -- Amplitude déformation
local ORGANIC_MIN_CENTER_RADIUS = 2.0    -- Rayon centre safe
```

### Corridors

```lua
-- src/config/constants.lua
Constants.CORRIDOR_WIDTH_MIN = 3         -- Largeur min (cells)
Constants.CORRIDOR_WIDTH_MAX = 5         -- Largeur max (cells)
Constants.CORRIDOR_SECONDARY_COUNT = 6   -- Connexions secondaires
```

**Chokepoints:**
```lua
-- src/systems/proc-gen-corridors.lua
local CHOKEPOINT_ENABLED = true
local CHOKEPOINT_WIDTH = 2               -- Largeur au chokepoint (cells)
local CHOKEPOINT_LENGTH_PCT = 0.25       -- Longueur transition (25%)
local CHOKEPOINT_RANDOM_ENABLED = true   -- Chokepoints aléatoires
local CHOKEPOINT_RANDOM_MIN_LENGTH = 12  -- Longueur min pour random
local CHOKEPOINT_RANDOM_CHANCE = 0.5     -- 50% de chance
```

### Roads (Routes MST)

```lua
-- src/config/constants.lua
Constants.ROAD_WIDTH_NORMAL = 2          -- Largeur routes (cells)
Constants.EXTRA_ROAD_CONNECTIONS = 12    -- Connexions supplémentaires
```

**Chokepoints dans MST:**
```lua
-- src/systems/proc-gen.lua (fonction create_road)
local CHOKEPOINT_ENABLED = true
local CHOKEPOINT_WIDTH = 0               -- Radius (0 = 1 cell, 1 = 3 cells)
local CHOKEPOINT_LENGTH_PCT = 0.2        -- 20% de chaque extrémité
```

### Entrances

```lua
-- src/config/constants.lua
Constants.ENTRANCE_COUNT_SIMPLE = 18     -- Peu d'entrées
Constants.ENTRANCE_COUNT_COMPLEX = 24    -- Moyen
Constants.ENTRANCE_COUNT_SPACIOUS = 32   -- Nombreuses entrées
Constants.ENTRANCE_SPACING_CELLS = 10    -- Espacement min (cells)
Constants.ENTRANCE_PATHWAY_WIDTH = 4     -- Largeur chemins (cells)
```

---

## 🎨 Presets disponibles

### Summer Forest (Défensif)
```lua
{
    bsp_depth = 4,
    room_padding = 8,        -- Forêt TRÈS dense
    corridor_width = 2,      -- Corridors étroits
    loop_count = 3,
    road_width = 2,
    hub_connections = 8,
    entrance_count = 20
}
```
**Gameplay:** Défensif, nombreux chokepoints, vision limitée

### Winter Forest (Équilibré)
```lua
{
    bsp_depth = 4,
    room_padding = 7,
    corridor_width = 2,
    loop_count = 4,
    road_width = 2,
    hub_connections = 8,
    entrance_count = 28
}
```
**Gameplay:** Équilibré défense/attaque

### Evil Forest (Offensif)
```lua
{
    bsp_depth = 5,           -- Plus de bases
    room_padding = 6,
    corridor_width = 3,      -- Corridors larges
    loop_count = 5,
    road_width = 3,
    hub_connections = 10,
    entrance_count = 36
}
```
**Gameplay:** Mobilité, flanking, combats ouverts

---

## 🐛 Problèmes résolus et leçons apprises

### 1. Perlin Noise - Overflow du seed (Sprint 2)

**Problème:**
```lua
local noise_seed = room.id * 12345  -- Overflow! Valeurs aberrantes
-- noise = -8468.918 au lieu de [-1, 1]
```

**Solution:**
```lua
local noise_seed = room.id * 137  -- Multiplicateur plus petit
```

**Leçon:** Toujours vérifier les bornes des calculs en Lua/WC3.

### 2. Déformation organique trop agressive

**Problème:** 24.5% de cellules exclues, bases trop déformées

**Solution:**
```lua
-- Avant
local ORGANIC_NOISE_STRENGTH = 4.0
local ORGANIC_MIN_CENTER_RADIUS = 1.5

-- Après
local ORGANIC_NOISE_STRENGTH = 2.5  -- Moins agressif
local ORGANIC_MIN_CENTER_RADIUS = 2.0  -- Centre plus large
```

**Résultat:** ~15-20% d'exclusion, formes naturelles mais jouables

### 3. Caractère `%` dans les strings

**Problème:** Crashes ou comportements imprévisibles

**Solution:** Toujours utiliser "pct" au lieu de "%"

### 4. Chokepoints - Largeur variable progressive

**Problème initial:** Chokepoints brutaux, transitions abruptes

**Solution:** Interpolation basée sur le progrès
```lua
local function get_width_with_chokepoint(progress, max_width, segment_length, random_seed)
    if progress < CHOKEPOINT_LENGTH_PCT then
        -- Transition progressive sur 25% du début
        local t = progress / CHOKEPOINT_LENGTH_PCT
        return math.floor(CHOKEPOINT_WIDTH + (max_width - CHOKEPOINT_WIDTH) * t)
    elseif progress > (1.0 - CHOKEPOINT_LENGTH_PCT) then
        -- Transition progressive sur 25% de la fin
        local t = (1.0 - progress) / CHOKEPOINT_LENGTH_PCT
        return math.floor(CHOKEPOINT_WIDTH + (max_width - CHOKEPOINT_WIDTH) * t)
    else
        return max_width
    end
end
```

---

## 📝 Conventions de réponse pour Claude Code

### Format de réponse OBLIGATOIRE

À la fin de CHAQUE réponse contenant des modifications de code, TOUJOURS inclure:

```markdown
## 📂 Fichiers modifiés

### Fichiers à copier dans World Editor (dans l'ordre):

1. **src/utils/math.lua** → Module `20-math`
   - Modifications: Ajout fonction perlin_noise_2d
   - Lignes: 240-280

2. **src/systems/proc-gen-rooms.lua** → Module `34-proc-gen-rooms`
   - Modifications: Configuration ORGANIC, fonction is_cell_in_organic_room
   - Lignes: 54-120

3. **src/config/constants.lua** → Module `10-constants`
   - Modifications: Ajout BSP_ORGANIC_ENABLED
   - Lignes: 92-95

### Fichiers de documentation créés/modifiés:

- **docs/SPRINT_2_IMPLEMENTATION.md** (lecture seule, pas de copie nécessaire)
```

**IMPORTANT:** Ce format permet à l'utilisateur de copier rapidement les bons fichiers dans le bon ordre dans World Editor.

### Checklist avant de répondre

Avant de valider une réponse avec du code:

- [ ] Vérifier qu'il n'y a AUCUN caractère `%` dans les strings
- [ ] Vérifier que les noms de variables respectent les conventions (camelCase pour locales, PascalCase pour namespaces)
- [ ] Vérifier que les print() incluent le tag du système (ex: `[PROCGEN]`, `[MATH]`)
- [ ] Inclure la section "Fichiers modifiés" à la fin
- [ ] Préciser les numéros de lignes modifiées si pertinent

---

## 🚀 Workflow de développement

### Ajouter une nouvelle fonctionnalité

1. **Planifier:**
   - Identifier les fichiers à modifier
   - Vérifier les dépendances (ordre de chargement)
   - Créer un sprint document dans `docs/` si c'est une grosse feature

2. **Implémenter:**
   - Éditer les fichiers dans VSCode
   - Tester la syntaxe Lua (pas d'erreurs évidentes)
   - Ajouter des print() de debug avec tags

3. **Copier vers World Editor:**
   - Suivre la section "Fichiers modifiés" de la réponse de Claude
   - Copier dans l'ordre indiqué
   - Vérifier les préfixes numériques

4. **Tester:**
   - `Ctrl + S` dans World Editor
   - `F9` pour test map
   - Vérifier console ingame pour messages de debug
   - Si crash: consulter `War3log.txt`

5. **Commit Git:**
   - `git add .`
   - `git commit -m "feat: description de la feature"`
   - `git push origin main`

### Débugger un problème

1. **Console ingame:**
   - Chercher les messages `[TAG] Loaded successfully`
   - Identifier le dernier système chargé avant crash

2. **War3log.txt:**
   - Localisation: `%USERPROFILE%\Documents\Warcraft III\Logs\War3log.txt`
   - Chercher les erreurs Lua (lignes, syntax errors)

3. **Vérifications communes:**
   - Ordre des scripts (préfixes 00-, 10-, 20-, etc.)
   - OnInit en premier (00-OnInit)
   - Main en dernier (99-main)
   - Caractère `%` dans les strings
   - FourCC syntax: `FourCC('code')`

---

## 📚 Ressources et références

### Documentation externe

- **Total Initialization:** https://www.hiveworkshop.com/threads/total-initialization.317099/
- **Hiveworkshop Lua Guide:** https://www.hiveworkshop.com/threads/a-comprehensive-guide-to-mapping-in-lua.341880/
- **Warcraft 3 Lua API:** https://github.com/nvs/w3x2lni/wiki/Lua-API

### Documentation interne

- [README.md](README.md) - Documentation principale du projet
- [INSTALLATION.md](INSTALLATION.md) - Guide d'installation détaillé
- [docs/GENERATION_PARAMS_FR.md](docs/GENERATION_PARAMS_FR.md) - Guide complet des paramètres
- [docs/SPRINT_1_IMPLEMENTATION.md](docs/SPRINT_1_IMPLEMENTATION.md) - Sprint 1 (BSP)
- [docs/SPRINT_2_IMPLEMENTATION.md](docs/SPRINT_2_IMPLEMENTATION.md) - Sprint 2 (Perlin)
- [docs/SPRINT_3_IMPLEMENTATION.md](docs/SPRINT_3_IMPLEMENTATION.md) - Sprint 3 (Chokepoints)
- [docs/SPRINT_4_DOCUMENTATION.md](docs/SPRINT_4_DOCUMENTATION.md) - Sprint 4 (Doc FR)

---

## 🎯 Prochaines étapes suggérées

### Features prioritaires

1. **Système de vagues complet:**
   - Spawn automatique depuis entrées
   - Scaling basé sur numéro de vague
   - Boss toutes les 5 vagues

2. **Game state avec timers:**
   - Prep time avant vague
   - Timer de vague
   - Victory/defeat conditions

3. **Multiboard dynamique:**
   - Affichage kills, rank, lives en temps réel
   - Update automatique

4. **Système de vies:**
   - Perte de vie si zombie atteint base
   - Élimination à 0 vies
   - Resurrection possible?

### Améliorations secondaires

1. **Optimisation performance:**
   - Profiler les gros appels (destructibles placement)
   - Batch processing si besoin
   - Cache des calculs de distance

2. **Polish visuel:**
   - Effets visuels sur rank-up
   - Sons lors de spawn de vagues
   - Minimap pings pour événements importants

3. **Balance:**
   - Tester différentes configs de biomes
   - Ajuster scaling des vagues
   - Tweaker les rewards (souls)

---

## 📋 Checklist après /clear

Quand Claude Code redémarre, vérifier que les points suivants sont compris:

- [ ] Projet = Map Warcraft 3 en Lua avec génération procédurale
- [ ] Workflow = Copy-paste manuel vers World Editor (pas de build tools)
- [ ] JAMAIS utiliser `%` dans les strings → utiliser "pct"
- [ ] Toujours donner la liste des fichiers modifiés à la fin
- [ ] Sprints 1-4 complétés (BSP, Perlin, Chokepoints, Documentation FR)
- [ ] Ordre de chargement des scripts = critique (préfixes numériques)
- [ ] Architecture BSP → Rooms → Corridors → MST Roads → Entrances → Forest
- [ ] Paramètres clés dans constants.lua et fichiers de config
- [ ] Git configuré, repository GitHub actif

---

**Dernière mise à jour:** 2025-12-31
**Version du projet:** Sprint 4 complété
**Prochaine étape suggérée:** Implémentation complète du Wave Manager

---

**Note pour Claude Code:**
Ce fichier doit être lu EN PREMIER après un /clear. Il contient TOUTES les informations critiques pour éviter de redemander le contexte. Si quelque chose n'est pas clair, consulter les fichiers de documentation dans `docs/` avant de demander à l'utilisateur.
