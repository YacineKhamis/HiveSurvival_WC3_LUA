# Sprint 1 : Fonctionnalités simples (Commande -zoom + Fix Multiboard)

**Durée estimée :** 2-4 heures
**Complexité :** FAIBLE
**Dépendances :** Aucune

---

## Vue d'ensemble

Ce sprint implémente deux fonctionnalités indépendantes :
1. **Commande -zoom X** : Permet aux joueurs de régler le zoom de caméra
2. **Fix Multiboard** : Corrige l'alignement et la largeur des colonnes UI

---

## Tâche 1.1 : Commande -zoom X

### Contexte technique

**API Warcraft 3 utilisée :**
```lua
-- Modifier le zoom de caméra pour un joueur
SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, distance, duration, player)
```

**Architecture actuelle :**
- Le système de commandes chat utilise des triggers WC3
- Pattern : `TriggerRegisterPlayerChatEvent(trigger, player, command, exactMatch)`
- Chaque commande a un handler appelé dans `on_chat_event()`

### Fichiers à lire en premier

1. **`src/systems/base-commands.lua`** (233 lignes)
   - Lignes clés : 191-204 (on_chat_event), 210-230 (initialization)

2. **`src/config/constants.lua`** (160 lignes)
   - Ligne 125 : `CAMERA_DISTANCE = 3300` (zoom par défaut)

### État actuel du code

**Fichier : `src/systems/base-commands.lua`**

**Lignes 191-204 : fonction on_chat_event() AVANT modification**
```lua
-- Main chat command processor
local function on_chat_event()
    local player_index = GetPlayerId(GetTriggerPlayer())
    local message = GetEventPlayerChatString()

    if message == "-base" then
        handle_base_command(player_index)
    elseif message == "-debugcon" then
        handle_debug_connectivity_command(player_index)
    elseif message == "-debugmark" then
        handle_debug_mark_command(player_index)
    elseif message == "-printlogs" then
        handle_print_logs_command(player_index)
    end
end
```

**Problème identifié :** Comparaison exacte (`message == "-base"`), pas de parsing d'arguments.

---

### Implémentation détaillée

#### Étape 1 : Ajouter le handler de zoom (APRÈS ligne 95)

**Localisation :** Insérer après `handle_print_logs_command()` (ligne 95-184), avant le commentaire `-- CHAT EVENT HANDLER` (ligne 186)

**Code complet à ajouter :**

```lua
-- Handle `-zoom X` command
local function handle_zoom_command(player_index, zoom_value)
    -- Parse zoom value
    local zoom = tonumber(zoom_value)

    -- Validation: check if zoom is a valid number
    if not zoom then
        PlayerUtils.message_player(player_index,
            "|cffff0000Erreur: -zoom nécessite un nombre|r")
        PlayerUtils.message_player(player_index,
            "|cffff0000Utilisation: -zoom [500-5000]|r")
        return
    end

    -- Clamp zoom between 500 and 5000
    local original_zoom = zoom
    zoom = math.max(500, math.min(5000, zoom))

    -- Notify if clamped
    if zoom ~= original_zoom then
        PlayerUtils.message_player(player_index,
            "|cffffff00Zoom ajusté à " .. math.floor(zoom) .. " (limites: 500-5000)|r")
    end

    -- Apply to ALL active players
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, zoom, 0.5, Player(i))
        end
    end

    -- Confirmation message to all
    PlayerUtils.message_all(
        "|cff00ff00Zoom réglé à " .. math.floor(zoom) .. " par " ..
        PlayerUtils.get_colored_name(player_index) .. "|r"
    )
end
```

**Position exacte :** Après ligne 184, avant ligne 186

---

#### Étape 2 : Modifier on_chat_event() pour parser les arguments

**Localisation :** Remplacer lignes 191-204

