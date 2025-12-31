# 📋 Guide d'Installation - Ordre des Scripts

## 🎯 Ordre de Copie (CRITIQUE!)

Les scripts doivent être copiés dans World Editor **dans cet ordre exact** (ordre alphabétique):

### Libraries (Chargent en premier)
| Script Document | Fichier Source | Priorité |
|-----------------|----------------|----------|
| `00-OnInit` | [libraries/OnInit.lua](E:\Perso\War3Editor\HiveTry_Dec25\libraries\OnInit.lua) | ⚠️ PREMIER |

### Configuration
| Script Document | Fichier Source | Description |
|-----------------|----------------|-------------|
| `10-constants` | [src/config/constants.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\config\constants.lua) | Constantes globales |
| `11-dungeon-walls` | [src/config/dungeon-walls.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\config\dungeon-walls.lua) | Types de murs (arbres, rochers) |
| `12-waves` | [src/config/waves.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\config\waves.lua) | Config vagues |

### Utilities
| Script Document | Fichier Source | Description |
|-----------------|----------------|-------------|
| `20-math` | [src/utils/math.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\utils\math.lua) | Math utilities |
| `21-player` | [src/utils/player.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\utils\player.lua) | Player utilities |
| `22-profiler` | [src/utils/profiler.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\utils\profiler.lua) | Performance profiling |

### Systems
| Script Document | Fichier Source | Description |
|-----------------|----------------|-------------|
| `30-save-load` | [src/systems/save-load.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\save-load.lua) | GameCache save/load |
| `31-proc-gen` | [src/systems/proc-gen.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\proc-gen.lua) | Génération donjons |
| `32-dungeon-config` | [src/systems/dungeon-config.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\dungeon-config.lua) | Dialogue config donjon |
| `33-player-manager` | [src/systems/player-manager.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\player-manager.lua) | Gestion joueurs |
| `34-wave-manager` | [src/systems/wave-manager.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\wave-manager.lua) | Spawn vagues |
| `35-game-state` | [src/systems/game-state.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\game-state.lua) | Phases de jeu |
| `36-multiboard` | [src/systems/multiboard.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\systems\multiboard.lua) | UI tableau |

### Main (Charge en dernier)
| Script Document | Fichier Source | Priorité |
|-----------------|----------------|----------|
| `99-main` | [src/main.lua](E:\Perso\War3Editor\HiveTry_Dec25\src\main.lua) | ⚠️ DERNIER |

---

## 📝 Workflow de Copie Rapide

### Étape 1: Ouvrir World Editor
1. Ouvrir votre map: `E:\Perso\War3Editor\HiveTry_Dec25\map\HiveSurvival.w3x`
2. `Ctrl + U` → Module Manager

### Étape 2: Créer les Script Documents

Pour chaque ligne du tableau ci-dessus:

1. **Click droit** dans Module Manager → `New` → `Script`
2. **Nommer** avec le préfixe exact (ex: `00-OnInit`)
3. **Ouvrir** le fichier source dans VSCode
4. **Copier tout** (`Ctrl + A`, `Ctrl + C`)
5. **Coller** dans le Script Document (`Ctrl + V`)
6. **Sauvegarder map** (`Ctrl + S`)

### Étape 3: Vérifier l'Ordre

Dans Module Manager, les scripts doivent apparaître **dans cet ordre alphabétique**:

```
00-OnInit
10-constants
11-dungeon-walls
12-waves
20-math
21-player
22-profiler
30-save-load
31-proc-gen
32-dungeon-config
33-player-manager
34-wave-manager
35-game-state
36-multiboard
99-main
```

Si l'ordre est différent, **renommez** les Script Documents!

---

## 🚨 Points Critiques

### ⚠️ OnInit DOIT être en premier (00-)
Sinon: **Crash** - les autres scripts utilisent `OnInit.map()` et `OnInit.final()`

### ⚠️ Main DOIT être en dernier (99-)
Sinon: **Erreurs** - main.lua utilise tous les autres systèmes

### ⚠️ Ordre des dépendances
- **Config** (10-12) avant **Utils** (20-22) avant **Systems** (30-36)
- Constants doit charger avant Waves
- Save-load doit charger avant Player-manager

