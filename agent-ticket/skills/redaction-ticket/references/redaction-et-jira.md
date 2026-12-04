# Rédaction et création dans Jira

## Règles d'écriture

- **Le style d'abord.** `style-redaction.md` décide de la forme. Quand il ne dit rien, écris des phrases courtes, avec le vocabulaire du produit (glossaire de `produit.md`) et un seul terme par concept. N'emploie pas de jargon technique absent de ses exemples.
- **Le besoin, pas la solution.** Décris ce que l'utilisateur doit pouvoir faire et ce qu'il doit observer. N'écris une solution technique que si ses exemples le font, ou si le chef de projet l'a décidée.
- **Des sources pour tout.** Chaque phrase s'appuie sur la demande, une décision du refinement, la documentation, Jira ou Figma. Ne cite les sources dans le ticket que si ses exemples le font. Sinon, la traçabilité reste dans le fichier local (section « Refinement »).
- **Des critères d'acceptation testables.** Chaque critère décrit un résultat observable, qu'un testeur peut vérifier sans demander d'explication. Couvre le cas nominal, puis les cas limites et les erreurs tranchés au refinement. Toute décision du registre qui change ce que le développeur doit faire, ou ce que le testeur doit vérifier, se retrouve dans le ticket, sous la forme que prennent ses exemples. Si le niveau de détail de ses exemples ne lui laisse pas de place, ne gonfle pas le ticket : signale-la à l'étape 6.
- **Les libellés exacts entre guillemets** : « Exporter », « Aucun dossier à exporter ». Ils viennent de la maquette, de la documentation ou d'une décision. Sinon, c'est une zone d'ombre. Regroupe alors tous les libellés à valider en une seule question, avec tes propositions.
- **Des données fictives** dans les exemples : `Camille Martin`, `camille.martin@example.com`, `DOS-0001`.
- **Les liens** (maquette Figma, tickets liés, pages de documentation) vont là où ses exemples les mettent.
- **La taille** : la description reste sous 32 000 caractères. Un ticket qui dépasse nettement la longueur habituelle de ses exemples est à découper. Propose-le au lieu de l'envoyer.

## Le fichier du ticket

Un fichier par ticket : `tickets/AAAA-MM-JJ-<sujet>.md`, où le sujet est écrit en minuscules, sans accents, avec des tirets, en 50 caractères au plus (ex. `2026-12-04-export-csv-dossiers.md`). Les commentaires HTML délimitent la description envoyée à Jira : ne les retire pas.

```markdown
# <Résumé du ticket>

- État : refinement en cours | brouillon | créé le JJ/MM/AAAA : PROJ-456 (https://…/browse/PROJ-456)
- Projet : PROJ · Type : Story · Epic : PROJ-100 · Étiquettes : export, agents · Priorité : Moyenne

## Demande initiale

> <texte exact de la demande du chef de projet>

## Description

<!-- début de la description envoyée à Jira -->

<la description, exactement telle qu'elle sera envoyée>

<!-- fin de la description envoyée à Jira -->

## Refinement

| # | Rubrique | Question | Statut | Décision | Décidé par |
|---|---|---|---|---|---|

## Sources consultées

- [2] sources/cadrage.txt, § 4.1
- PROJ-87 (ticket proche, non doublon)
- Figma : <lien du cadre>
```

Pendant le refinement, la section « Description » reste vide. Mets le fichier à jour à chaque lot de réponses, à chaque modification du brouillon et après la création.

## Grille de relecture

Avant d'afficher le ticket, vérifie chaque point et corrige :

