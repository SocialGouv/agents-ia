# Refinement

Le refinement, c'est la séance où les développeurs posent leurs questions avant d'estimer un ticket. Tu la mènes à leur place, avec le chef de projet. Tu as un objectif : quand il se termine, un développeur peut réaliser le ticket et un testeur peut le vérifier sans revenir vers le chef de projet.

## Le registre des zones d'ombre

Dès l'étape 3, ouvre le fichier du ticket `tickets/AAAA-MM-JJ-<sujet>.md`, au format de [redaction-et-jira.md](redaction-et-jira.md), et tiens-y le registre. Une ligne par zone d'ombre :

| # | Rubrique | Question | Statut | Décision | Décidé par |
|---|---|---|---|---|---|
| Z1 | Découpage | Un ticket ou deux ? | tranchée | Un seul ticket (Story) | chef de projet |
| Z2 | Données | Format de l'export ? | tranchée | CSV, séparateur point-virgule | documentation [2, § 4.1] |
| Z3 | Erreurs | Export de plus de 10 000 lignes ? | hypothèse | Limite à 10 000 lignes, message d'avertissement | chef de projet (hypothèse validée) |
| Z4 | Droits | Les agents en lecture seule peuvent-ils exporter ? | à poser | | |

Il y a cinq statuts :
- **à poser** : pas encore de réponse ;
- **tranchée** : une décision du chef de projet, ou un fait trouvé dans une source ;
- **hypothèse** : le chef de projet ne sait pas, et il a accepté une hypothèse explicite ;
- **laissée ouverte** : le chef de projet ne sait pas, et il a choisi de laisser la question ouverte dans le ticket ;
- **hors périmètre** : le chef de projet a choisi de ne pas traiter ce point dans ce ticket.

Une zone d'ombre réglée par une source n'est pas une question. Note-la directement comme « tranchée », avec la source et la section, et cite-la dans le récapitulatif. Elle n'est réglée qu'après lecture du passage d'origine : `produit.md` seul ne suffit pas, c'est ton résumé. Si deux sources se contredisent, rien n'est réglé : c'est une question.

## La grille : ce qu'un développeur demanderait

Passe chaque rubrique en revue et demande-toi : « Est-ce que je le sais, avec une source ? » Toutes les rubriques ne concernent pas tous les tickets. Garde celles qui comptent pour ce besoin et celles qu'exigent ses exemples. Par exemple, si ses stories ont une section « Exigences non fonctionnelles », la rubrique 11 doit être couverte.

1. **Découpage et type** : un ticket ou plusieurs ? Story, bug, tâche ? Quelle epic de rattachement ?
2. **Objectif et valeur** : quel problème le ticket résout, pour qui, comment on saura que c'est réussi.
3. **Utilisateurs et droits** : quels profils sont concernés, qui voit et qui agit, que se passe-t-il pour un profil sans droit.
4. **Périmètre** : ce qui est inclus et ce qui est exclu ; quels écrans et quels canaux (web, mobile, back-office, e-mail).
5. **Parcours nominal** : point d'entrée, étapes, résultat final.
6. **Règles de gestion** : calculs, conditions, statuts et transitions, délais, unicité, ordre de tri, valeurs par défaut.
7. **Données** : champs, formats, caractère obligatoire, longueurs, valeurs possibles, origine des données, historique, reprise de l'existant.
8. **Cas limites et erreurs** : liste vide, doublon, gros volume, valeur hors bornes, service tiers indisponible, double clic, session expirée, retour arrière.
9. **Libellés et messages** : textes exacts des boutons, des titres, des messages de confirmation et d'erreur, des e-mails. S'ils sont dans la maquette, reprends-les tels quels. Sinon, d'où viennent-ils (documentation), ou faut-il les rédiger ? Un écart entre la maquette et la demande est aussi une question, dans les deux sens : un élément visible que la demande ne mentionne pas, ou une demande que la maquette ne montre pas.
10. **Existant et impacts** : comportement actuel ; ce qui change pour les données, les écrans et les exports existants ; les autres équipes concernées.
11. **Exigences non fonctionnelles** : accessibilité (RGAA…), performance, sécurité, données personnelles (durée de conservation, minimisation), traces, navigateurs et mobile.
12. **Dépendances** : API, autre équipe, ticket préalable, mise en production coordonnée, activation progressive.
13. **Recette** : comment vérifier, avec quels jeux de données, sur quel environnement.
14. **Pour un bug seulement** : étapes pour reproduire, résultat attendu et résultat obtenu, environnement, fréquence, gravité, capture.

