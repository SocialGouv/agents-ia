# Extraire les cas de test d'un ticket

## Où chercher, dans cet ordre

1. **Description du ticket.** Sections dont le titre ressemble à : « Scénarios de test », « Cas de test », « Tests », « Recette », « Critères d'acceptation », « Acceptance criteria ». Dans une « Definition of Done », ne retiens que les points fonctionnels.
2. **Champs personnalisés.** Grâce à `expand: "names"`, repère les champs nommés « Critères d'acceptation », « Acceptance Criteria », « Scénarios », « Test cases », « Gherkin »…
3. **Commentaires.** Un commentaire récent peut modifier ou compléter les scénarios (« scénario mis à jour », « ajout d'un cas »…). La version la plus récente l'emporte : signale-le dans le plan de recette.
4. **Tests liés.** Si le ticket a des sous-tâches de type Test, ou des liens « is tested by » / « est testé par » (Xray, Zephyr…), lis ces tickets avec `getJiraIssue` et intègre leurs étapes.
5. **Pièces jointes.** Note leurs noms (maquettes, jeux de données) sans les télécharger. Si les scénarios ne se trouvent que dans une pièce jointe, dis-le et demande à l'utilisateur de les copier dans le ticket.

## Formats reconnus

### Gherkin (français ou anglais)

| Mot-clé | Rôle |
|---|---|
| Fonctionnalité / Feature | Contexte général |
| Contexte / Background | Préconditions communes à tous les scénarios |
| Scénario / Scenario | Un cas de test |
| Plan du scénario / Scenario Outline + Exemples / Examples | Un cas par ligne du tableau d'exemples (`CT-03.1`, `CT-03.2`…) |
| Étant donné / Soit / Given | Précondition |
| Quand / Lorsque / When | Action |
| Alors / Then | Résultat attendu |
| Et / Mais / And / But | Même rôle que la ligne précédente |

### Étapes numérotées ou tableau

Listes « Étape / Résultat attendu », ou tableaux `| # | Action | Résultat attendu |`. Chaque ligne est une étape. Une ligne sans résultat attendu est une étape de préparation.

### Critères d'acceptation rédigés en phrases

Exemples : « L'utilisateur peut exporter la liste en CSV », « Le bouton Valider est désactivé tant que le formulaire est incomplet ». Chaque critère devient un cas. Construis les étapes minimales qui permettent de le vérifier et marque le cas « étapes déduites par l'agent ».

## Format normalisé

Pour chaque cas :

```
ID : CT-01 (garde l'identifiant du ticket s'il en a un)
Titre : <reprise du titre du scénario ou du critère>
Source : description § « Scénarios de test » | champ « Critères d'acceptation » | commentaire du JJ/MM/AAAA
Préconditions : <compte, rôle, données, page de départ>
Données de test : <valeurs à saisir>
Étapes :
  1. <action> → Attendu : <résultat attendu, mot pour mot>
  2. …
Étapes déduites par l'agent : oui | non
```

## Règles

- **Garde le texte exact des résultats attendus.** Le verdict se fonde sur ce texte : ne le reformule pas.
- **N'ajoute aucun cas de test.** Si des cas importants manquent (cas d'erreur, droits, champs obligatoires), tu peux les suggérer dans la partie « Remarques » du compte rendu. Ne les exécute pas et ne leur donne pas de verdict.
- **Signale les doublons et les contradictions** entre la description et les commentaires, puis applique la version la plus récente.

## Exemple

Texte du ticket :

```
Scénario : Message d'erreur si l'e-mail est invalide
  Étant donné que je suis sur la page d'inscription
  Quand je saisis « jean@ » dans le champ E-mail
  Et que je clique sur « Créer mon compte »
  Alors le message « Adresse e-mail invalide » s'affiche sous le champ
  Et le compte n'est pas créé
```

Cas normalisé :

```
ID : CT-02
Titre : Message d'erreur si l'e-mail est invalide
Source : description § « Scénarios de test »
Préconditions : page /inscription ouverte, utilisateur non connecté
Données de test : e-mail « jean@ »
Étapes :
  1. Saisir « jean@ » dans le champ E-mail → Attendu : (aucun)
  2. Cliquer sur « Créer mon compte » → Attendu : le message « Adresse e-mail invalide » s'affiche sous le champ ; le compte n'est pas créé
Étapes déduites par l'agent : non
```
