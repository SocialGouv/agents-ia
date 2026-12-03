# Modèle du commentaire Jira

## Règles de rédaction

- **Markdown simple** : titres, listes, tableaux, gras, `code`. Pas de HTML. Le texte doit se lire tel quel dans le harness et pouvoir être copié dans Jira.
- **Factuel** : décris ce qui s'affiche, pas sa cause supposée. Cite les textes affichés entre « » ou en `code`.
- **Phrases courtes**, dates au format JJ/MM/AAAA, heures au format HH:MM.
- **Aucune mention @** : elle notifierait des personnes. N'en ajoute que si l'utilisateur le demande.
- **Aucun secret, aucune donnée personnelle réelle** : pas de mot de passe, de jeton, ni d'e-mail réel.
- **Longueur** : un commentaire Jira est limité à environ 32 000 caractères. Si tu approches cette limite, résume chaque cas ✅ en une ligne et ne détaille que les autres.

## Modèle

Remplace les valeurs entre chevrons. Supprime les rubriques vides.

```markdown
## 🧪 Compte rendu de recette fonctionnelle — <CLE>

**Environnement :** pré-production — `<URL de base>` (version <x.y.z> si elle s'affiche)
**Date :** <JJ/MM/AAAA> à <HH:MM> · **Navigateur :** <Chrome NNN> · **Passe :** <1>
**Exécution :** agent de recette (IA)

### Synthèse

| Cas | Intitulé | Résultat |
|---|---|---|
| CT-01 | <titre> | ✅ Conforme |
| CT-02 | <titre> | ❌ Non conforme |
| CT-03 | <titre> | ⚠️ Bloqué |

**Bilan : <Recette validée | Recette non validée | Recette incomplète>** — <n> conforme(s) · <n> non conforme(s) · <n> bloqué(s) · <n> à vérifier · <n> non exécuté(s)

### Détail par cas de test

#### ✅ CT-01 — <titre>
_Source : <description § « Scénarios de test »>_
- **Préconditions :** <compte de test « gestionnaire », page d'accueil>
- **Étapes :**
  1. <action> → ✅ <ce qui a été observé>
  2. <action> → ✅ <ce qui a été observé>
- **Preuve :** `CT-01-2-tableau-de-bord.png`

#### ❌ CT-02 — <titre>
_Source : <…>_
- **Étapes :**
  1. <action> → ✅ <observé>
  2. <action> → ❌
- **Attendu :** <texte exact du ticket>
- **Observé :** <ce qui s'affiche réellement, texte exact>
- **Reproductibilité :** reproduit 2/2
- **Observations techniques :** `POST /api/inscription` → 500 ; console : `TypeError: …`
- **Preuve :** `CT-02-2-erreur.png`

#### ⚠️ CT-03 — <titre>
- **Étape bloquante :** <n> — <action>
- **Raison :** <le compte de test n'a pas le rôle « administrateur »>
- **Pour débloquer :** <fournir un compte administrateur de pré-production>

#### 🔍 CT-04 — <titre>
- **Observé :** <ce que l'agent a pu constater>
- **À vérifier par une personne :** <conformité à la maquette, contenu de l'e-mail reçu…>

### Remarques
- **Interprétations de l'agent :** <CT-05, étape 2 : « valider » compris comme un clic sur « Enregistrer »>
- **Étapes déduites par l'agent :** <CT-06, construit à partir du critère d'acceptation n° 3>
- **Cas non couverts par le ticket (suggestions, non exécutés) :** <saisie d'un e-mail déjà utilisé>
- **Captures d'écran :** conservées en local (`recettes/<CLE>/`), à joindre au ticket si besoin.
```
