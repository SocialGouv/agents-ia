# Mise en route

La mise en route a lieu une seule fois par dossier de travail. Elle recueille et enregistre trois éléments, plus un quatrième facultatif :

- A. le site et le projet Jira ;
- B. un ou plusieurs tickets d'exemple ;
- C. la documentation du produit ;
- D. un fichier Figma de référence (facultatif).

## Principes

- **Ne demande que ce qui manque.** Avant chaque question, vérifie si l'élément a déjà été fourni. Il peut se trouver dans la demande en cours, plus haut dans la conversation, ou dans `tickets/contexte/` (exemples ou documents déposés à la main). Il peut aussi être cité dans un fichier d'instructions du dossier : `AGENTS.md`, `CLAUDE.md` ou `README.md` (projet Jira, lien de documentation…). Si tu le trouves, dis ce que tu as trouvé et demande seulement une confirmation.
- **Une étape à la fois**, dans cet ordre : A.1 (le site), B (les exemples), A.2 et A.3 (le projet et ses types, déduits des exemples), C, puis D. Mets `profil.md` à jour après chaque étape. Si la session s'arrête, la mise en route reprendra là où elle en était.
- **Un refus vaut réponse.** Note « non fourni (refusé le JJ/MM/AAAA) » et ne repose pas la question, sauf en mode contexte.
- **Dis pourquoi tu demandes**, en une phrase.
- **Préviens des autorisations.** Selon l'outil, lire une page web ou lancer une commande déclenche une demande d'autorisation. Dis-le avant la première : c'est normal, et le chef de projet peut accepter pour toute la session.
- **Dossier versionné.** Si le dossier de travail contient un dossier `.git`, demande avant toute écriture : « Ce dossier est un dépôt git. J'ajoute `tickets/` au fichier `.gitignore`, pour ne pas publier vos documents par erreur ? » Recommande « oui ». Sur un « non », n'y touche plus.

Message d'accueil :

> Avant d'écrire votre premier ticket, j'ai besoin de deux choses, à fournir une seule fois. D'abord des tickets d'exemple, pour écrire exactement comme vous. Ensuite la documentation de votre produit, pour ne rien inventer. Je vérifierai aussi votre projet Jira, et je vous demanderai si vous avez un fichier Figma de référence. Tout est enregistré dans `tickets/contexte/` : je ne vous le redemanderai pas.

## A. Jira

1. **Site.** Avec Jira Cloud, appelle `getAccessibleAtlassianResources`. S'il n'y a qu'un site, retiens-le. S'il y en a plusieurs, demande lequel en les listant. Avec Jira Server ou Data Center, il n'y a rien à faire : l'URL est configurée dans le serveur MCP.
2. **Projet.** Déduis le projet par défaut des clés des exemples (étape B), puis fais-le confirmer. Sans exemple venu de Jira, demande la clé du projet. Si la liste des projets visibles est courte (10 au plus), propose-la.
3. **Types de ticket.** Lis les types du projet (`getJiraProjectIssueTypesMetadata`). Avec Server ou Data Center, relève-les dans les exemples et dans les tickets récents du projet (`jira_search`). Ils serviront à proposer le type et à vérifier les champs. Note leurs noms exacts : « Story » peut s'appeler « Récit » ou « User Story ».

## B. Tickets d'exemple

Question :

> **Vos tickets d'exemple.** Donnez-moi 1 à 3 tickets que vous trouvez bien écrits, idéalement un par type que vous rédigez (une story, un bug…). J'imiterai leur forme : titre, sections, ton, niveau de détail, champs renseignés. Le plus simple est de me donner leurs clés ou leurs liens Jira (ex. `PROJ-123`). Vous pouvez aussi coller leur texte ici ou déposer des fichiers dans `tickets/contexte/exemples/`.

Comment lire chaque forme :
- **Clé ou lien Jira** : appelle `getJiraIssue` avec `fields: ["*all"]`, `expand: "names"` et `responseContentFormat: "markdown"`. Avec Server ou Data Center, appelle `jira_get_issue` avec `fields: "*all"`. `expand: "names"` donne le nom lisible des champs personnalisés.
- **Mise en forme riche** : le Markdown ne restitue pas les panneaux colorés, les couleurs de texte ni certaines macros. Si la description semble en avoir perdu (blocs vides, texte isolé), relis le ticket une fois avec `responseContentFormat: "adf"`. Note ces éléments dans `style-redaction.md`, à la rubrique « Mise en forme ». Préviens le chef de projet : le ticket sera créé en Markdown, sans ces éléments.
- **Texte collé** : prends-le tel quel.
- **Fichier déposé** : lis-le. S'il n'est pas en texte (Word, PDF), applique [lecture-sources.md](lecture-sources.md).

Enregistre chaque exemple dans `exemples/<CLE>.md`, ou `exemples/exemple-<n>.md` sans clé, avec ce modèle :

