# Guide d'Implémentation Autonome - Hive Survival Map

**Version :** 1.0
**Date :** 2025-12-28
**Pour :** Claude Code, Codex Code, ou tout développeur autonome

---

## Vue d'ensemble

Ce dossier contient des guides d'implémentation **complètement autonomes** pour 4 sprints de développement. Chaque guide peut être exécuté **indépendamment**, même après un `/clear` de conversation.

---

## Fichiers disponibles

### 📋 Plan général
- **[PLAN PRINCIPAL](../../../.claude/plans/misty-roaming-umbrella.md)** - Plan de développement global (créé en mode planning)

### 🚀 Guides d'implémentation (dans ce dossier `docs/`)

1. **[SPRINT_1_IMPLEMENTATION.md](SPRINT_1_IMPLEMENTATION.md)** - Commande -zoom + Fix Multiboard
   - Durée : 2-4h | Complexité : FAIBLE
   - Fonctionnalités simples et indépendantes

2. **[SPRINT_2_IMPLEMENTATION.md](SPRINT_2_IMPLEMENTATION.md)** - Génération Organique (Perlin Noise)
   - Durée : 4-6h | Complexité : MOYENNE
   - Déformation des contours de bases

3. **[SPRINT_3_IMPLEMENTATION.md](SPRINT_3_IMPLEMENTATION.md)** - Goulots d'Étranglement
   - Durée : 3-5h | Complexité : MOYENNE
   - Chokepoints aux entrées et dans les chemins

4. **[SPRINT_4_DOCUMENTATION.md](SPRINT_4_DOCUMENTATION.md)** - Documentation Interactive FR
   - Durée : 2-3h | Complexité : FAIBLE
   - Guide complet des paramètres de génération

---

## Comment utiliser ces guides

### Approche recommandée

#### Étape 1 : Choisir un sprint

Les sprints sont **indépendants**. Choisissez selon vos priorités :

```
Sprint 1 : Résultats rapides (2-4h)
  ├─ Commande -zoom (30min)
  └─ Fix Multiboard (30min)

Sprint 2 : Feature majeure (4-6h)
  ├─ Perlin noise (2h)
  └─ Déformation organique (2h)

Sprint 3 : Gameplay (3-5h)
  ├─ Chokepoints entrées (3h)
  └─ Chokepoints aléatoires (2h, optionnel)

Sprint 4 : Documentation (2-3h)
  └─ Guide Markdown complet (3h)
```

#### Étape 2 : Lire le guide complet

**IMPORTANT :** Lire le guide d'implémentation EN ENTIER avant de commencer :

1. **Section "Contexte"** - Comprendre l'architecture
2. **Section "Fichiers à lire"** - Identifier les dépendances
3. **Section "État actuel"** - Code AVANT modifications
4. **Section "Implémentation"** - Code APRÈS modifications
5. **Section "Checkpoints"** - Points de validation
6. **Section "Tests"** - Vérifications finales

#### Étape 3 : Lire les fichiers sources

Avant de modifier, **lire les fichiers mentionnés** dans "Fichiers à lire en premier" :

```bash
# Exemple pour Sprint 1 :
# 1. Lire src/systems/base-commands.lua
# 2. Lire src/config/constants.lua
# 3. Lire src/systems/multiboard.lua
```

**Pourquoi ?** Comprendre le contexte complet évite les erreurs.

#### Étape 4 : Implémenter étape par étape

Chaque guide est structuré en **étapes numérotées** :

```
Étape 1.1 : Ajouter handler
  ├─ Localisation précise (ligne X)
  ├─ Code AVANT (pour contexte)
  ├─ Code APRÈS (à copier/adapter)
  └─ Checkpoint de validation

Étape 1.2 : Modifier fonction
  └─ ...
```

**Processus :**
1. Localiser le code (numéro de ligne fourni)
2. Vérifier code AVANT correspond
3. Appliquer modification (code APRÈS)
4. Vérifier checkpoint
5. Passer à étape suivante

#### Étape 5 : Valider avec checkpoints

**Après chaque étape**, vérifier le checkpoint :

```markdown
✓ Checkpoint 1.1 : Après ajout handler
  - [ ] Le fichier se charge sans erreur Lua
  - [ ] handle_zoom_command existe entre lignes 185-220
```

**Si checkpoint échoue :** Revenir à l'étape, relire, corriger.

#### Étape 6 : Tests finaux

**Après toutes les étapes**, exécuter les tests de validation :