**Code AVANT (lignes 191-204) :**
```lua
local function on_chat_event()
    local player_index = GetPlayerId(GetTriggerPlayer())
    local message = GetEventPlayerChatString()

    if message == "-base" then
        handle_base_command(player_index)
    elseif message == "-debugcon" then
        handle_debug_connectivity_command(player_index)
    elseif message == "-debugmark" then
        handle_debug_mark_command(player_index)
    elseif message == "-printlogs" then
        handle_print_logs_command(player_index)
    end
end
```

**Code APRÈS (remplacer entièrement les lignes 191-204) :**
```lua
local function on_chat_event()
    local player_index = GetPlayerId(GetTriggerPlayer())
    local message = GetEventPlayerChatString()

    -- Parse command and arguments
    -- Pattern: "^(%S+)%s*(.*)" extracts "command args"
    -- %S+ = one or more non-space chars (the command)
    -- %s* = zero or more spaces
    -- .* = remaining characters (the arguments)
    local command, args = string.match(message, "^(%S+)%s*(.*)")

    -- Handle commands
    if command == "-base" then
        handle_base_command(player_index)
    elseif command == "-zoom" then
        handle_zoom_command(player_index, args)
    elseif command == "-debugcon" then
        handle_debug_connectivity_command(player_index)
    elseif command == "-debugmark" then
        handle_debug_mark_command(player_index)
    elseif command == "-printlogs" then
        handle_print_logs_command(player_index)
    end
end
```

**Changements clés :**
1. Ligne 194 ajoutée : parsing avec `string.match()`
2. Ligne 197 modifiée : `if command ==` au lieu de `if message ==`
3. Lignes 199-200 ajoutées : gestion de `-zoom` avec arguments

---

#### Étape 3 : Enregistrer le trigger pour -zoom

**Localisation :** Dans `BaseCommands.initialize()`, ligne 219

**Code AVANT (lignes 217-224) :**
```lua
    -- Register chat event for all active players
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-base", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-debugcon", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-debugmark", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-printlogs", true)
        end
    end
```

**Code APRÈS (remplacer lignes 217-224) :**
```lua
    -- Register chat event for all active players
    for i = 0, Constants.MAX_PLAYERS - 1 do
        if PlayerUtils.is_player_active(i) then
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-base", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-zoom", false)  -- NOUVEAU: false = prefix match
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-debugcon", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-debugmark", true)
            TriggerRegisterPlayerChatEvent(trigger, Player(i), "-printlogs", true)
        end
    end
```

**Changement clé :**
- Ligne 220 ajoutée : `TriggerRegisterPlayerChatEvent(trigger, Player(i), "-zoom", false)`
- **Note importante :** `false` = prefix match (accepte `-zoom 1500`, `-zoom abc`, etc.)

---

#### Étape 4 : Mettre à jour le message d'initialisation

**Localisation :** Ligne 229

**Code AVANT :**
```lua
    print("[BASE COMMANDS] Initialized (Commands: -base, -debugcon, -debugmark, -printlogs)")
```

**Code APRÈS :**
```lua
    print("[BASE COMMANDS] Initialized (Commands: -base, -zoom, -debugcon, -debugmark, -printlogs)")
```

---

### Checkpoints de validation

Après chaque modification, vérifier :

**✓ Checkpoint 1 :** Après ajout du handler
- [ ] Le fichier se charge sans erreur Lua
- [ ] `handle_zoom_command` existe entre lignes 185-220 environ

**✓ Checkpoint 2 :** Après modification on_chat_event()
- [ ] `string.match` est bien sur ligne 194
- [ ] Toutes les commandes utilisent `command ==` pas `message ==`

**✓ Checkpoint 3 :** Après enregistrement trigger
- [ ] `-zoom` a `false` comme 3e paramètre
- [ ] Ordre : -base, -zoom, -debugcon, -debugmark, -printlogs

**✓ Checkpoint 4 :** Test in-game (si possible)
- [ ] `-zoom 1500` → caméra se recule à 1500 units
- [ ] `-zoom abc` → message d'erreur affiché
- [ ] `-zoom 10000` → clamped à 5000, message affiché
- [ ] `-zoom 100` → clamped à 500, message affiché
- [ ] Message visible pour tous les joueurs

