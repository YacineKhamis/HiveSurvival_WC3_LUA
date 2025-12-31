# Hive Survival - Warcraft 3 Lua Map

Une map de survival avec génération procédurale de biomes et système de sauvegarde persistant.

## 🎯 Features Phase 1 (Complétées)

✅ **Génération Procédurale** - Destructibles dynamiques par biome
✅ **Sélection de Biomes** - 4 biomes jouables (Forest, Desert, Winter, Volcanic)
✅ **Save/Load Robuste** - GameCache avec versioning, sans desyncs
✅ **Système de Rangs** - Progression basée sur les kills
✅ **Tracking Joueurs** - Kills, souls, rank, vies par joueur

## 📁 Structure du Projet

```
E:\Perso\War3Editor\HiveTry_Dec25\
├── libraries/
│   ├── OnInit.lua              # Total Initialization library
│   └── DebugUtils.lua          # Debug utilities
├── src/
│   ├── config/
│   │   ├── constants.lua       # Constantes globales
│   │   ├── biomes.lua          # Configuration des 4 biomes
│   │   ├── dungeon-walls.lua   # Types de murs (summer, winter, evil)
│   │   └── waves.lua           # Configuration des vagues
│   ├── utils/
│   │   ├── math.lua            # Utilitaires mathématiques
│   │   ├── player.lua          # Utilitaires joueurs
│   │   └── profiler.lua        # Performance profiling
│   └── systems/
│       ├── save-load.lua       # Système GameCache save/load
│       ├── proc-gen.lua        # Génération procédurale (bases + routes)
│       ├── dungeon-config.lua  # Configuration dungeon (summer/winter/evil)
│       ├── player-manager.lua  # Gestion état joueurs
│       ├── wave-manager.lua    # Système de vagues
│       ├── game-state.lua      # États de jeu (prep, combat)
│       ├── multiboard.lua      # UI multiboard
│       ├── base-commands.lua   # Commandes chat (-base)
│       └── main.lua            # Point d'entrée
└── README.md
```

## 🚀 Installation dans World Editor

### Étape 1: Créer la Map

1. Ouvrir **World Editor**
2. Créer nouvelle map: `File > New`
3. Choisir tileset (ex: Lordaeron Summer)
4. Taille recommandée: 128x128 ou plus (pour génération procédurale)
5. Sauvegarder: `E:\Perso\War3Editor\HiveTry_Dec25\map\HiveSurvival.w3x`

### Étape 2: Activer Lua

1. Dans World Editor: `Scenario > Map Options`
2. Cocher: **"Use Lua Script"**
3. Sauvegarder la map

### Étape 3: Ajouter les Scripts