```markdown
Test 1 : Syntaxe
Test 2 : Fonctionnel basique
Test 3 : Edge cases
Test 4 : Multi-joueurs (si applicable)
```

---

## Structure d'un guide d'implémentation

Chaque guide contient :

### 📚 Sections théoriques

1. **Vue d'ensemble** - Objectif du sprint
2. **Contexte technique** - Architecture, APIs utilisées
3. **Fichiers à lire** - Dépendances et prérequis

### 🔧 Sections pratiques

4. **État actuel du code** - Code AVANT (avec numéros de lignes)
5. **Implémentation détaillée** - Code APRÈS (étape par étape)
6. **Checkpoints** - Validation après chaque étape
7. **Tests** - Validation finale complète

### 🆘 Sections support

8. **Dépannage** - Problèmes courants et solutions
9. **Récapitulatif** - Checklist finale
10. **Prochaines étapes** - Sprints suivants

---

## Caractéristiques des guides

### ✅ Autonomie complète

- **Aucune dépendance sur conversation** - Tout le contexte est inclus
- **Code complet fourni** - Pas de "..." ou d'ellipses
- **Numéros de lignes exacts** - Localisation précise
- **Code AVANT/APRÈS** - Facilite comparaison et vérification

### ✅ Vérifications intégrées

- **Checkpoints** - Validation après chaque modification
- **Tests détaillés** - Procédures step-by-step
- **Critères de succès** - Attentes claires

### ✅ Support complet

- **Dépannage** - Problèmes courants documentés
- **Troubleshooting** - Solutions prêtes à l'emploi
- **Exemples** - Cas concrets et valeurs de test

---

## Workflow recommandé pour Claude Code

### Scénario : Nouvelle session, conversation vide

```bash
# Étape 1 : Identifier le sprint à faire
# Lire README_IMPLEMENTATION.md (ce fichier)

# Étape 2 : Ouvrir le guide du sprint choisi
# Exemple : SPRINT_1_IMPLEMENTATION.md

# Étape 3 : Lire "Fichiers à lire en premier"
Read src/systems/base-commands.lua
Read src/config/constants.lua
# ... etc

# Étape 4 : Implémenter étape par étape
# Suivre Étape 1.1, 1.2, etc.
# Vérifier chaque checkpoint

# Étape 5 : Tests finaux
# Exécuter tous les tests de validation

# Étape 6 : Passer au sprint suivant (optionnel)
```

---

## Exemples d'utilisation

### Exemple 1 : Sprint 1 (commande -zoom)

```
1. Ouvrir SPRINT_1_IMPLEMENTATION.md
2. Lire section "Tâche 1.1 : Commande -zoom X"
3. Lire src/systems/base-commands.lua
4. Suivre Étape 1 : Ajouter handler (après ligne 95)
5. Checkpoint : Vérifier fonction existe
6. Suivre Étape 2 : Modifier on_chat_event()
7. Checkpoint : Vérifier parsing fonctionne
8. Suivre Étape 3 : Enregistrer trigger
9. Checkpoint : Vérifier trigger enregistré
10. Tests : -zoom 1500, -zoom abc, etc.
11. ✓ Tâche 1.1 terminée
12. Passer à Tâche 1.2 : Fix Multiboard
```

### Exemple 2 : Sprint 2 (Perlin noise)

```
1. Ouvrir SPRINT_2_IMPLEMENTATION.md
2. Lire "Partie 1 : Implémentation Perlin Noise"
3. Lire src/utils/math.lua (comprendre structure)
4. Étape 1.1 : Ajouter perlin_noise_2d() AVANT ligne 241
5. Checkpoint : Tester syntaxe
6. Étape 1.2 : Ajouter perlin_octaves()
7. Checkpoint : Test avec valeur temporaire
8. Passer à "Partie 2 : Déformation organique"
9. Lire src/systems/proc-gen-rooms.lua
10. Étape 2.1 : Ajouter config ORGANIC
11. Checkpoint : Constantes définies
12. ... etc
```

---

## Points d'attention critiques

### ⚠️ Numéros de lignes

**Les numéros de lignes sont indicatifs.**

Si le code a été modifié entre-temps :
1. Chercher le **contexte** (commentaire, nom de fonction)
2. Utiliser **code AVANT** pour localiser précisément
3. Adapter selon structure actuelle