---

### Tests de validation finale

**Test 1 : Validation syntaxique**
```bash
# Compiler la map ou vérifier avec Lua linter si disponible
# Vérifier aucune erreur de syntaxe
```

**Test 2 : Test basique**
- Charger la map
- Tapez `-zoom 2000`
- Vérifier que la caméra se recule
- Vérifier message "Zoom réglé à 2000"

**Test 3 : Test validation**
- `-zoom abc` → erreur affichée
- `-zoom -500` → clamped à 500
- `-zoom 99999` → clamped à 5000

**Test 4 : Test multi-joueurs**
- Avec 2+ joueurs
- Un joueur tape `-zoom 1500`
- Vérifier que TOUS les joueurs voient leur caméra changer

---

## Tâche 1.2 : Fix du Multiboard

### Contexte technique

**Problème identifié :**
- Largeurs incohérentes entre header et lignes de joueurs
- Total = 0.44 (44%) → chevauchement possible
- Texte "souls" et "vies" mal alignés

**Architecture actuelle :**
- 5 colonnes : Joueur, Kills, Souls, Rank, Vies
- Pattern WC3 : `MultiboardGetItem()` → modifier → `MultiboardReleaseItem()`
- Helpers : `set_item_width()`, `set_item_value()`, `set_item_style()`

### Fichiers à lire en premier

1. **`src/systems/multiboard.lua`** (~250 lignes)
   - Lignes 98-113 : `setup_header()`
   - Lignes 116-136 : `setup_player_row()`
   - Lignes 138-157 : `setup_wave_row()`

### État actuel du code

**Fichier : `src/systems/multiboard.lua`**

**Lignes 98-113 : setup_header() AVANT modification**
```lua
-- Setup header row
function Multiboard.setup_header()
    local row = 1

    -- Column headers
    set_item_value(board, row, 1, "Joueur")
    set_item_value(board, row, 2, "Kills")
    set_item_value(board, row, 3, "Souls")
    set_item_value(board, row, 4, "Rank")
    set_item_value(board, row, 5, "Vies")

    -- Style header
    for col = 1, 5 do
        set_item_style(board, row, col, true, false)
        set_item_width(board, row, col, 0.10)  -- PROBLÈME: 0.10 pour toutes
    end
end
```

**Problème :** Largeur uniforme 0.10 dans la boucle, mais player row utilise 0.12 et 0.08

**Lignes 116-136 : setup_player_row() AVANT modification**
```lua
-- Setup player row
function Multiboard.setup_player_row(player_index, row)
    local player_name = PlayerUtils.get_colored_name(player_index)
    local stats = PlayerManager.get_stats(player_index)

    -- Name (colored)
    set_item_value(board, row, 1, player_name)
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, 0.12)  -- PROBLÈME: différent du header

    -- Stats
    set_item_value(board, row, 2, tostring(stats.kills))
    set_item_value(board, row, 3, tostring(stats.souls))
    set_item_value(board, row, 4, tostring(stats.rank))
    set_item_value(board, row, 5, tostring(stats.lives))

    -- Style
    for col = 2, 5 do
        set_item_style(board, row, col, true, false)
        set_item_width(board, row, col, 0.08)  -- PROBLÈME: différent du header
    end
end
```

**Problème :** Largeurs incohérentes avec header (0.12 vs 0.10, 0.08 vs 0.10)

---

### Implémentation détaillée

#### Étape 1 : Définir constantes de largeur

**Localisation :** Après ligne 23 (`local player_rows = {}`), avant les helpers (ligne 25)

**Code à ajouter (après ligne 23) :**

