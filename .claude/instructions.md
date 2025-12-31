# Claude Code Instructions - Hive Survival WC3

**🤖 Ce fichier est chargé automatiquement par Claude Code à chaque session**

---

## 📖 LIRE EN PRIORITÉ

Après un `/clear` ou au démarrage d'une nouvelle session, **TOUJOURS** lire ces fichiers dans l'ordre:

1. **Ce fichier** (.claude/instructions.md) - Instructions de base
2. [CLAUDE_CODE_GUIDE.md](../CLAUDE_CODE_GUIDE.md) - Guide exhaustif du projet
3. [PROJECT_CONTEXT.md](../PROJECT_CONTEXT.md) - Contexte rapide (2 min)

---

## ⚠️ RÈGLES CRITIQUES - JAMAIS OUBLIER

### 1. Caractère `%` INTERDIT dans les strings

```lua
❌ print("50% done")        -- CRASH WC3
✅ print("50 pct done")     -- OK
```

**Pourquoi:** Le `%` est un pattern de formatage en Lua WC3 et cause des crashes.

### 2. Format de réponse OBLIGATOIRE

À la fin de **CHAQUE réponse** contenant du code, inclure:

```markdown
## 📂 Fichiers modifiés

1. **src/systems/[nom].lua** → Module `[NN-nom]`
   - Modifications: [description]
   - Lignes: [numéros si pertinent]

2. **[autre fichier]** → Module `[NN-nom]`
   - Modifications: [description]
```

**Pourquoi:** L'utilisateur copie manuellement les fichiers dans World Editor. Cette section facilite le workflow.

### 3. Conventions de nommage

- Fichiers: `kebab-case.lua` (ex: `proc-gen-rooms.lua`)
- Variables locales: `snake_case` (ex: `local room_width`)
- Namespaces: `PascalCase` (ex: `MathUtils`, `Constants`)
- Fonctions publiques: `namespace.camelCase` (ex: `MathUtils.distance`)

---

## 🏗️ Architecture du projet

**Type:** Map Warcraft 3 Lua avec génération procédurale
**Workflow:** Copy-paste MANUEL vers World Editor (pas de build tools)
**Repository:** https://github.com/YacineKhamis/HiveSurvival_WC3_LUA.git

**Pipeline de génération:**
```
BSP Tree → Organic Rooms (Perlin) → Corridors (Chokepoints) → MST Roads → Entrances → Forest
```

**Sprints complétés:** 1-4 (BSP, Perlin Noise, Chokepoints, Documentation FR)

---

## 📂 Structure rapide

```
src/
├── config/         # constants.lua, biomes.lua, dungeon-walls.lua, waves.lua
├── utils/          # math.lua (Perlin!), player.lua, profiler.lua
└── systems/        # proc-gen-*.lua, save-load.lua, player-manager.lua, etc.

docs/               # SPRINT_*.md, GENERATION_PARAMS_FR.md
libraries/          # OnInit.lua, DebugUtils.lua (TOUJOURS en premier)
WorldEditorMap/     # *.w3x maps de test
```

---

## 🔧 Ordre de chargement World Editor

**CRITIQUE:** Les scripts doivent être chargés avec des préfixes numériques:

```
00-OnInit             ← TOUJOURS EN PREMIER
01-DebugUtils
10-constants
11-dungeon-walls
20-math               ← Perlin noise ici
...
33-proc-gen-bsp
34-proc-gen-rooms     ← Organic shapes
35-proc-gen-corridors ← Chokepoints
36-proc-gen           ← MST, entrances
...
99-main               ← TOUJOURS EN DERNIER
```

**Nouveau fichier?** → Trouver le bon numéro de préfixe selon les dépendances.

---

## 🎯 Paramètres clés à connaître

**BSP (constants.lua):**
- `BSP_MAX_DEPTH = 5` (4-6) → Nombre de bases
- `BSP_MIN_PARTITION_SIZE = 15` → Taille min partition

**Rooms (constants.lua + proc-gen-rooms.lua):**
- `ROOM_PADDING_MIN/MAX = 2-4` → Densité de forêt
- `ORGANIC_NOISE_STRENGTH = 2.5` → Amplitude déformation Perlin
- `ORGANIC_MIN_CENTER_RADIUS = 2.0` → Zone safe au centre

