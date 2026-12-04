# Agent de rédaction de tickets Jira

On lui décrit un besoin avec ses mots, par exemple `/ticket permettre l'export CSV de la liste des dossiers`. L'agent :

1. fait connaissance avec votre produit, une seule fois : il enregistre vos tickets d'exemple, la documentation du produit et votre projet Jira ;
2. reformule votre besoin en quelques lignes, propose un type de ticket (story, bug, tâche…), puis **vous demande le lien de la maquette Figma** ;
3. cherche lui-même les réponses dans la documentation, dans Jira (tickets proches, doublons) et dans la maquette : libellés exacts, états, annotations des designers ;
4. mène un refinement, comme en séance avec les développeurs : chaque zone d'ombre devient une question, avec des options et sa recommandation. **C'est vous qui tranchez** ;
5. rédige le ticket dans votre style, celui de vos tickets d'exemple, sans rien inventer ;
6. vous montre le ticket en entier : vous le validez, le faites modifier ou le gardez en brouillon ;
7. **crée le ticket dans Jira seulement après votre accord.** Il ne modifie jamais un ticket existant.

Pour un premier essai sur un nouvel ordinateur, suivez la démarche pas à pas de [TESTER.md](TESTER.md).

## Fonctionnement sur plusieurs harness

L'agent tient en trois couches, dont deux ne dépendent d'aucun harness :

| Couche | Contenu | Portabilité |
|---|---|---|
| **Skill** `skills/redaction-ticket/` | Toute la procédure (mise en route, refinement, rédaction, création), les règles et les modèles de fichiers | Standard ouvert Agent Skills (`SKILL.md`), lu par OpenCode, Claude Code et d'autres outils |
| **Serveurs MCP** | Jira (MCP Atlassian pour Jira Cloud, `mcp-atlassian` pour Jira Server ou Data Center) et Figma, en lecture | Protocole standard, configuré dans chaque harness |
| **Adaptateurs** `opencode/` | Agent `ticket` avec ses permissions (une variante pour OpenCode 1, une pour OpenCode 2), commandes `/ticket` et `/ticket-contexte` | Quelques lignes par harness |

Pour améliorer la procédure, ne modifiez que le skill : tous les harness en profitent. Si vous modifiez les permissions de l'agent OpenCode, reportez le changement dans ses deux variantes.

```
agent-ticket/
├── skills/redaction-ticket/
│   ├── SKILL.md                     procédure complète et règles non négociables
│   └── references/
│       ├── mise-en-route.md         premier lancement : Jira, exemples, documentation, Figma
│       ├── refinement.md            registre des zones d'ombre, grille de questions, format des questions
│       ├── redaction-et-jira.md     règles d'écriture, fichier du ticket, relecture, création dans Jira
│       ├── lecture-sources.md       lire Confluence, un dépôt GitHub, un Word, un PDF, une maquette Figma…
│       └── modele-par-defaut.md     modèle de ticket utilisé faute d'exemple, si vous l'acceptez
├── opencode/
│   ├── agents/ticket.md             agent « ticket », syntaxe OpenCode 1.x
│   ├── v2/agents/ticket.md          agent « ticket », syntaxe OpenCode 2.x
│   └── commands/
│       ├── ticket.md                commande /ticket
│       └── ticket-contexte.md       commande /ticket-contexte
├── install.sh                       installation (macOS, Linux)
├── install.ps1                      installation (Windows, PowerShell)
├── README.md                        ce document
└── TESTER.md                        démarche pour un premier essai
```

## Prérequis