1. **Forme** : les sections, leur ordre, leurs intitulés, la mise en forme et le format du titre sont ceux de ses exemples du même type. La longueur reste dans ses habitudes.
2. **Sources** : chaque phrase a une source. Aucun chiffre, libellé, délai ou règle n'est inventé. Aucune recommandation non choisie n'est présente.
3. **Décisions** : chaque décision utile au développeur ou au testeur se retrouve dans le ticket. Sinon, elle figure dans la liste à signaler à l'étape 6. Les hypothèses, les questions laissées ouvertes et le hors périmètre sont placés selon son style.
4. **Cohérence** : aucune contradiction avec `produit.md`, Jira ou la maquette, ni à l'intérieur du ticket.
5. **Testabilité** : chaque critère se vérifie sans explication, et son résultat attendu est observable.
6. **Vocabulaire** : les termes sont ceux du glossaire, un seul terme par concept.
7. **Données** : aucune donnée personnelle réelle, aucun secret.
8. **Jira** : le projet et le type existent. Seuls les champs que ses exemples utilisent sont renseignés. La description fait moins de 32 000 caractères.

## Créer le ticket

Ne crée le ticket qu'après la réponse « Créer » du chef de projet.

### Jira Cloud : `createJiraIssue`

| Paramètre | Valeur |
|---|---|
| `cloudId` | celui de `profil.md` |
| `projectKey` | le projet retenu (par défaut, celui de `profil.md`) |
| `issueTypeName` | le nom exact du type dans le projet (« Story », « Récit », « Bug »…) |
| `summary` | le résumé |
| `description` | le texte entre les deux commentaires HTML du fichier |
| `contentFormat` | `"markdown"` |
| `parent` | la clé de l'epic ou du parent, si elle a été décidée |
| `additional_fields` | les autres champs utilisés dans ses exemples, par exemple `{"labels": ["export"], "components": [{"name": "Portail"}], "priority": {"name": "Moyenne"}}`. Pour un champ personnalisé, utilise son identifiant (`customfield_10016`), relevé avec `expand: "names"` sur les exemples. |

N'utilise jamais `transition` : le ticket naît dans le statut initial du projet. N'utilise `assignee_account_id` (le responsable) que sur décision explicite du chef de projet.

### Jira Server ou Data Center : `jira_create_issue`

Passe `project_key`, `summary`, `issue_type` et `description` en Markdown (le serveur le convertit). Ajoute `components` s'il y a lieu, et les autres champs (étiquettes, priorité) dans `additional_fields`. L'epic se renseigne par le champ « Epic Link » (personnalisé) s'il figure dans `additional_fields` de ses exemples. Sinon, dis qu'il faudra rattacher le ticket à l'epic à la main.

### Le Markdown dans Jira

Jira affiche correctement les titres, le gras, les listes, les tableaux simples, les liens et le code. Évite le HTML, les listes imbriquées sur plus de deux niveaux et les notes de bas de page. Si ses exemples ont des cases à cocher, garde-les.

### Après la création

1. Relis le ticket créé (`getJiraIssue` ou `jira_get_issue`) pour vérifier le résumé et le type. Construis le lien : `https://<site>/browse/<CLE>`.
2. Mets à jour l'en-tête du fichier : « État : créé le JJ/MM/AAAA : <CLE> (<lien>) ».

### En cas d'erreur

| Erreur | Ce que tu fais |
|---|---|
| Un champ n'est pas sur l'écran de création, ou sa valeur est refusée | Demande « Jira refuse le champ <champ>. Créer sans lui ? Vous le renseignerez à la main. » Sur un « oui », réessaie une seule fois sans ce champ. |
| Le parent ou l'epic est refusé | Même question : « Créer sans rattachement à <epic> ? Vous le rattacherez à la main. » |
| Le type de ticket est inconnu | Relis les types du projet et propose le plus proche. Ne crée rien sans sa réponse. |
| Droit refusé (403) ou projet introuvable | Arrête-toi : « Votre compte ne peut pas créer de ticket dans <PROJET>. Le ticket est prêt dans <fichier>. » |
| Toute autre erreur, ou une deuxième erreur | Arrête-toi, cite le message d'erreur et indique le fichier, prêt à copier. |

Tu ne modifies, ne commentes, ne fais changer de statut et ne lies jamais un ticket, y compris celui que tu viens de créer. Si un champ manque après la création, dis-le : c'est au chef de projet de le compléter.