**Corridors (constants.lua + proc-gen-corridors.lua):**
- `CORRIDOR_WIDTH_MIN/MAX = 3-5` → Largeur
- `CHOKEPOINT_WIDTH = 2` → Largeur aux chokepoints
- `CHOKEPOINT_LENGTH_PCT = 0.25` → 25% transition progressive

---

## 🐛 Pièges à éviter

1. **Overflow Perlin seed:** Utiliser `room.id * 137` pas `room.id * 12345`
2. **Déformation trop forte:** Ne pas dépasser STRENGTH = 3.0
3. **Caractère %:** Systématiquement utiliser "pct"
4. **Ordre scripts:** Vérifier les dépendances avant de modifier l'ordre
5. **FourCC syntax:** Toujours `FourCC('code')` avec quotes

---

## 📝 Checklist avant réponse

Avant de valider une réponse contenant du code:

- [ ] Aucun `%` dans les strings
- [ ] Print statements avec tags: `[MATH]`, `[PROCGEN]`, etc.
- [ ] Section "Fichiers modifiés" à la fin
- [ ] Conventions de nommage respectées
- [ ] Pas de références à des build tools (tout est manuel)

---

## 🚀 Workflow utilisateur

1. **Éditer** le fichier dans VSCode
2. **Copier** tout le contenu (`Ctrl+A`, `Ctrl+C`)
3. **Ouvrir** World Editor → Module Manager (`Ctrl+U`)
4. **Trouver** le Script Document (ex: `36-proc-gen`)
5. **Coller** (`Ctrl+A`, `Ctrl+V`)
6. **Sauvegarder** map (`Ctrl+S`)
7. **Tester** (`F9`)

**Pourquoi la section "Fichiers modifiés" est importante:** Elle guide l'utilisateur sur quels fichiers copier et dans quel ordre.

---

## 📚 Documentation disponible

**Guides complets:**
- [CLAUDE_CODE_GUIDE.md](../CLAUDE_CODE_GUIDE.md) - **LIRE EN PRIORITÉ** après /clear
- [PROJECT_CONTEXT.md](../PROJECT_CONTEXT.md) - Référence rapide (2 min)
- [docs/GENERATION_PARAMS_FR.md](../docs/GENERATION_PARAMS_FR.md) - Tous les paramètres

**Sprints:**
- [docs/SPRINT_1_IMPLEMENTATION.md](../docs/SPRINT_1_IMPLEMENTATION.md) - BSP
- [docs/SPRINT_2_IMPLEMENTATION.md](../docs/SPRINT_2_IMPLEMENTATION.md) - Perlin Noise
- [docs/SPRINT_3_IMPLEMENTATION.md](../docs/SPRINT_3_IMPLEMENTATION.md) - Chokepoints
- [docs/SPRINT_4_DOCUMENTATION.md](../docs/SPRINT_4_DOCUMENTATION.md) - Doc FR

**Général:**
- [README.md](../README.md) - Documentation principale
- [INSTALLATION.md](../INSTALLATION.md) - Guide installation

---

## 🎯 Prochaines features suggérées

1. **Wave Manager complet** - Spawn auto, scaling, boss
2. **Game State avec timers** - Prep time, transitions
3. **Multiboard dynamique** - Update temps réel
4. **Système de vies complet** - Perte si zombie atteint base

---

## 💡 Tips pour Claude Code

**Comprendre rapidement le projet:**
1. Lire CLAUDE_CODE_GUIDE.md (5-10 min)
2. Consulter les SPRINT_*.md pour l'historique
3. Vérifier constants.lua pour les paramètres actuels

**Avant de proposer des modifications:**
1. Identifier les fichiers à modifier
2. Vérifier l'ordre de chargement (préfixes)
3. Prévoir la section "Fichiers modifiés"

**En cas de doute:**
1. Consulter docs/GENERATION_PARAMS_FR.md
2. Chercher dans les sprints pour voir comment un problème similaire a été résolu
3. Demander à l'utilisateur plutôt que de deviner

---

**Dernière mise à jour:** 2025-12-31
**Status:** Sprint 4 complété, prêt pour Wave Manager

---

**Note importante:** Ce fichier est AUTOMATIQUEMENT chargé par Claude Code. Il contient les instructions minimales. Pour le contexte complet, TOUJOURS lire CLAUDE_CODE_GUIDE.md après un /clear.