**Exemple :**
```markdown
Guide dit : "Ligne 95"
Mais ligne 95 actuelle ≠ code AVANT
→ Chercher handle_print_logs_command()
→ Insérer APRÈS cette fonction
```

### ⚠️ Dépendances entre modifications

**Dans un même sprint**, les étapes sont **séquentielles** :

```
Étape 1.1 → Étape 1.2 → Étape 1.3
  ↓           ↓           ↓
  OK?        OK?         OK?
```

**Ne pas sauter d'étapes** - chaque étape dépend de la précédente.

### ⚠️ Tests critiques

Certains tests sont **CRITIQUES** et doivent absolument passer :

**Sprint 2 (Organic) :**
```markdown
Test 3 : Connectivité (CRITIQUE)
  - BFS validation MUST PASS
  - Si échec → bases isolées → problème majeur
```

**Sprint 3 (Chokepoints) :**
```markdown
Test 4 : Connectivité
  - CRITICAL - Vérifier BFS
  - Si échec → chokepoints trop étroits
```

---

## Gestion des erreurs

### Erreur de syntaxe Lua

**Symptôme :** Map ne charge pas, erreur au lancement

**Debug :**
1. Vérifier dernière modification
2. Comparer avec code AVANT du guide
3. Vérifier accolades, virgules, end
4. Utiliser linter Lua si disponible

### Comportement inattendu

**Symptôme :** Code charge mais ne fonctionne pas

**Debug :**
1. Revenir au checkpoint précédent
2. Vérifier code correspond EXACTEMENT au guide
3. Ajouter prints debug temporaires
4. Consulter section "Dépannage" du guide

### Bases isolées (Sprint 2, 3)

**Symptôme :** Message "X bases are isolated"

**Solution immédiate :**
```lua
-- Dans proc-gen-rooms.lua
local ORGANIC_MIN_CENTER_RADIUS = 5  -- Augmenter

-- Ou dans proc-gen-corridors.lua
local CHOKEPOINT_WIDTH = 3  -- Augmenter
```

---

## Checklist avant de commencer

Avant de démarrer un sprint :

- [ ] Guide lu EN ENTIER
- [ ] Fichiers sources lus (section "Fichiers à lire")
- [ ] Backup de la map créé (au cas où)
- [ ] Éditeur de texte ou IDE prêt
- [ ] Warcraft 3 World Editor accessible (pour tests)
- [ ] Temps disponible estimé (durée du sprint)

---

## Checklist après implémentation

Après avoir terminé un sprint :

- [ ] Tous les checkpoints passés
- [ ] Tous les tests de validation effectués
- [ ] Aucune erreur Lua au chargement
- [ ] Comportement in-game vérifié
- [ ] Code commenté si nécessaire
- [ ] Commit git créé (si versionné)

---

## Prochaines étapes

Après avoir complété les 4 sprints :

### Intégration finale

1. **Tester l'ensemble** - Tous les sprints combinés
2. **Performance** - Vérifier temps génération < 5s
3. **Gameplay** - Session de test complète
4. **Polish** - Ajustements finaux selon feedback

### Extensions possibles

- Chokepoints aléatoires (Sprint 3, Partie 2)
- Presets additionnels (configurations custom)
- Nouvelles formes de rooms (L, T, Cross)
- Système de seeds (reproductibilité)

---

## Support

### En cas de blocage

1. **Relire le guide** - Section concernée
2. **Consulter Dépannage** - Problèmes courants
3. **Vérifier checkpoints** - Revenir en arrière si nécessaire
4. **Comparer avec code AVANT** - S'assurer de la base correcte

### Ressources additionnelles

- **Plan principal** : `.claude/plans/misty-roaming-umbrella.md`
- **Code source** : `src/systems/proc-gen*.lua`
- **Configuration** : `src/config/constants.lua`

---

## Contribution

Si vous améliorez ces guides :

1. Documenter les changements
2. Mettre à jour les numéros de lignes si nécessaire
3. Ajouter des checkpoints supplémentaires
4. Enrichir la section Dépannage

---

## Conclusion

Ces guides ont été conçus pour une **exécution autonome complète**. Chaque information nécessaire est incluse, du contexte technique aux tests finaux.

**Philosophie :** "Un développeur avec seulement ces guides devrait pouvoir implémenter les 4 sprints sans aucune autre ressource."

Bonne implémentation ! 🚀

---

**Version :** 1.0
**Date :** 2025-12-28
**Auteur :** Claude Code (Sonnet 4.5)
**Statut :** Production ready