```lua
-- =============================================================================
-- COLUMN WIDTH CONFIGURATION
-- =============================================================================

-- Column widths (total = 0.50 = 50%)
local COLUMN_WIDTHS = {
    player = 0.14,   -- Nom joueur (14%)
    kills = 0.09,    -- Kills (9%)
    souls = 0.09,    -- Souls (9%)
    rank = 0.09,     -- Rank (9%)
    lives = 0.09     -- Vies (9%)
}
-- Total = 0.50 (50% de l'écran)
```

**Position exacte :** Insérer entre lignes 23 et 25

---

#### Étape 2 : Modifier setup_header() pour utiliser les constantes

**Localisation :** Remplacer lignes 98-113

**Code AVANT (lignes 98-113) :**
```lua
function Multiboard.setup_header()
    local row = 1

    -- Column headers
    set_item_value(board, row, 1, "Joueur")
    set_item_value(board, row, 2, "Kills")
    set_item_value(board, row, 3, "Souls")
    set_item_value(board, row, 4, "Rank")
    set_item_value(board, row, 5, "Vies")

    -- Style header
    for col = 1, 5 do
        set_item_style(board, row, col, true, false)
        set_item_width(board, row, col, 0.10)
    end
end
```

**Code APRÈS (remplacer entièrement lignes 98-113) :**
```lua
function Multiboard.setup_header()
    local row = 1

    -- Column 1: Joueur
    set_item_value(board, row, 1, "Joueur")
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, COLUMN_WIDTHS.player)

    -- Column 2: Kills
    set_item_value(board, row, 2, "Kills")
    set_item_style(board, row, 2, true, false)
    set_item_width(board, row, 2, COLUMN_WIDTHS.kills)

    -- Column 3: Souls
    set_item_value(board, row, 3, "Souls")
    set_item_style(board, row, 3, true, false)
    set_item_width(board, row, 3, COLUMN_WIDTHS.souls)

    -- Column 4: Rank
    set_item_value(board, row, 4, "Rank")
    set_item_style(board, row, 4, true, false)
    set_item_width(board, row, 4, COLUMN_WIDTHS.rank)

    -- Column 5: Vies
    set_item_value(board, row, 5, "Vies")
    set_item_style(board, row, 5, true, false)
    set_item_width(board, row, 5, COLUMN_WIDTHS.lives)
end
```

**Changements clés :**
- Plus de boucle générique
- Chaque colonne configurée individuellement
- Largeurs de `COLUMN_WIDTHS`
- `set_item_style` et `set_item_width` ensemble pour chaque colonne

---

#### Étape 3 : Modifier setup_player_row() pour correspondre

**Localisation :** Remplacer lignes 116-136

**Code AVANT (lignes 116-136) :**
```lua
function Multiboard.setup_player_row(player_index, row)
    local player_name = PlayerUtils.get_colored_name(player_index)
    local stats = PlayerManager.get_stats(player_index)

    -- Name (colored)
    set_item_value(board, row, 1, player_name)
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, 0.12)

    -- Stats
    set_item_value(board, row, 2, tostring(stats.kills))
    set_item_value(board, row, 3, tostring(stats.souls))
    set_item_value(board, row, 4, tostring(stats.rank))
    set_item_value(board, row, 5, tostring(stats.lives))

    -- Style
    for col = 2, 5 do
        set_item_style(board, row, col, true, false)
        set_item_width(board, row, col, 0.08)
    end
end
```

**Code APRÈS (remplacer entièrement lignes 116-136) :**
```lua
function Multiboard.setup_player_row(player_index, row)
    local player_name = PlayerUtils.get_colored_name(player_index)
    local stats = PlayerManager.get_stats(player_index)

    -- Column 1: Nom du joueur (colored)
    set_item_value(board, row, 1, player_name)
    set_item_style(board, row, 1, true, false)
    set_item_width(board, row, 1, COLUMN_WIDTHS.player)

    -- Column 2: Kills
    set_item_value(board, row, 2, tostring(stats.kills))
    set_item_style(board, row, 2, true, false)
    set_item_width(board, row, 2, COLUMN_WIDTHS.kills)

    -- Column 3: Souls
    set_item_value(board, row, 3, tostring(stats.souls))
    set_item_style(board, row, 3, true, false)
    set_item_width(board, row, 3, COLUMN_WIDTHS.souls)

    -- Column 4: Rank
    set_item_value(board, row, 4, tostring(stats.rank))
    set_item_style(board, row, 4, true, false)
    set_item_width(board, row, 4, COLUMN_WIDTHS.rank)

    -- Column 5: Vies
    set_item_value(board, row, 5, tostring(stats.lives))
    set_item_style(board, row, 5, true, false)
    set_item_width(board, row, 5, COLUMN_WIDTHS.lives)
end
```

