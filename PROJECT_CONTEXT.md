# Project Context - Hive Survival WC3

**🔍 Référence rapide pour comprendre le projet en 2 minutes**

---

## Identité du projet

- **Nom:** Hive Survival
- **Type:** Map Warcraft 3 Lua (survival avec génération procédurale)
- **Repo:** https://github.com/YacineKhamis/HiveSurvival_WC3_LUA.git
- **Workflow:** Copy-paste manuel vers World Editor (PAS de build tools)
- **Langage:** Lua pour WC3 1.33+

---

## ⚠️ RÈGLE ABSOLUE #1

**JAMAIS de caractère `%` dans les strings Lua WC3**

```lua
❌ print("24.5% excluded")     -- CRASH
✅ print("24.5 pct excluded")  -- OK
```

---

## Architecture en 30 secondes

```
BSP Tree → Rooms (organic Perlin) → Corridors (chokepoints)
   ↓
MST Roads (Catmull-Rom splines) → Entrances → Forest filling
   ↓
Save/Load (GameCache) + Player Manager + Waves
```

---

## Sprints complétés

1. ✅ **Sprint 1:** BSP + génération bases
2. ✅ **Sprint 2:** Formes organiques (Perlin noise)
3. ✅ **Sprint 3:** Chokepoints aux entrées
4. ✅ **Sprint 4:** Documentation FR complète

---

## Fichiers clés

**Config:**
- `src/config/constants.lua` - Tous les paramètres
- `src/config/biomes.lua` - 4 biomes
- `src/config/dungeon-walls.lua` - Murs par thème

**Génération:**
- `src/systems/proc-gen-bsp.lua` - BSP tree
- `src/systems/proc-gen-rooms.lua` - Rooms + Perlin noise
- `src/systems/proc-gen-corridors.lua` - Corridors + chokepoints
- `src/systems/proc-gen.lua` - MST roads + entrances

**Utils:**
- `src/utils/math.lua` - Perlin noise, distance, collision
- `src/utils/player.lua` - Player utilities

**Game:**
- `src/systems/save-load.lua` - GameCache save/load
- `src/systems/player-manager.lua` - Kills, rank, lives
- `src/systems/wave-manager.lua` - Vagues (à compléter)

---

## Paramètres importants

```lua
-- BSP
Constants.BSP_MAX_DEPTH = 5              // 4-6 (nombre de bases)
Constants.BSP_MIN_PARTITION_SIZE = 15    // Taille min partition

// Rooms
Constants.ROOM_PADDING_MIN = 2           // Espacement → densité forêt
Constants.ROOM_MIN_SIZE = 6              // Taille min base

// Organic (proc-gen-rooms.lua)
ORGANIC_NOISE_SCALE = 2.0                // Taille ondulations
ORGANIC_NOISE_STRENGTH = 2.5             // Amplitude déformation
ORGANIC_MIN_CENTER_RADIUS = 2.0          // Centre safe

// Corridors
Constants.CORRIDOR_WIDTH_MIN = 3         // Largeur corridors
CHOKEPOINT_WIDTH = 2                     // Largeur aux chokepoints
CHOKEPOINT_LENGTH_PCT = 0.25             // 25% transition
```

---

## Ordre de chargement World Editor

```
00-OnInit           (PREMIER)
01-DebugUtils
10-constants
20-math
30-save-load
33-proc-gen-bsp
34-proc-gen-rooms
35-proc-gen-corridors
36-proc-gen
99-main             (DERNIER)
```

---

## Format de réponse obligatoire

**À CHAQUE modification de code, TOUJOURS terminer par:**

```markdown
## 📂 Fichiers modifiés

1. **src/systems/proc-gen.lua** → Module `36-proc-gen`
   - Modifications: [description]
   - Lignes: [numéros]

2. **src/config/constants.lua** → Module `10-constants`
   - Modifications: [description]
```

---

## Problèmes connus résolus

1. **Perlin noise overflow:** `room.id * 12345` → `room.id * 137`
2. **Déformation trop forte:** STRENGTH 4.0 → 2.5, RADIUS 1.5 → 2.0
3. **Caractère %:** Toujours utiliser "pct"

---

## Prochaines étapes

1. Wave manager complet (spawn auto, scaling)
2. Game state avec timers
3. Multiboard dynamique
4. Système de vies complet

---

## Ressources

- [CLAUDE_CODE_GUIDE.md](CLAUDE_CODE_GUIDE.md) - Guide exhaustif
- [docs/GENERATION_PARAMS_FR.md](docs/GENERATION_PARAMS_FR.md) - Tous les paramètres
- [README.md](README.md) - Documentation principale

---

**Ce fichier = référence rapide. Pour le détail complet → CLAUDE_CODE_GUIDE.md**