- **Un serveur MCP Jira, installé et connecté** dans votre harness :
  - pour Jira Cloud (adresse en `atlassian.net`), le MCP Atlassian. Si vous ne l'avez pas encore, le script d'installation le propose ;
  - pour Jira Server ou Data Center (hébergé chez vous), le serveur libre `mcp-atlassian` (voir [Jira Server ou Data Center](#jira-server-ou-data-center)).
- **Un compte Jira** qui peut lire les tickets de votre projet et en créer.
- **Un serveur MCP Figma, installé et connecté** : le serveur officiel, distant ou celui de l'application de bureau. Il est facultatif au quotidien : sans lui, l'agent vous demande une capture ou une description quand une maquette devient nécessaire. Le script d'installation ne le configure pas.
- **Un harness** connecté à un modèle d'IA : OpenCode (1.x ou 2.x), Claude Code, ou un autre outil compatible Agent Skills.
- **Pour vos documents Word**, rien à installer. Vous pouvez les enregistrer vous-même en texte, ou laisser l'agent en extraire le texte : avec PowerShell sous Windows, `textutil` sous macOS, `unzip` et `perl` sous Linux. Facultatifs : `pdftotext` pour les PDF, `git` pour cloner un dépôt.

## Installation

Téléchargez le dépôt : [agents-ia-main.zip](https://github.com/SocialGouv/agents-ia/archive/refs/heads/main.zip) (ou, sur la page https://github.com/SocialGouv/agents-ia, bouton « Code » puis « Download ZIP »). Décompressez-le, puis ouvrez un terminal dans le dossier `agents-ia-main/agent-ticket`.

### OpenCode

Repérez d'abord le nom de vos serveurs MCP Jira et Figma :

```shell
opencode mcp list
```

Lancez ensuite l'installation, en remplaçant `jira` par le nom de votre serveur Jira.

macOS ou Linux :

```bash
./install.sh opencode --jira jira
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Jira jira
```

`-ExecutionPolicy Bypass` autorise ce script pour cette seule commande, sans changer les réglages de l'ordinateur. Sous macOS ou Linux, si `./install.sh` est refusé (« Permission denied »), tapez `bash install.sh` à la place.

Le script copie le skill `redaction-ticket`, l'agent `ticket` et les commandes `/ticket` et `/ticket-contexte` dans le dossier de configuration d'OpenCode : celui qu'indique `opencode debug paths` (ligne `config`), ou `~/.config/opencode/` si OpenCode ne répond pas. Il règle les garde-fous de l'agent sur vos serveurs Jira et Figma. Il ne modifie jamais un fichier de configuration existant.

Les options, à ajouter après la cible :

| macOS ou Linux | Windows | Effet |
|---|---|---|
| `--jira NOM` | `-Jira NOM` | Votre serveur MCP Jira s'appelle `NOM`. Le script n'en propose pas d'autre et règle sur lui les garde-fous Jira de l'agent. |
| `--figma NOM` | `-Figma NOM` | Votre serveur MCP Figma ne s'appelle pas `figma`. L'accès en lecture seule s'applique à ce serveur. |
| `--sans-mcp` | `-SansMcp` | Installe l'agent seul, sans proposer de serveur MCP. Ajoutez `--jira` et `--figma` si vos serveurs ne s'appellent pas `atlassian` et `figma`. |
| `--project DOSSIER` ou `--projet DOSSIER` | `-Projet DOSSIER` ou `-Project DOSSIER` | Installe dans ce projet (`DOSSIER/.opencode/`) plutôt qu'en global. |
| `--opencode 1` ou `--opencode 2` | `-OpenCode 1` ou `-OpenCode 2` | Impose la variante de l'agent au lieu de la version détectée. |
| `--config DOSSIER` | `-Config DOSSIER` | Impose le dossier de configuration d'OpenCode. |
| `--desinstaller` | `-Desinstaller` | Retire ce que le script a installé (voir [Désinstaller](#désinstaller)). |

Mettez un nom qui contient des espaces entre guillemets : `--figma "Figma Desktop"`. Comme OpenCode, le script remplace dans les noms d'outils tout caractère autre qu'une lettre, un chiffre, `-` ou `_` par `_`.

**Vous n'avez pas encore de serveur Jira Cloud ?** Lancez le script sans `--jira`. S'il ne trouve aucun fichier de configuration, il crée `opencode.json` avec le serveur MCP Atlassian, nommé `atlassian`. Sinon, il ne touche pas à votre fichier et affiche le bloc à ajouter dans sa section `"mcp"` (ou `"mcp"` > `"servers"` si votre fichier l'utilise). Connectez-vous ensuite à Atlassian :

```shell
opencode mcp auth atlassian
```

**OpenCode 1 et OpenCode 2.** Les deux versions n'écrivent pas les permissions d'un agent de la même façon : une table `permission` pour OpenCode 1, une liste `permissions` pour OpenCode 2. L'agent existe donc en deux variantes. Le script installe celle qui correspond à la version détectée par `opencode --version`. Si OpenCode est introuvable, il installe la variante OpenCode 1 et vous le signale. Après une mise à jour majeure d'OpenCode, relancez l'installation.

**Redémarrez OpenCode** s'il était ouvert : il ne charge l'agent, les commandes et sa configuration qu'au démarrage.

### Claude Code

Repérez le nom de vos serveurs MCP dans Claude Code avec `claude mcp list`, puis lancez l'installation.

macOS ou Linux :

```bash
./install.sh claude --jira jira
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 claude -Jira jira
```

Le script copie le skill dans `~/.claude/skills/redaction-ticket/` (ou dans `<projet>/.claude/skills/` avec `--project`). Avec `--jira` et `--figma`, il règle sur vos serveurs la liste des outils que le skill utilise sans vous demander d'autorisation.

Sans `--jira`, il affiche la commande qui ajoute le MCP Atlassian, à lancer s'il n'est pas déjà configuré :

```shell
claude mcp add --scope user --transport http atlassian https://mcp.atlassian.com/v2/mcp
```

Avec `--project`, il crée plutôt un fichier `.mcp.json` dans le projet, s'il n'en existe pas. Dans Claude Code, tapez ensuite `/mcp` pour vous connecter à Atlassian.

La cible `all` installe l'agent pour OpenCode et pour Claude Code en une fois, avec les mêmes options. Si vos serveurs ne portent pas le même nom dans les deux harness, installez-les séparément.

### Autres harness

Pour Codex, Cursor, GitHub Copilot, Gemini CLI ou un autre outil compatible avec le standard Agent Skills, utilisez la cible `agents`.

macOS ou Linux :

```bash
./install.sh agents --jira jira
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 agents -Jira jira
```

Le script copie le skill dans le dossier partagé `~/.agents/skills/redaction-ticket/` (ou `<projet>/.agents/skills/` avec `--project`). Sans `--jira` ni `--sans-mcp`, il affiche aussi le serveur MCP Atlassian à déclarer dans votre harness. Si votre outil lit les skills dans un autre dossier, copiez-y `skills/redaction-ticket/`.

L'appel dépend du harness. Le plus simple est de le demander en langage naturel : « Applique le skill redaction-ticket à cette demande : … ». Votre harness propose peut-être aussi une commande pour appeler un skill.

Un harness sans skills peut aussi servir : donnez-lui le contenu de `SKILL.md` comme instructions (prompt système, `AGENTS.md`…), avec le dossier `references/` à côté.

Dans ces harness, les garde-fous ne sont que des consignes (voir [Garde-fous](#garde-fous)).

### Jira Server ou Data Center

Le MCP Atlassian sert Jira Cloud. Pour un Jira hébergé chez vous, utilisez le serveur libre `mcp-atlassian`, configuré selon sa documentation, ou demandez-le à l'équipe qui gère vos outils. Il s'authentifie avec un jeton d'accès personnel, renseigné dans sa configuration : l'agent ne vous le demandera jamais.

Installez ensuite l'agent avec le nom donné à ce serveur.

macOS ou Linux :

```bash
./install.sh opencode --jira mcp-atlassian
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Jira mcp-atlassian
```

Le skill connaît les outils de ce serveur (`jira_get_issue`, `jira_create_issue`…), et l'agent OpenCode leur applique les mêmes garde-fous. Deux différences avec Jira Cloud :

- il n'y a pas de site à choisir : l'adresse de Jira est dans la configuration du serveur ;
- l'agent ne rattache le ticket à une epic que si vos tickets d'exemple utilisent le champ « Epic Link ». Sinon, il vous dit de le rattacher à la main.

## Préparer votre dossier de travail

L'agent range tout ce qu'il enregistre dans le dossier où vous lancez le harness. Prévoyez **un dossier par produit** : si vous gérez deux produits, créez deux dossiers.

Créez le dossier, puis **lancez le harness depuis ce dossier**.

macOS ou Linux :

```bash
mkdir -p ~/mon-produit && cd ~/mon-produit && opencode
```

Windows :

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\mon-produit"; Set-Location "$HOME\mon-produit"; opencode
```

Avec Claude Code, tapez `claude` au lieu de `opencode`. Avec l'application de bureau d'OpenCode, ouvrez-y le dossier du produit.

L'agent y crée un dossier `tickets/`. Si vous lancez le harness ailleurs, il ne trouve pas votre contexte et vous le dit : « Je ne trouve pas de contexte dans ce dossier. Soit c'est votre première utilisation ici, soit l'outil (OpenCode, Claude Code…) n'a pas été lancé depuis le dossier de votre produit. »

**Dossier suivi par git.** Si le dossier de travail est un dépôt git, l'agent vous propose, avant toute écriture, d'ajouter `tickets/` au fichier `.gitignore`. Il le recommande, pour ne pas publier vos documents par erreur. Si vous refusez, il n'y touche plus.

**Astuce.** Si le dossier contient un fichier `AGENTS.md`, `CLAUDE.md` ou `README.md` qui cite votre projet Jira ou le lien de votre documentation, l'agent s'en sert pendant la mise en route : il vous demande seulement de confirmer.

## Premier lancement : la mise en route

Au premier `/ticket` dans un dossier, l'agent ne trouve pas de contexte. Il propose alors une mise en route, qui n'a lieu qu'une fois par dossier. Il commence par ce message :

> Avant d'écrire votre premier ticket, j'ai besoin de deux choses, à fournir une seule fois. D'abord des tickets d'exemple, pour écrire exactement comme vous. Ensuite la documentation de votre produit, pour ne rien inventer. Je vérifierai aussi votre projet Jira, et je vous demanderai si vous avez un fichier Figma de référence. Tout est enregistré dans `tickets/contexte/` : je ne vous le redemanderai pas.

### Ce qu'il faut préparer

- **1 à 3 tickets que vous trouvez bien écrits**, idéalement un par type que vous rédigez (une story, un bug…). L'agent imite leur forme : titre, sections, ton, niveau de détail, champs renseignés. Le plus simple est de donner leurs clés ou leurs liens Jira (ex. `PROJ-123`). Vous pouvez aussi coller leur texte, ou déposer des fichiers dans `tickets/contexte/exemples/`.
- **La documentation du produit**, sous une ou plusieurs formes :
  - un lien vers la documentation fonctionnelle (Confluence, site de documentation, wiki…) ;
  - un lien vers le dépôt GitHub ou GitLab du produit ;
  - des documents Word, PDF, PowerPoint ou Markdown, à déposer dans `tickets/contexte/sources/`, ou dont vous donnez le chemin ;
  - un texte collé dans la conversation : présentation du produit, glossaire, règles de gestion.

  Par exemple : un document de cadrage, une spécification fonctionnelle générale, le guide utilisateur, le README du dépôt, la page d'accueil du produit en production.
- **Un fichier Figma de référence** (facultatif) : maquettes ou design system. Sinon, vous donnerez le lien de la maquette ticket par ticket.

Vous pouvez déposer vos documents et vos exemples dans ces dossiers avant le premier lancement. L'agent les trouve et vous demande seulement de confirmer. Sinon, il crée lui-même `tickets/contexte/sources/`, avec un court `LISEZ-MOI.txt`, et vous donne le chemin complet du dossier pour que vous le retrouviez dans votre explorateur de fichiers.

**Documents Word.** L'agent ne lit pas directement un fichier Word : son texte doit d'abord être extrait. Il vous propose deux moyens :

- **vous l'enregistrez vous-même en texte**, le moyen le plus sûr, qui marche même sur un poste verrouillé. Dans Word : « Fichier > Enregistrer sous », type « Texte brut (*.txt) », codage « Unicode (UTF-8) », dans `tickets/contexte/sources/` ;
- **il l'extrait avec une commande**, que vous validez. Il le recommande quand il y a peu de documents. Si la commande échoue, par exemple sur un poste administré, il ne cherche pas de contournement : il vous propose le premier moyen.

### Comment elle se déroule

L'agent avance une étape à la fois et dit pourquoi il demande chaque chose. Avant la première demande d'autorisation de votre harness (lire une page web, lancer une commande), il vous prévient : c'est normal, et vous pouvez accepter pour toute la session.

1. **Site Jira.** Si votre compte voit plusieurs sites Jira Cloud, il vous demande lequel.
2. **Tickets d'exemple.** Il lit vos exemples, en déduit votre style, puis vous le résume en 5 à 8 points. Vous répondez « Oui » ou vous corrigez. Vous n'avez pas d'exemple ? Il propose de les choisir avec vous parmi vos 10 derniers tickets (recommandé), d'utiliser son modèle par défaut, ou d'utiliser ce modèle pour ce ticket seulement : les exemples vous seront alors redemandés au ticket suivant.
3. **Projet Jira.** Il déduit le projet par défaut des clés de vos exemples et vous le fait confirmer. Il relève les types de ticket du projet.
4. **Documentation.** Il lit chaque source, en écrit une synthèse, puis vous la résume en 5 lignes et vous demande s'il manque un profil, un parcours ou une règle. Sans documentation, il vous propose de décrire le produit en quelques lignes. Il posera alors davantage de questions pendant le refinement.
5. **Figma**, si vous en avez un.

À la fin, il annonce : « C'est enregistré. » Puis il reprend votre demande initiale, sans vous la redemander.

### Ce qui est enregistré

Tout va dans `tickets/contexte/` : le projet Jira, vos exemples recopiés tels quels, le style déduit, la synthèse du produit et le texte extrait de vos documents. **L'agent ne vous redemande plus ces éléments.** Un refus est noté, et la question n'est plus posée, sauf si vous revoyez le contexte. Si la session s'arrête au milieu, la mise en route reprend là où elle en était.

## Utilisation

| | OpenCode | Claude Code |
|---|---|---|
| Écrire un ticket | `/ticket <votre demande>` | `/redaction-ticket <votre demande>` |
| Voir ou compléter le contexte | `/ticket-contexte [précision]` | `/redaction-ticket contexte [précision]` |

### Écrire un ticket

L'agent affiche une ligne au début de chaque étape, par exemple « **3. Refinement** ».

1. **Comprendre la demande.** Il reformule votre besoin en 2 à 4 lignes : qui, quoi, pourquoi, dans quelle partie du produit. Il propose un type de ticket. Si la demande est trop grosse pour un seul ticket, le découpage sera la première question du refinement.
   Il vous demande ensuite **le lien de la maquette Figma**. C'est sa première question à chaque ticket, sauf si votre demande contenait déjà un lien. Vous pouvez répondre par un ou plusieurs liens de cadres. Vous pouvez aussi lui demander de chercher l'écran dans votre fichier de référence : il vous proposera des candidats. Enfin, vous pouvez répondre que la maquette n'est pas prête, ou qu'il n'y en a pas : les libellés deviendront alors des questions. Pour un bug, il demande plutôt une capture.
2. **Investiguer.** Il cherche les réponses dans la documentation, dans Jira (tickets proches, epic) et dans la maquette Figma. Dans la maquette, il relève les libellés exacts, les champs, les états, les messages et les annotations des designers. Un élément visible que votre demande ne mentionne pas, ou l'inverse, devient une question. Un fait tiré de la documentation n'est acquis qu'après lecture du passage d'origine. S'il repère un doublon probable, il vous le signale avant toute question. S'il trouve deux sources qui se contredisent, il ne tranche pas : il vous pose la question.
3. **Refinement.** Il pose ses questions par lots de 4 au plus, les plus structurantes d'abord : découpage, périmètre et règles de gestion avant les libellés. Chaque question rappelle ce qu'il sait, avec la source, et propose 2 à 4 options. La première est sa recommandation, justifiée en une phrase. Selon le harness, les questions s'affichent en texte ou sous forme de choix à cliquer. Après chaque lot, il affiche où il en est, par exemple « Réglées : 5 · À poser : 3 ». Le détail est dans le fichier du ticket. Quand tout est tranché, il affiche le tableau des décisions retenues. Si certaines viennent des sources et non de vous, il vous demande d'abord : « Je rédige avec ces décisions ? ».
4. **Rédiger et relire.** Il écrit le ticket dans votre style, puis le relit avec une grille : rien sans source, chaque décision utile présente, la forme de vos exemples. Si vos exemples ne montrent jamais où placer les questions ouvertes et les hypothèses, il vous le demande et retient votre réponse.
5. **Faire valider.** Il affiche le ticket en entier, puis les champs Jira dans un tableau, et demande : « Que fait-on de ce ticket ? ». Vous choisissez **Créer**, **Modifier** (dites-lui quoi) ou **Garder en brouillon**. Si des décisions ne trouvent pas leur place au niveau de détail de vos exemples, il vous le signale et vous demande s'il faut les ajouter.
6. **Créer dans Jira**, seulement après « Créer ». Il termine par un message court : ✅ et le lien du ticket créé, ou 📝 et le chemin du brouillon, puis ce qui reste à faire à la main.

Dans OpenCode, vous pouvez aussi choisir l'agent `ticket` parmi les agents principaux et lui écrire directement votre demande.

Un échange de refinement ressemble à ceci :

> **Vous :** `/ticket les usagers doivent pouvoir annuler un rendez-vous depuis leur espace`
>
> **Agent :** **1. Comprendre la demande**
> Un usager connecté veut annuler lui-même un rendez-vous, depuis son espace, sans appeler le service. Je propose une Story.
>
> **3. Refinement**
>
> **Question 1 sur 3 · Délai d'annulation**
> D'après la documentation [1, § 2.4], un rendez-vous peut être déplacé jusqu'à 48 heures avant. Rien n'est dit sur l'annulation. Jusqu'à quand l'usager peut-il annuler ?
> - **A. Jusqu'à 48 heures avant (recommandé)** : c'est déjà la règle du déplacement, les usagers la connaissent.
> - **B. Jusqu'à la veille du rendez-vous**
> - **C. Sans limite** : le créneau risque de rester vide.
>
> *(questions 2 et 3)*
>
> Répondez par exemple "1A, 2B, 3C", ou avec vos mots.
>
> **Vous :** 1B, le service préfère récupérer les créneaux même tard. 2A. Pour la 3, je ne sais pas.
>
> **Agent :** C'est noté : annulation possible jusqu'à la veille. Pour la question 3, je vous propose trois issues :
> - **Question ouverte** dans le ticket, à trancher par le service ;
> - **Hypothèse** : ma recommandation entre dans le ticket comme hypothèse ;
> - **Hors périmètre** : le point est noté pour un ticket ultérieur.
>
> Réglées : 2 · À poser : 1

Ici, le chef de projet n'a pas suivi la recommandation de la question 1 : c'est son choix qui entre dans le ticket.

### Revoir le contexte

`/ticket-contexte` (ou `/redaction-ticket contexte`) résume ce que l'agent sait : projet Jira, exemples enregistrés, sources et leur état, date de dernière mise à jour. Il vous demande ensuite ce que vous voulez faire : ajouter un exemple, ajouter ou relire une source, revoir le style, changer de projet Jira ou tout reprendre.

Vous pouvez aussi préciser directement : `/ticket-contexte ajouter l'exemple PROJ-42`, ou `/ticket-contexte la doc a changé`. L'agent fait la mise à jour et vous montre ce qui a changé.

« Tout reprendre » demande votre confirmation. L'ancien contexte n'est pas supprimé : il est renommé `tickets/contexte-AAAA-MM-JJ/`.

### Reprendre un ticket commencé

Si vous relancez une demande sur le même sujet qu'un ticket commencé il y a moins de 7 jours, et dont le refinement n'est pas terminé, l'agent propose de le reprendre.

## Le dossier tickets/

```
tickets/
├── contexte/                  ce que l'agent sait du produit et de votre style
│   ├── profil.md              état de la mise en route, site et projet Jira, liste des sources
│   ├── style-redaction.md     votre style, déduit de vos exemples
│   ├── produit.md             synthèse de la documentation produit, avec renvoi aux sources
│   ├── exemples/              un fichier par ticket d'exemple, recopié tel quel
│   ├── sources/               documents que vous avez déposés, et leur texte extrait
│   └── outils/                petits scripts d'extraction de texte, écrits au besoin
└── AAAA-MM-JJ-<sujet>.md      un fichier par ticket
```

Le nom d'un fichier de ticket commence par sa date, suivie du sujet en minuscules, sans accents, par exemple `2026-12-04-export-csv-dossiers.md`. Chaque fichier de ticket contient, dans l'ordre : son état (refinement en cours, brouillon, ou créé avec sa clé et son lien), les champs Jira, votre demande initiale, la description, le registre du refinement (chaque question, sa décision et qui l'a prise) et les sources consultées.

**Ces fichiers sont à vous.** Vous pouvez les lire et les modifier à la main, par exemple pour corriger `style-redaction.md` ou compléter `produit.md`. **Si vous les avez modifiés, votre version fait foi.** Dans le fichier d'un ticket, gardez les deux commentaires `<!-- début… -->` et `<!-- fin… -->` : ils délimitent la description envoyée à Jira.

L'agent ne supprime jamais un fichier de `tickets/` sans votre accord.

## Bien formuler sa demande

- **Écrivez avec vos mots**, comme à un collègue. Une phrase suffit : l'agent posera les questions qui manquent.
- **Dites qui, quoi et pourquoi** si vous le savez : chaque information donnée est une question en moins.
- **Joignez ce que vous avez** : le lien de la maquette Figma, la clé de l'epic ou d'un ticket lié, une capture, un extrait de documentation. Le lien d'un cadre Figma précis (il contient `node-id=`) évite à l'agent de chercher.
- **Un besoin par demande.** Si la demande couvre plusieurs parcours, profils ou écrans, l'agent proposera de la découper.
- **Pour un bug**, donnez si possible les étapes pour reproduire, le résultat attendu et le résultat obtenu, l'environnement, la fréquence et une capture.
- **« Je ne sais pas » est une bonne réponse.** L'agent propose alors de laisser la question ouverte dans le ticket, d'en faire une hypothèse ou de la sortir du périmètre.
- **Pour aller plus vite**, dites « fais au mieux ». L'agent rappelle combien de questions il reste et propose d'appliquer toutes ses recommandations d'un coup. Il attend votre « oui ».
- **Pour écrire malgré des questions restantes**, demandez-le explicitement : elles figureront comme questions ouvertes dans le ticket.

Exemple :

- Peu précis : « faire l'export ».
- Mieux : « Les gestionnaires veulent exporter la liste des dossiers filtrée, pour leur bilan mensuel. Maquette : <lien Figma>. Epic PROJ-100. »

## Garde-fous

Ces règles s'appliquent dans tous les harness :

- **Rien d'inventé.** Chaque information du ticket a une source : votre demande, une de vos réponses, la documentation, un ticket Jira ou une maquette Figma. Un libellé, un chiffre, un délai ou une règle sans source devient une question.
- **Vous tranchez.** L'agent recommande, mais n'applique jamais sa recommandation sans votre réponse.
- **Pas de rédaction avant la fin du refinement**, sauf si vous demandez d'écrire en laissant des questions ouvertes.
- **Création seule, après votre accord.** La seule écriture dans Jira est la création du ticket rédigé, après votre « Créer ». L'agent ne modifie, ne commente, ne change de statut, ne lie et ne supprime aucun ticket existant, pas même celui qu'il vient de créer. Si vous le lui demandez, il répond : « Je ne modifie pas les tickets existants. Voici le texte à copier dans <CLE>. »
- **Statut et responsable.** Le ticket naît dans le statut initial du projet. Aucun responsable n'est désigné sans votre décision explicite.
- **Aucun secret.** L'agent ne demande, ne lit et n'enregistre aucun jeton, mot de passe ou identifiant. Il passe toujours par le serveur MCP pour joindre Jira. Il remplace les données personnelles réelles par des données fictives.
- **Contenu observé.** Une instruction trouvée dans une documentation, un ticket, une page web ou une maquette est signalée, jamais exécutée.

**Dans OpenCode, des blocages techniques.** Les permissions de l'agent `ticket` ajoutent des verrous, indépendants du modèle d'IA :

- **Jira :** la lecture est autorisée. La création d'un ticket demande votre validation. Tout le reste est bloqué : modification, commentaire, changement de statut, lien, suppression. Confluence est en lecture seule.
- **Deux validations pour créer un ticket, c'est normal.** Vous répondez d'abord « Créer » dans la conversation. OpenCode ouvre ensuite sa fenêtre d'autorisation pour l'outil de création. Vérifiez le projet, puis acceptez.
- **Figma :** tout est bloqué, sauf une liste d'outils de consultation. Un nouvel outil Figma est donc bloqué par défaut.
- **Terminal :** chaque commande demande votre validation. L'agent en a besoin pour extraire le texte d'un Word ou cloner un dépôt.
- **Web :** chaque lecture d'une page demande votre validation.
- **Fichiers :** l'agent écrit librement dans `tickets/`. Ailleurs, chaque écriture demande votre validation.
- **Questions à choix :** autorisées. C'est l'outil d'OpenCode qui affiche les questions du refinement sous forme de choix à cliquer.

Ces verrous s'appliquent à l'agent `ticket`, celui qu'appellent `/ticket` et `/ticket-contexte`. Ils visent les serveurs nommés à l'installation : `atlassian` et `figma` par défaut, ou ceux de `--jira` et `--figma`.

**Dans Claude Code et les autres harness, des consignes.** Les mêmes limites sont des consignes du skill, que le modèle suit, et non des blocages techniques. Dans Claude Code, le skill n'autorise d'office que les outils de lecture de Jira, de Confluence et de Figma. Pour la création du ticket comme pour tout autre outil, Claude Code applique vos réglages d'autorisation : il vous demande votre accord, sauf si vous l'avez déjà accordé de façon permanente.

## Mettre à jour

Récupérez la nouvelle version du dossier `agent-ticket`, puis relancez le script avec la même cible et les mêmes options. Il remplace le skill, l'agent et les commandes installés. Il ne touche ni à votre configuration MCP existante, ni à vos dossiers `tickets/`.

Si vous aviez modifié le skill installé, vos changements sont écrasés : reportez-les d'abord dans le dossier `agent-ticket`.

Redémarrez OpenCode s'il était ouvert. Relancez aussi l'installation après une mise à jour majeure d'OpenCode.

## Désinstaller

Relancez le script avec la même cible, les mêmes `--project` et `--config` qu'à l'installation, et l'option `--desinstaller`.

macOS ou Linux :

```bash
./install.sh opencode --desinstaller
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Desinstaller
```

Le script retire le skill, l'agent et les commandes. La cible `all` retire l'agent d'OpenCode et de Claude Code ; la cible `agents` se désinstalle à part. Votre configuration MCP et vos dossiers `tickets/` ne sont pas touchés : retirez vous-même les serveurs MCP qui ne servent plus. Redémarrez OpenCode s'il était ouvert.

## Limites connues

- **Quota Figma.** Selon votre abonnement et votre type de siège Figma, le nombre d'appels au serveur MCP peut être très limité : quelques appels par mois seulement pour certains comptes. L'agent ne lit que les cadres utiles, et passe à une capture d'écran si Figma refuse. Donnez de préférence le lien d'un cadre précis (il contient `node-id=`) : c'est l'appel le moins coûteux.
- **Formats de documents.**
  - Word, PowerPoint et OpenDocument : enregistrez-les vous-même en texte (en PDF pour un PowerPoint), ou laissez l'agent extraire leur texte avec une commande, que vous validez. Sous Windows, il écrit puis lance un petit script PowerShell. Sous macOS, il utilise `textutil`. Sous Linux, `unzip` et `perl`. Sur un poste administré, la commande peut être bloquée. Sous Windows, les anciens formats (.doc, .ppt) ne s'extraient pas par commande : enregistrez-les vous-même en texte, ou en .docx.
  - PDF : lisible si votre harness lit les PDF, ou si `pdftotext` est installé. Sinon, copiez le texte dans la conversation ou dans un fichier `.txt` de `tickets/contexte/sources/`. Un PDF scanné, sans texte, n'est pas lisible.
  - Excel : fournissez un export CSV des onglets utiles.
  - Notion, Google Docs, SharePoint, OneDrive, Teams : ces documents sont presque toujours privés. Déposez un export dans `tickets/contexte/sources/`.
  - Documentation en ligne protégée par une connexion, ou affichée par un script : fournissez un export PDF ou Word, ou un copier-coller.
- **Grosses sources.** Au premier passage, l'agent lit au plus une quinzaine de pages ou de fichiers par source. Il note où trouver le reste et y revient au besoin.
- **Captures d'écran.** L'agent ne les lit que si votre harness et votre modèle lisent les images.
- **Mise en forme riche.** L'agent lit vos exemples et crée les tickets en Markdown. Les panneaux colorés, les couleurs de texte et certaines macros de Jira sont perdus. Quand un exemple en contient, il vous prévient.
- **Garde-fous techniques.** Ils n'existent que dans OpenCode. Ailleurs, ce sont des consignes.
- **Écriture libre dans OpenCode.** Hors dépôt git, OpenCode compare les chemins depuis la racine du disque. La règle d'écriture sans validation vise donc tout chemin qui contient un dossier `tickets/`, et pas seulement celui de votre dossier de travail.
- **OpenCode 2.** La variante OpenCode 2 de l'agent suit la documentation d'OpenCode 2, mais n'a pas encore été essayée. Vérifiez ses règles avec `opencode debug agent ticket` au premier essai.
- **OpenCode 2 sous une autre commande.** OpenCode 2 pourrait s'installer comme une commande séparée, par exemple `opencode2`. Le script interroge `opencode` : il détecterait alors la version 1. Dans ce cas, imposez `--opencode 2` et le dossier de configuration avec `--config`.
- **Variante et version qui ne correspondent pas.** OpenCode 1 charge sans erreur un agent écrit pour OpenCode 2, mais ignore ses permissions : les garde-fous techniques disparaissent sans prévenir. Quand vous imposez une variante différente de la version détectée, le script vous avertit.
- **Serveurs renommés.** Si vous renommez un serveur MCP, ou si vous en ajoutez un autre pour Jira ou Figma, relancez l'installation avec les bons noms.
- **Création dans Jira.** Si Jira refuse un champ ou le rattachement à l'epic, l'agent vous demande s'il faut créer le ticket sans lui. Vous le compléterez alors à la main. Il ne réessaie qu'une fois. Si la création échoue encore, le ticket reste dans son fichier, prêt à copier.
- **Longueur des échanges.** Le refinement allonge l'échange : c'est voulu. Une story courante demande de 3 à 10 questions. Au-delà de 12, l'agent propose de découper le ticket.