```markdown
# <CLE> — <résumé>

- Type : Story
- Epic ou parent : PROJ-100 « Espace usager »
- Étiquettes : front, usager
- Composants : Portail
- Priorité : Moyenne
- Autres champs renseignés : Story points (customfield_10016) = 3 ; Équipe = Alpha

## Description (recopiée telle quelle)

<la description, sans aucune reformulation>
```

Ne garde dans « Autres champs renseignés » que les champs non vides qui disent quelque chose de sa façon de remplir un ticket. Écarte les champs techniques (rang, dates, historique). Si l'exemple contient des données personnelles réelles, remplace-les par `[nom]`, `[e-mail]`, etc.

**Pas d'exemple ?** Propose trois options :
1. **Les choisir ensemble dans Jira** (recommandé) : cherche ses 10 derniers tickets avec `project = <PROJET> AND reporter = currentUser() ORDER BY created DESC`, liste-les (clé, type, résumé) et demande-lui d'en choisir.
2. **Utiliser le modèle par défaut de l'agent** ([modele-par-defaut.md](modele-par-defaut.md)), à adapter plus tard.
3. **Modèle par défaut pour ce ticket, exemples plus tard** : la mise en route reste incomplète, et les exemples seront redemandés au ticket suivant.

### Analyser le style

Compare les exemples et écris `style-redaction.md` avec le modèle ci-dessous. Décris ce que tu observes, pas ce que tu préférerais. Si deux exemples du même type diffèrent, prends ce qu'ils ont en commun et note l'écart.

```markdown
# Style de rédaction

> Déduit des exemples PROJ-123 (Story) et PROJ-140 (Bug). Validé par le chef de projet le JJ/MM/AAAA.
> Ce fichier fait foi pour la forme des tickets. Vous pouvez le modifier.

## Commun à tous les types
- **Langue et ton** : impersonnel, verbes à l'infinitif, phrases courtes…
- **Titre (résumé)** : forme (ex. « [Module] Verbe + objet »), longueur habituelle, préfixes.
- **Mise en forme** : niveau des titres de section, gras, emojis, puces, tableaux, cases à cocher, liens.
- **Longueur habituelle** : environ N caractères, N sections.
- **Champs Jira toujours renseignés** : … ; **jamais renseignés** : …
- **Ce qui n'apparaît jamais** : (ex. pas de solution technique, pas de maquette intégrée…)

## Story
Sections, dans l'ordre, avec leur intitulé exact :
1. `## Contexte` : 2 ou 3 phrases sur la situation actuelle.
2. …
- **Critères d'acceptation** : format (Gherkin « Étant donné… quand… alors… », liste à cocher, tableau), nombre habituel, niveau de détail.
- **Questions ouvertes et hypothèses** : où et comment il les écrit (ou « jamais vu dans les exemples »).
- **Exemple de référence** : `exemples/PROJ-123.md`.

## Bug
…

## Types sans exemple
- Tâche : pas d'exemple. Le moment venu, demander s'il faut s'inspirer de la story ou du modèle par défaut.
```

Puis montre-lui ce que tu as retenu, en 5 à 8 puces, et demande :

> Voici ce que j'ai retenu de votre façon d'écrire. Est-ce juste ?
> 1. **Oui** (recommandé si rien ne vous choque)
> 2. **À corriger** : dites-moi quoi

## C. Documentation du produit

Question :

> **La documentation de votre produit.** Elle me sert à ne rien inventer : utilisateurs, parcours, écrans, règles de gestion, vocabulaire. Elle peut prendre plusieurs formes, et vous pouvez en donner plusieurs :
> 1. un **lien vers la documentation fonctionnelle** (Confluence, site de documentation, wiki…) ;
> 2. un **lien vers le dépôt GitHub ou GitLab** du produit ;
> 3. des **documents** (Word, PDF, PowerPoint, Markdown…) : déposez-les dans `tickets/contexte/sources/` ou donnez leur chemin ;
> 4. un **texte collé ici** (présentation du produit, glossaire, règles de gestion).

S'il hésite, cite des exemples concrets : un document de cadrage, une spécification fonctionnelle générale, le guide utilisateur, le README du dépôt, la page d'accueil du produit en production.

Avant de lui proposer de déposer des fichiers, crée le dossier `tickets/contexte/sources/` en y écrivant un court `LISEZ-MOI.txt` (« Déposez ici les documents de votre produit : Word, PDF, Markdown… »). Ton outil d'écriture crée les dossiers : pas besoin du terminal. Donne-lui ensuite le chemin **complet** du dossier, pour qu'il le retrouve dans son explorateur de fichiers. Pour un document Word, dis-lui qu'il peut aussi l'enregistrer directement en « Texte brut (.txt) » dans ce dossier (voir [lecture-sources.md](lecture-sources.md)).

Lis chaque source comme l'explique [lecture-sources.md](lecture-sources.md). Note son état dans `profil.md` :
- **lue** ;
- **partiellement lue**, avec la raison (ex. « 12 pages sur 40, les autres sont listées dans "Où chercher quoi" ») ;
- **illisible**, avec la raison et ce que tu as proposé (ex. « page protégée, export PDF demandé »).

Écris ensuite `produit.md` avec le modèle ci-dessous. C'est une synthèse, pas une copie : entre 3 000 et 10 000 caractères, avec un renvoi aux sources pour le détail. Mets entre crochets le numéro de la source de chaque affirmation, par exemple `[2]`. Si aucune source ne parle d'une rubrique, écris « Non documenté », sans rien deviner.

```markdown
# <Nom du produit>