**Changements clés :**
- Dérouler la boucle
- Chaque stat configurée individuellement
- Largeurs uniformes avec header via `COLUMN_WIDTHS`

---

### Checkpoints de validation

**✓ Checkpoint 1 :** Après ajout constantes
- [ ] `COLUMN_WIDTHS` existe après ligne 23
- [ ] Total = 0.50 (14 + 9 + 9 + 9 + 9)

**✓ Checkpoint 2 :** Après modification setup_header()
- [ ] Plus de boucle `for col = 1, 5`
- [ ] Toutes les colonnes utilisent `COLUMN_WIDTHS.xxx`
- [ ] 5 blocs de 3 lignes (value, style, width)

**✓ Checkpoint 3 :** Après modification setup_player_row()
- [ ] Plus de boucle `for col = 2, 5`
- [ ] Toutes les colonnes utilisent `COLUMN_WIDTHS.xxx`
- [ ] 5 blocs de 3 lignes identiques à header

---

### Tests de validation finale

**Test 1 : Vérification syntaxique**
- Charger la map, vérifier aucune erreur Lua

**Test 2 : Test visuel 1 joueur**
- Lancer map en solo
- Vérifier alignement colonnes :
  - "Joueur" aligné avec nom du joueur
  - "Kills" aligné avec nombre de kills
  - "Souls" aligné avec nombre de souls
  - "Rank" aligné avec rank number
  - "Vies" aligné avec nombre de vies
- Aucun overlap entre textes

**Test 3 : Test visuel multi-joueurs**
- Lancer avec 4+ joueurs
- Vérifier alignement pour chaque ligne
- Vérifier largeur totale raisonnable (~50% écran)

**Test 4 : Test dynamique**
- Jouer quelques secondes
- Tuer des ennemis (modifier kills/souls)
- Vérifier que les nombres s'affichent correctement
- Aucun débordement même avec grands nombres (999, 9999)

---

## Récapitulatif Sprint 1

### Fichiers modifiés

1. **`src/systems/base-commands.lua`**
   - Ajout : `handle_zoom_command()` (après ligne 95)
   - Modification : `on_chat_event()` (lignes 191-204)
   - Modification : `initialize()` (ligne 219-220)
   - Modification : Message d'initialisation (ligne 229)

2. **`src/systems/multiboard.lua`**
   - Ajout : `COLUMN_WIDTHS` (après ligne 23)
   - Modification : `setup_header()` (lignes 98-113)
   - Modification : `setup_player_row()` (lignes 116-136)

### Checklist finale

- [ ] Toutes les modifications syntaxiquement correctes
- [ ] Commande `-zoom 1500` fonctionne in-game
- [ ] Commande `-zoom abc` affiche erreur
- [ ] Multiboard colonnes alignées
- [ ] Aucun overlap "Souls" / "Vies"
- [ ] Tests avec 1, 4, 8 joueurs réussis
- [ ] Performance normale (pas de lag)

### Prochaines étapes

Une fois Sprint 1 validé, continuer avec :
- **Sprint 2** : Génération organique (Perlin noise)
- **Sprint 3** : Goulots d'étranglement
- **Sprint 4** : Documentation

---

**Version :** 1.0
**Date :** 2025-12-28
**Statut :** Prêt pour implémentation autonome
