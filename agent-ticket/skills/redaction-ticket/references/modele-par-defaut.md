# Modèle par défaut

Utilise ce modèle **seulement** si le chef de projet n'a fourni aucun exemple pour ce type de ticket et qu'il a accepté le modèle par défaut. Dès qu'il fournit des exemples, ce sont eux qui font foi.

Si tu l'utilises pendant la mise en route, recopie-le dans `style-redaction.md` avec la mention « Modèle par défaut de l'agent, accepté le JJ/MM/AAAA ». Il pourra ensuite l'adapter.

## Story

```markdown
## Contexte
- 2 à 4 puces : qui est concerné, ce qui se passe aujourd'hui, le problème et son ampleur.

## User story
En tant que <profil>, je veux <action>, afin de <bénéfice>.

## Périmètre
- 3 à 6 puces, verbes à l'infinitif : ce que le ticket livre.

## Critères d'acceptation
- Étant donné <situation>, quand <action>, alors <résultat observable>.
- (un critère par ligne : au moins un cas nominal, un cas limite et un cas d'erreur, 8 critères au plus)

## Exigences non fonctionnelles
- Accessibilité, performance, sécurité, données personnelles, mobile… (seulement celles qui s'appliquent)

## Hors périmètre
- Ce que le ticket ne fait pas, pour éviter les malentendus.

## Hypothèses et questions ouvertes
- Hypothèse : <énoncé> — si elle est fausse, alors <conséquence>.
- Question ouverte : <question> — à trancher par <personne ou équipe>.

## Dépendances
- Tickets liés, équipes, services tiers.

## Notes
- Maquette : <lien Figma>
- Documentation : <lien>
```

Règles :
- **Résumé** : une phrase de 100 caractères au plus, qui commence par un verbe à l'infinitif, sans préfixe de type.
- **Phrases** : 20 mots au plus, des puces plutôt que des paragraphes, deux ou trois mots en gras par section au plus.
- **Sections facultatives** : une section sans contenu est retirée, sauf « Critères d'acceptation ».

## Bug

```markdown
## Constat
Ce qui se passe, en une ou deux phrases.

## Étapes pour reproduire
1. …
2. …

## Résultat obtenu
…

## Résultat attendu
…

## Environnement
- Environnement : production / pré-production
- Navigateur et appareil : …
- Fréquence : systématique / intermittent
- Utilisateurs touchés : …

## Critères d'acceptation
- Étant donné <situation>, quand <action>, alors <résultat observable>.

## Pièces jointes
- Capture, journal d'erreur, lien.
```

## Tâche

```markdown
## Objectif
Pourquoi cette tâche, en une ou deux phrases.

## À faire
- [ ] …

## Terminé quand
- …
```