> Synthèse établie le JJ/MM/AAAA à partir des sources listées en bas. Chaque affirmation renvoie à sa source entre crochets.
> « Non documenté » : aucune source ne le dit. À demander au chef de projet le moment venu.

## En bref
Ce que fait le produit, pour qui, en 2 ou 3 phrases. [1]

## Utilisateurs et profils
- **<Profil>** : qui c'est, ce qu'il peut faire. [1]

## Parcours et écrans
- **<Parcours ou écran>** : description courte. [2]

## Règles de gestion connues
- <Règle>. [1, § 3.2]

## Glossaire
| Terme | Définition | Source |
|---|---|---|

## Intégrations et données
Systèmes externes, API, données échangées. [3]

## Contraintes transverses
Accessibilité (RGAA…), sécurité, données personnelles, performance, navigateurs, mobile. [1]

## Où chercher quoi
| Sujet | Source | Emplacement (section, page, fichier) |
|---|---|---|

## Sources
| # | Source | Forme | État | Lue le |
|---|---|---|---|---|
```

Montre-lui ensuite un résumé en 5 lignes, et demande :

> Ai-je bien compris votre produit ? Manque-t-il quelque chose d'important (un profil, un parcours, une règle) ?

Corrige `produit.md` d'après sa réponse, en notant « chef de projet, JJ/MM/AAAA » comme source.

**Pas de documentation ?** Ne bloque pas. Propose-lui de décrire le produit en quelques lignes (à quoi il sert, pour qui, les grands écrans) et enregistre ce texte comme source. Sinon, note « non fourni ». Pendant le refinement, tu poseras alors davantage de questions.

## D. Figma (facultatif)

> Avez-vous un fichier Figma de référence pour ce produit (maquettes, design system) ? Il me servira à retrouver les écrans et leurs libellés exacts. Sinon, vous me donnerez le lien de la maquette ticket par ticket.

Si un lien est donné, appelle `get_metadata` sur le fichier pour lister ses pages et ses cadres principaux, sans tout lire. Note-les dans la rubrique « Parcours et écrans » de `produit.md` et ajoute le lien à `profil.md`.

## Fin de la mise en route

Mets `profil.md` à jour (« Mise en route : terminée le JJ/MM/AAAA »), puis dis :

> C'est enregistré. Vous pourrez revoir ce contexte à tout moment avec `/ticket-contexte` (ou `/redaction-ticket contexte`).

Reprends alors la demande initiale, s'il y en avait une.

## Modèle de `profil.md`

```markdown
# Profil de l'agent ticket

- Mise en route : terminée le JJ/MM/AAAA (ou : en cours, reste à fournir : …)
- Dernière mise à jour : JJ/MM/AAAA

## Jira
- Site : <nom ou URL> (cloudId : <…>)   ← Jira Cloud seulement
- Projet par défaut : PROJ (<nom du projet>)
- Types de ticket du projet : Story, Bug, Tâche, Epic
- Types rédigés par le chef de projet : Story, Bug

## Tickets d'exemple
| Fichier | Type | Origine | Ajouté le |
|---|---|---|---|
| exemples/PROJ-123.md | Story | Jira | 04/12/2026 |

## Documentation produit
| # | Source | Forme | État | Lue le |
|---|---|---|---|---|
| 1 | https://exemple.atlassian.net/wiki/spaces/PROD/pages/123 | Confluence | lue (8 pages) | 04/12/2026 |
| 2 | sources/cadrage.docx → sources/cadrage.txt | Word | lue (texte extrait) | 04/12/2026 |
| 3 | https://github.com/organisation/produit | GitHub | partiellement lue : README et docs/ | 04/12/2026 |

## Figma
- Fichier de référence : <lien>, ou « non fourni (refusé le JJ/MM/AAAA) »

## Éléments refusés ou à fournir
- …
```

## En mode contexte

- **Ajouter un exemple** : étape B pour ce seul ticket, puis mets à jour `style-redaction.md` si le nouvel exemple change quelque chose. Montre la différence et fais-la valider.
- **Ajouter ou relire une source** : étape C pour cette seule source, puis mets à jour `produit.md` et montre ce qui a changé. Pour un dépôt déjà cloné, propose `git -C <dossier> pull`.
- **Changer de projet Jira** : étape A.
- **Tout reprendre** : demande confirmation. Renomme alors `tickets/contexte/` en `tickets/contexte-AAAA-MM-JJ/`, sans rien supprimer, puis refais la mise en route.