---

## 🔍 Checklist de Vérification

Avant de tester (`F9`), vérifiez:

- [ ] **00-OnInit** existe et est en premier
- [ ] **99-main** existe et est en dernier
- [ ] Tous les **15 scripts** sont présents
- [ ] L'ordre alphabétique est correct (voir liste ci-dessus)
- [ ] Aucun caractère `%` non-échappé (crash!)
- [ ] Map sauvegardée (`Ctrl + S`)

---

## 📊 Résumé Complet

**Total: 15 Script Documents**

| Catégorie | Count | Préfixes |
|-----------|-------|----------|
| Libraries | 1 | `00-` |
| Config | 3 | `10-12` |
| Utils | 3 | `20-22` |
| Systems | 7 | `30-36` |
| Main | 1 | `99-` |

---

## 🐛 Dépannage

### Erreur: "OnInit is nil"
→ `00-OnInit` n'est pas en premier ou manquant

### Erreur: "Constants is nil"
→ `10-constants` manquant ou après un script qui l'utilise

### Erreur: "SaveLoad is nil"
→ `30-save-load` manquant ou après `33-player-manager`

### Crash au save de la map
→ Caractère `%` non-échappé quelque part (voir corrections précédentes)

### Compilation OK mais crash au runtime
→ FourCC codes invalides ou unités manquantes dans Object Editor

---

## 📂 Arborescence Complète de Référence

```
E:\Perso\War3Editor\HiveTry_Dec25\
│
├── libraries/
│   └── OnInit.lua                    → 00-OnInit
│
├── src/
│   ├── config/
│   │   ├── constants.lua             → 10-constants
│   │   ├── dungeon-walls.lua         → 11-dungeon-walls
│   │   └── waves.lua                 → 12-waves
│   │
│   ├── utils/
│   │   ├── math.lua                  → 20-math
│   │   ├── player.lua                → 21-player
│   │   └── profiler.lua              → 22-profiler
│   │
│   ├── systems/
│   │   ├── save-load.lua             → 30-save-load
│   │   ├── proc-gen.lua              → 31-proc-gen
│   │   ├── dungeon-config.lua        → 32-dungeon-config
│   │   ├── player-manager.lua        → 33-player-manager
│   │   ├── wave-manager.lua          → 34-wave-manager
│   │   ├── game-state.lua            → 35-game-state
│   │   └── multiboard.lua            → 36-multiboard
│   │
│   └── main.lua                       → 99-main
│
└── map/
    └── HiveSurvival.w3x
```

---

## 🎯 Script de Vérification (PowerShell)

Copiez-collez dans PowerShell pour vérifier que tous les fichiers existent:

```powershell
$files = @(
    "libraries\OnInit.lua",
    "src\config\constants.lua",
    "src\config\biomes.lua",
    "src\config\waves.lua",
    "src\utils\math.lua",
    "src\utils\player.lua",
    "src\utils\profiler.lua",
    "src\systems\save-load.lua",
    "src\systems\proc-gen.lua",
    "src\systems\biome-selector.lua",
    "src\systems\player-manager.lua",
    "src\systems\wave-manager.lua",
    "src\systems\game-state.lua",
    "src\systems\multiboard.lua",
    "src\main.lua"
)

$base = "E:\Perso\War3Editor\HiveTry_Dec25"
cd $base

Write-Host "Vérification des fichiers..." -ForegroundColor Yellow
$missing = @()

foreach ($file in $files) {
    if (Test-Path $file) {
        Write-Host "✓ $file" -ForegroundColor Green
    } else {
        Write-Host "✗ $file MANQUANT!" -ForegroundColor Red
        $missing += $file
    }
}

if ($missing.Count -eq 0) {
    Write-Host "`n✅ Tous les fichiers sont présents!" -ForegroundColor Green
} else {
    Write-Host "`n⚠️ $($missing.Count) fichier(s) manquant(s)" -ForegroundColor Red
}
```

---

## ✅ Prêt à Installer!

Suivez l'ordre ci-dessus et tout devrait fonctionner! 🚀
