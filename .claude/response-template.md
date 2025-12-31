# Template de Réponse Claude Code

**📋 Utiliser ce template pour TOUTES les réponses contenant des modifications de code**

---

## Structure de réponse recommandée

```markdown
## [Titre de la modification/feature]

### Contexte
[Brève explication de ce qui va être modifié et pourquoi]

### Modifications

#### Fichier 1: [nom du fichier]

**Localisation:** [chemin complet]
**Module World Editor:** [NN-nom]

[Explication des changements]

**Code modifié:**
```lua
[code avec commentaires si nécessaire]
```

#### Fichier 2: [nom du fichier]

[même structure]

### Tests recommandés

1. [Étape de test 1]
2. [Étape de test 2]
3. [Vérifications dans console WC3]

### Paramètres ajustables

Si applicable, lister les nouveaux paramètres que l'utilisateur peut tweaker:

```lua
local PARAM_NAME = valeur  -- Description de l'effet
```

---

## 📂 Fichiers modifiés

### Fichiers à copier dans World Editor (dans l'ordre):

1. **[chemin/fichier.lua]** → Module `[NN-nom]`
   - Modifications: [description concise]
   - Lignes: [numéros si pertinent]
   - Priorité: [HAUTE/MOYENNE/BASSE]

2. **[chemin/fichier.lua]** → Module `[NN-nom]`
   - Modifications: [description concise]
   - Lignes: [numéros si pertinent]
   - Priorité: [HAUTE/MOYENNE/BASSE]

### Fichiers de documentation créés/modifiés (optionnel):

- **[chemin/fichier.md]** - [description]

### Fichiers de configuration (optionnel):

- **[chemin/fichier.lua]** → Module `[NN-nom]`
   - Modifications: [description]

---

## ⚠️ Points d'attention

[Si applicable, lister les points critiques à vérifier]

- ⚠️ [Point critique 1]
- ⚠️ [Point critique 2]

---

## 🧪 Procédure de test

1. Copier les fichiers dans World Editor
2. [Étapes spécifiques de test]
3. Vérifier dans console: `[TAG] [message attendu]`
4. [Autres vérifications]

---

## 📊 Impact attendu

[Description de l'impact de cette modification sur le gameplay/génération/etc.]

**Avant:** [état avant]
**Après:** [état après]

---
```

---

## ✅ Checklist pré-réponse

Avant d'envoyer une réponse avec du code, vérifier:

### Code Quality
- [ ] Aucun caractère `%` dans les strings (utiliser "pct")
- [ ] Conventions de nommage respectées (snake_case locales, PascalCase namespaces)
- [ ] Print statements avec tags appropriés: `[MATH]`, `[PROCGEN]`, etc.
- [ ] Commentaires en français pour clarté
- [ ] Pas de code mort ou variables inutilisées

### Documentation
- [ ] Section "Fichiers modifiés" présente et complète
- [ ] Ordre des fichiers respecte les dépendances
- [ ] Numéros de lignes fournis si modifications ciblées
- [ ] Description claire des modifications

### Contexte
- [ ] Explication du "pourquoi" avant le "comment"
- [ ] Références aux sprints/docs si applicable
- [ ] Paramètres ajustables identifiés
- [ ] Tests recommandés fournis

### Workflow
- [ ] Fichiers listés avec leur nom de module World Editor (NN-nom)
- [ ] Ordre de copie spécifié
- [ ] Aucune référence à des build tools (tout est manuel)

---

## 🎨 Exemples de tags pour print()

```lua
print("[CONSTANTS] Loaded successfully")
print("[MATH] Perlin noise test: " .. value)
print("[PROCGEN] Generating " .. count .. " bases")
print("[BSP] Tree depth: " .. depth)
print("[ROOMS] Organic deformation enabled")
print("[CORRIDORS] Creating chokepoint at progress " .. progress)
print("[SAVELOAD] Player data loaded for " .. player_name)
print("[WAVES] Starting wave " .. wave_num)
print("[DEBUG] Variable x = " .. x)
```

**Format:** `[TAG_MAJUSCULE] Message descriptif`

---

## 📝 Exemples de descriptions de modifications

**✅ BON:**
```markdown
1. **src/utils/math.lua** → Module `20-math`
   - Modifications: Ajout fonction perlin_noise_2d avec interpolation cosinus
   - Lignes: 240-280
   - Priorité: HAUTE (requis pour Sprint 2)
```

**❌ MAUVAIS:**
```markdown
1. math.lua
   - Changements
```

---

## 🔍 Quand utiliser ce template

**TOUJOURS utiliser pour:**
- Nouvelles features
- Modifications de systèmes existants
- Ajout de paramètres
- Refactoring
- Bug fixes

**OPTIONNEL pour:**
- Réponses informatives sans code
- Questions de clarification
- Références à la documentation

---

## 💡 Tips pour réponses efficaces

1. **Être concis mais complet:** Expliquer le nécessaire sans noyer dans les détails
2. **Prioriser les fichiers:** Indiquer lesquels sont critiques vs optionnels
3. **Fournir du contexte:** Pourquoi cette modification, quel problème elle résout
4. **Anticiper les questions:** Si un choix peut sembler étrange, l'expliquer
5. **Faciliter le copy-paste:** Format de code propre, indentation correcte

---

## 📚 Ressources connexes

- [.claude/instructions.md](.claude/instructions.md) - Instructions principales
- [CLAUDE_CODE_GUIDE.md](../CLAUDE_CODE_GUIDE.md) - Guide exhaustif
- [PROJECT_CONTEXT.md](../PROJECT_CONTEXT.md) - Contexte rapide

---

**Ce template garantit la cohérence et la qualité des réponses Claude Code**