Ajoute au registre toute **contradiction** entre deux sources, par exemple entre la demande et la documentation, ou entre la maquette et Jira. Cite les deux sources dans la question.

## Le format d'une question

Chaque question comporte :
- **ce que tu sais**, en une ou deux lignes, avec la source ;
- **la question**, fermée si possible ;
- **2 à 4 options**, la recommandée en premier et marquée « (recommandé) », avec sa justification en une phrase ;
- toujours la possibilité de répondre autre chose.

Avec un outil de question à choix (`AskUserQuestion`, `question`…), respecte ses limites : en général 4 questions par appel, 2 à 4 options par question et un intitulé court. L'outil ajoute souvent lui-même le choix « Autre ».

Sans outil de question, écris les questions en texte :

```
**Question 2 sur 4 · Dossiers clôturés**
D'après la documentation [2, § 3.2], un dossier clôturé n'est plus modifiable. La demande ne dit pas s'il doit apparaître dans l'export.
- **A. Les inclure, avec leur statut (recommandé)** : l'export sert au bilan annuel, qui compte aussi les dossiers clos.
- **B. Les exclure**
- **C. Laisser l'utilisateur choisir avec un filtre** : plus souple, mais cela élargit le ticket.
```

Après le lot, ajoute : « Répondez par exemple "1A, 2B, 3C", ou avec vos mots. »

## D'où vient ta recommandation

Fonde-la, dans cet ordre de préférence, sur :
1. la documentation ou le comportement existant (cohérence) ;
2. un ticket Jira similaire ;
3. la maquette ;
4. les bonnes pratiques (accessibilité, ergonomie, sécurité, protection des données) ;
5. l'option la plus simple à livrer et à tester.

Dis sur quoi tu la fondes. Une recommandation n'est pas un fait : elle n'entre dans le ticket que si le chef de projet la choisit.

## Quand le chef de projet ne sait pas

Propose ces trois issues, la plus adaptée en premier :
- **Question ouverte** : elle figure dans le ticket, avec la personne qui tranchera si elle est connue ;
- **Hypothèse** : ta recommandation entre dans le ticket comme hypothèse (« Hypothèse : … — si elle est fausse, alors … ») ;
- **Hors périmètre** : le point n'est pas traité dans ce ticket. Propose de le noter pour un ticket ultérieur.

Une question ouverte qui bloque la réalisation (règle de gestion centrale, droit d'accès) doit être signalée comme bloquante. Recommande alors de garder le ticket en brouillon.

## Combien de questions

Il n'y a pas de quota : pose toutes les questions nécessaires, et aucune question inutile. Une story courante en demande de 3 à 10. Au-delà de 12, le ticket est probablement trop gros : propose un découpage. Ne pose pas de question dont la réponse est dans une source, ni de question de forme.

Si plusieurs points se déduisent de la documentation sans y être écrits mot pour mot, regroupe-les en une seule question de confirmation, par exemple : « D'après la documentation, je pars sur X, Y et Z. D'accord ? » Ces points ne sont acquis qu'après sa réponse.

## Le récapitulatif

Quand plus aucune zone n'est « à poser », affiche :

```
**Décisions retenues**
| # | Sujet | Décision | Origine |
|---|---|---|---|
| Z1 | Découpage | Un seul ticket (Story) | chef de projet |
| Z2 | Format | CSV, séparateur point-virgule | documentation [2, § 4.1] |
| Z3 | Volume | Limite à 10 000 lignes, avec avertissement | hypothèse validée |
| Z4 | Droits | Question laissée ouverte : à trancher par l'équipe métier | laissée ouverte |
```

Si toutes les décisions viennent de lui, écris « Je rédige le ticket. » et passe à l'étape 4. Si certaines viennent des sources (documentation, Jira, Figma), il ne les a pas encore vues : demande « Je rédige avec ces décisions ? », avec deux réponses possibles : « Oui » ou « Corriger Z2… ». Le chef de projet validera ensuite le ticket entier à l'étape 6.