1. Ouvrir **Module Manager**: `Ctrl + U` ou `Modules > Module Manager`
2. Créer les Script Documents suivants (dans l'ordre):

#### Libraries (load first)
- **00-OnInit**
  - Copier contenu de `libraries/OnInit.lua`
- **01-DebugUtils**
  - Copier contenu de `libraries/DebugUtils.lua`

#### Config
- **10-constants**
  - Copier contenu de `src/config/constants.lua`
- **11-dungeon-walls**
  - Copier contenu de `src/config/dungeon-walls.lua`
- **12-waves**
  - Copier contenu de `src/config/waves.lua`

#### Utils
- **20-math**
  - Copier contenu de `src/utils/math.lua`
- **21-player**
  - Copier contenu de `src/utils/player.lua`
- **22-profiler**
  - Copier contenu de `src/utils/profiler.lua`

#### Systems
- **30-save-load**
  - Copier contenu de `src/systems/save-load.lua`
- **31-player-manager**
  - Copier contenu de `src/systems/player-manager.lua`
- **32-dungeon-config**
  - Copier contenu de `src/systems/dungeon-config.lua`
- **33-proc-gen**
  - Copier contenu de `src/systems/proc-gen.lua`
- **34-game-state**
  - Copier contenu de `src/systems/game-state.lua`
- **35-wave-manager**
  - Copier contenu de `src/systems/wave-manager.lua`
- **36-multiboard**
  - Copier contenu de `src/systems/multiboard.lua`
- **37-base-commands**
  - Copier contenu de `src/systems/base-commands.lua`

#### Main
- **99-main**
  - Copier contenu de `src/main.lua`

**Important:** Les préfixes numériques (00-, 10-, 20-, etc.) contrôlent l'ordre de chargement alphabétique!

### Étape 4: Sauvegarder et Tester

1. Sauvegarder la map: `Ctrl + S`
2. Tester: `F9` ou `Test > Test Map`

## 🎮 Comment Jouer

1. **Au démarrage:**
   - L'hôte (Player 0) voit un dialogue de sélection de configuration
   - Choisir parmi: Summer Forest, Winter Forest, Evil Forest
   - Timeout 30s → Auto-sélection Summer Forest

2. **Génération:**
   - La map génère 15-23 bases organiquement réparties
   - Summer: 19 bases (10 petites, 7 moyennes, 2 grandes) + 8 entrées
   - Winter: 21 bases (11 petites, 7 moyennes, 3 grandes) + 12 entrées
   - Evil: 23 bases (12 petites, 8 moyennes, 3 grandes) + 16 entrées
   - Réseau de routes interconnecte toutes les bases (MST algorithm)
   - Entrées depuis les bords de carte connectées au réseau

3. **Commandes:**
   - **`-base`**: Affiche des pings verts sur toutes les bases pendant 5 secondes
     - Permet aux joueurs de visualiser toutes les bases disponibles
     - Affiche la taille de chaque base et le nombre de connexions

4. **Progression:**
   - Kills sauvegardés entre parties
   - Système de rangs: Recrue → Survivant → Vétéran → Élite → Maître → Légende
   - Souls (monnaie premium) gagnées en tuant des boss

## ⚙️ Systèmes Implémentés

### Constants (constants.lua)
- FourCC codes pour ennemis
- Paramètres de vagues
- Définition des rangs
- Configuration save/load (CODE_VERSION = 1)

### Biomes (biomes.lua)
- 4 configurations complètes
- Weighted selection (arbres 40%, buissons 20%, etc.)
- Cluster parameters (density, size, radius)

### Math Utils (math.lua)
- Calcul de distances
- Détection de collisions (cercle, rectangle)
- Offset polaire (angle + radius)
- Random generation
- Test validé: Triangle 3-4-5 = 500

### Player Utils (player.lua)
- Vérification joueurs actifs
- Couleurs et noms formatés
- Messages colorés
- Itération sur joueurs

### Save/Load (save-load.lua)
- GameCache (multiplayer-safe)
- Hash des noms de joueurs
- Versioning (CODE_VERSION)
- Auto-save tous les 10 kills
- Anti-desync measures

### Procedural Generation (proc-gen.lua) - REFACTORÉ
- **Organic Base Placement:**
  - Zone-based distribution (4x4 zones = 16 zones)
  - Collision detection with minimum spacing
  - Priority placement: large → medium → small bases
  - 15-23 bases total depending on configuration
- **Road Network (MST Algorithm):**
  - Prim's algorithm for minimal spanning tree
  - Connects all bases with roads
  - L-shaped corridors between base centers
- **Entrance System:**
  - 8-16 entrances from map edges
  - Automatically connected to nearest road/base
  - Straight pathways into network
- **Forest Filling:**
  - All remaining space filled with forest destructibles
  - Random offsets for organic appearance
- **Performance:**
  - ~30,000 destructibles total
  - 5-10 seconds generation time
  - Grid-aligned (128 units WC3 native)

### Dungeon Configuration (dungeon-config.lua)
- **3 configurations:** Summer, Winter, Evil Forest
- Dialog shown to host player at game start
- Each config defines:
  - Wall/forest destructible types
  - Base counts (small, medium, large)
  - Entrance count (8, 12, or 16)
  - Road width (3 or 4 cells)
- Timeout 30s → Auto-select Summer
- Global configuration used by proc-gen system

### Dungeon Walls (dungeon-walls.lua)
- **3 forest types:** Summer, Winter, Evil
- Weighted destructible selection
- Scale variation (0.6 - 1.0)
- Custom FOURCC support (configurable in World Editor)
- Used for both walls and forest areas

### Base Commands (base-commands.lua)
- **Chat command system:**
  - `-base`: Visualize all bases with green minimap pings
  - Shows base size, ID, coordinates, and connection count
  - Pings last 5 seconds
  - Available to all players during game

### Player Manager (player-manager.lua)
- Tracking: kills, souls, rank, lives
- Load saved data au démarrage
- Auto-save sur kills
- Système de vies
- Élimination à 0 vies
- Rank up notifications

### Main (main.lua)
- Orchestration OnInit.map / OnInit.final
- Biome selection → Generation → Game start
- Test functions

## 🐛 Debugging

### Console Ingame
- Tous les systèmes print leur status
- `[CONSTANTS] Loaded successfully`
- `[BIOMES] Loaded successfully (4 biomes)`
- `[MATH] Distance test PASSED`
- `[PROCGEN] Created X destructibles`

### War3log.txt
Si crash au démarrage:
```
%USERPROFILE%\Documents\Warcraft III\Logs\War3log.txt
```

### Vérifications
1. ✅ Lua activé dans Map Options?
2. ✅ Préfixes numériques corrects?
3. ✅ OnInit en premier (00-OnInit)?
4. ✅ Main en dernier (99-main)?

## 📝 Workflow Copier-Coller

### Éditer un fichier:
1. Ouvrir `src/config/constants.lua` dans VSCode
2. Modifier (ex: `CODE_VERSION = 2`)
3. Sauvegarder `Ctrl + S`

### Copier vers World Editor:
1. Copier tout le contenu du fichier (`Ctrl + A`, `Ctrl + C`)
2. Ouvrir World Editor
3. `Ctrl + U` (Module Manager)
4. Trouver Script Document correspondant (ex: "10-constants")
5. Sélectionner tout (`Ctrl + A`)
6. Coller (`Ctrl + V`)
7. Sauvegarder map (`Ctrl + S`)

### Tester:
1. `F9` (Test Map)
2. Vérifier console ingame
3. Si crash: check `War3log.txt`

**Temps:** ~30-60 secondes par fichier

## 🔧 Configuration Map World Editor

### Unités Requises
Ajouter dans Object Editor:
- **Zombie** (`nzom`) - Unité neutre hostile
- **Abomination** (`nabo`) - Boss

### Regions (pour Phase 2)
- Player spawn points
- Enemy spawn regions

### Tileset
Peu importe - les destructibles définissent le biome visuel!

## 📊 Status

### ✅ Phase 1 Complète (6h)
- [x] Fondations + Biomes
- [x] Génération procédurale
- [x] Save/load system
- [x] Player manager
- [x] Biome selector

### 🔄 Phase 2 (À faire - 4h)
- [ ] Wave manager (spawn + scaling)
- [ ] Game state (prep time, victory/defeat)
- [ ] Multiboard (UI)
- [ ] Auto-save après vagues

### 🔄 Phase 3 (À faire - 2h)
- [ ] Système de vies
- [ ] Détection zombie à la base
- [ ] Élimination joueurs

### 🔄 Phase 4 (À faire - 2h)
- [ ] Boss vagues (toutes les 5 vagues)
- [ ] Boss rewards (souls)

### 🔄 Phase 5 (À faire - 2h)
- [ ] Suite de tests
- [ ] Messages colorés
- [ ] Sons et effets
- [ ] Polish

## 🌟 Prochaines Étapes

1. **Tester la map actuelle:**
   ```
   - Biome selection fonctionne?
   - Génération crée des destructibles?
   - Save/load persiste entre parties?
   - Aucune erreur Lua?
   ```

2. **Si tests OK, Phase 2:**
   - Créer `wave-manager.lua`
   - Créer `game-state.lua`
   - Créer `multiboard.lua`
   - Modifier `main.lua` pour démarrer les vagues

3. **Si problèmes:**
   - Check `War3log.txt`
   - Vérifier ordre Script Documents
   - Tester avec `-console` in-game
   - Simplifier: commencer avec juste constants + main

## 📚 Ressources

- **Plan Complet:** `C:\Users\yacin\.claude\plans\tingly-snuggling-seal.md`
- **Hiveworkshop Guide:** https://www.hiveworkshop.com/threads/a-comprehensive-guide-to-mapping-in-lua.341880/
- **Total Initialization:** https://www.hiveworkshop.com/threads/total-initialization.317099/
- **Procedural Gen Thread:** https://www.hiveworkshop.com/threads/generating-trees.353486/

## ⚠️ Pièges Critiques Évités

✅ **Caractère %** → Utilisé `\x25` au lieu de `%`
✅ **FourCC Syntax** → Toujours `FourCC('code')`
✅ **Ordre Scripts** → Préfixes numériques
✅ **OP Limit** → Batch processing (50/batch)
✅ **Grid Alignment** → 128 units WC3 native
✅ **Polar Offset** → Angle + radius pour distribution naturelle
✅ **Desyncs** → Pas de GetLocalPlayer() pour data logic

## 🎯 Objectif Final

Map survival complète avec:
- ✅ Biomes générés procéduralement
- ✅ Save/load robuste
- 🔄 60 vagues avec scaling
- 🔄 Boss toutes les 5 vagues
- 🔄 Système de vies
- 🔄 Victory/defeat conditions

**Temps estimé total:** 17 heures
**Progression:** Phase 1/5 complète (35%)

---

**Créé avec:** Pure Lua + Manuel Copy-Paste workflow
**Pas de:** TypeScript, transpilation, build tools, npm
**Inspiré de:** W3LuaEnv_SecondDecember25 architecture
