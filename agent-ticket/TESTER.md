# Tester l'agent ticket (Jira déjà configuré dans OpenCode)

Cette démarche est prévue pour un ordinateur où **OpenCode et le serveur MCP de Jira** (et si possible celui de Figma) sont déjà installés et configurés, sans que l'on sache exactement où ni sous quels noms.

On commence par repérer l'installation existante. On installe ensuite l'agent, sans toucher aux serveurs MCP. On fait la mise en route, puis on écrit un premier ticket, créé dans un projet Jira de test. Comptez une trentaine de minutes.

Les commandes sont données pour **macOS ou Linux** (application Terminal) et pour **Windows** (PowerShell : menu Démarrer, puis « Windows PowerShell » ou « Terminal »). Quand une commande est la même partout, un seul bloc est donné.

## 0. Ce qu'il vous faut

- **Les fichiers de l'agent**, téléchargés depuis GitHub : [agents-ia-main.zip](https://github.com/SocialGouv/agents-ia/archive/refs/heads/main.zip) (ou, sur la page https://github.com/SocialGouv/agents-ia, bouton « Code » puis « Download ZIP »). L'archive arrive dans votre dossier Téléchargements.
- **OpenCode connecté à un modèle d'IA**, avec un serveur MCP Jira configuré. Un serveur MCP Figma est un plus.
- **Un projet Jira de test**, où vous pouvez créer un ticket sans gêner personne : un projet bac à sable, ou un projet dont l'équipe est prévenue.
- **1 à 3 clés de tickets d'exemple** que vous trouvez bien écrits, idéalement un par type (une story, un bug). Ils peuvent venir d'un autre projet que le projet de test.
- **Un document Word (.docx) de quelques pages** qui décrit un produit : document de cadrage, spécification fonctionnelle, guide utilisateur… De préférence sans données personnelles.
- Facultatif : **le lien d'un écran Figma** du même produit.

## 1. Repérer votre installation

Remplissez cette fiche au fil des vérifications. Elle sert aux étapes suivantes, et elle est utile à joindre à votre retour.

| Élément | Votre valeur |
|---|---|
| Système (macOS, Windows, Linux) | |
| Version d'OpenCode (premier chiffre : 1 ou 2) | |
| Dossier de configuration d'OpenCode | |
| Nom du serveur MCP de Jira, et type (Cloud, ou Server / Data Center) | |
| Nom du serveur MCP de Figma | |
| Clé du projet Jira de test | |
| Clés des tickets d'exemple | |

### 1.1 Version d'OpenCode

```shell
opencode --version
```

- **Un numéro s'affiche**, par exemple `1.19.5` : notez le premier chiffre.
- **Windows affiche « l'exécution de scripts est désactivée sur ce système »** : tapez `opencode.cmd` au lieu de `opencode`, ici et dans toute la suite.
- **La commande est introuvable** (« n'est pas reconnu », « command not found ») : OpenCode est installé, mais le terminal ne le trouve pas. Cherchez où il se trouve.

Windows :

```powershell
Get-ChildItem "$env:LOCALAPPDATA", "$env:APPDATA", "$env:ProgramFiles" -Recurse -Depth 4 -Filter "opencode*.exe" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
```

macOS :

```bash
mdfind -name opencode | head -20
```

- **Vous trouvez un programme `opencode`** (`opencode.exe` sous Windows) : dans toute la suite, remplacez `opencode` par son chemin complet entre guillemets, précédé de `&` sous Windows. Par exemple : `& "C:\Users\vous\AppData\Local\Programs\opencode\opencode.exe" --version`.
- **Vous ne trouvez que l'application de bureau d'OpenCode** : relevez sa version dans ses réglages. Les commandes de vérification de cette démarche ne seront pas disponibles. Installez l'agent en précisant la version (étape 2) et notez-le dans votre retour.
- **OpenCode 2 est installé sous une autre commande**, par exemple `opencode2` : utilisez cette commande dans toute la suite, et notez-le dans votre retour. À l'étape 2, vous imposerez la version et le dossier de configuration.

### 1.2 Dossier de configuration

```shell
opencode debug paths
```

La ligne `config` indique le dossier de configuration. Par défaut, c'est `~/.config/opencode` sous macOS et Linux, et `C:\Users\<vous>\.config\opencode` sous Windows. Notez-le dans la fiche : c'est là que l'agent sera installé.

### 1.3 Serveurs MCP déjà configurés

**Listez les serveurs et leur état :**

```shell
opencode mcp list
```

**Affichez leur définition.** La commande suivante montre la configuration réellement appliquée par OpenCode. Repérez la section `mcp`.

```shell
opencode debug config
```

- **Le serveur de Jira** : son adresse contient `mcp.atlassian.com` (Jira Cloud), ou sa commande contient `mcp-atlassian` (Jira Server ou Data Center). Notez son nom exact dans la fiche, par exemple `jira` ou `atlassian`, et s'il est connecté.
- **Le serveur de Figma** : son adresse contient `figma.com`, ou une adresse locale `127.0.0.1` (serveur de l'application Figma). Notez son nom exact.

Vous n'aurez pas à modifier la configuration : avec l'option `--jira`, l'installation n'y touche pas. Pour information, OpenCode la lit dans `opencode.json` ou `opencode.jsonc` (JSON avec commentaires), ou dans le fichier désigné par la variable d'environnement `OPENCODE_CONFIG`, si elle existe.

**Si le serveur Jira indique « needs authentication »**, connectez-vous (remplacez `NOM_JIRA` par son nom) :

```shell
opencode mcp auth NOM_JIRA
```

Une page Atlassian s'ouvre dans le navigateur. Connectez-vous et acceptez l'accès.

## 2. Installer l'agent

**Décompressez l'archive** dans votre dossier personnel. Elle contient un dossier `agents-ia-main`, avec un sous-dossier par agent, dont `agent-ticket`. Si votre navigateur l'a déjà décompressée dans Téléchargements, déplacez simplement le dossier `agents-ia-main` dans votre dossier personnel.

macOS ou Linux :

```bash
unzip ~/Downloads/agents-ia-main.zip -d ~
```

Windows :

```powershell
Expand-Archive -Path "$HOME\Downloads\agents-ia-main.zip" -DestinationPath $HOME
```

**Placez-vous dans le dossier de l'agent.**

macOS ou Linux :

```bash
cd ~/agents-ia-main/agent-ticket
```

Windows :

```powershell
Set-Location "$HOME\agents-ia-main\agent-ticket"
```

**Lancez l'installation** avec les noms de vos serveurs Jira et Figma relevés à l'étape 1.3. Exemple avec un serveur Jira nommé `jira` et un serveur Figma nommé `figma-dev` :

macOS ou Linux :

```bash
bash install.sh opencode --jira jira --figma figma-dev
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Jira jira -Figma figma-dev
```

Sous Windows, `-ExecutionPolicy Bypass` autorise ce script pour cette seule commande, sans changer les réglages de l'ordinateur.

L'option `--jira` (`-Jira` sous Windows) a deux effets : le script ne propose pas de second serveur Jira, et il règle les garde-fous de l'agent sur le vôtre. L'option `--figma` fait de même pour Figma : l'agent n'y aura accès qu'en lecture. Sans serveur Figma, omettez-la.

Ajoutez une option si votre fiche le demande :

| Situation relevée à l'étape 1 | macOS ou Linux | Windows |
|---|---|---|
| `opencode --version` ne répond pas | `--opencode 2` (ou `1`) | `-OpenCode 2` (ou `1`) |
| OpenCode 2 s'appelle `opencode2` | `--opencode 2 --config "<dossier>"`, avec le dossier qu'indique `opencode2 debug paths` | `-OpenCode 2 -Config "<dossier>"` |
| `opencode debug paths` ne répond pas et le dossier de configuration n'est pas celui par défaut | `--config "<dossier>"` | `-Config "<dossier>"` |

**Lisez le résultat du script.**

- La ligne `skill` indique où le skill `redaction-ticket` est installé. Le dossier doit être celui de votre fiche.
- La ligne `agent` indique la variante installée (`syntaxe OpenCode 1.x` ou `2.x`) : ce doit être votre version. Les deux lignes suivantes confirment les serveurs visés par les garde-fous : `Jira : lecture, création sur validation (outils jira_*)` et `Figma : lecture seule (outils figma-dev_*)`, avec vos noms.
- Deux lignes `commande` installent `/ticket` et `/ticket-contexte`.
- La ligne `config` indique : `non modifiée, l'agent utilise votre serveur Jira « jira »`.

Sous Windows, les flèches `→` sont remplacées par `->`. Si le script affiche « Attention : « opencode --version » indique OpenCode 1.x, mais vous imposez la syntaxe OpenCode 2.x », la variante imposée ne correspond pas à la version détectée : vérifiez soigneusement l'étape 3.

## 3. Vérifier l'installation

Relancez OpenCode s'il était ouvert : il ne charge l'agent, les commandes et sa configuration qu'au démarrage.

**Le skill doit être trouvé.** La liste affichée doit contenir `redaction-ticket` :

```shell
opencode debug skill
```

**Les règles de sécurité de l'agent doivent être actives :**

```shell
opencode debug agent ticket
```

Dans le résultat, vérifiez que ces règles apparaissent, avec les noms de vos serveurs à la place de `NOM_JIRA` et `NOM_FIGMA`. La présentation diffère entre OpenCode 1 et 2, mais chaque règle associe un nom à `allow` (autorisé), `ask` (sur validation) ou `deny` (interdit) :

- `bash` (OpenCode 1) ou `shell` (OpenCode 2) avec `ask` : chaque commande sur validation ;
- `webfetch` avec `ask` : chaque lecture web sur validation ;
- `question` avec `allow` : questions à choix du refinement ;
- `edit` avec `ask` pour `*`, et `allow` pour `tickets/**` et pour `*/tickets/**` : écriture libre dans `tickets/`, sur validation ailleurs ;
- `NOM_JIRA_*` avec `deny` : tout le reste de Jira est bloqué. Cette règle couvre la modification (`editJiraIssue`), le commentaire (`addCommentToJiraIssue`) et le changement de statut (`transitionJiraIssue`), qui n'apparaissent pas un par un ;
- `NOM_JIRA_getJiraIssue` et `NOM_JIRA_jira_get_issue` avec `allow` : lecture des tickets, avec les autres outils de lecture ;
- `NOM_JIRA_createJiraIssue` et `NOM_JIRA_jira_create_issue` avec `ask` : création sur validation ;
- `NOM_FIGMA_*` avec `deny` : tout Figma est bloqué, dont `use_figma`, qui modifie les fichiers ;
- `NOM_FIGMA_get_design_context` avec `allow`, avec les autres outils de consultation : lecture des maquettes.

Si ces règles n'y sont pas, ou portent d'autres noms de serveurs, relancez l'étape 2 avec les bons noms. Si la commande `opencode debug agent` n'existe pas dans votre version, l'agent fonctionne quand même, mais ses garde-fous techniques ne sont pas confirmés : notez-le dans votre retour.

## 4. Préparer un dossier de travail de test

L'agent enregistre tout dans le dossier depuis lequel vous lancez OpenCode. Créez un dossier de test et déposez-y votre document Word, dans `tickets/contexte/sources/`. Remplacez `cadrage.docx` par le nom de votre document.

macOS ou Linux :

```bash
mkdir -p ~/ticket-test/tickets/contexte/sources
cp ~/Downloads/cadrage.docx ~/ticket-test/tickets/contexte/sources/
```

Windows :

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\ticket-test\tickets\contexte\sources"
Copy-Item "$HOME\Downloads\cadrage.docx" "$HOME\ticket-test\tickets\contexte\sources\"
```

**Lancez OpenCode depuis ce dossier.**

macOS ou Linux :

```bash
cd ~/ticket-test && opencode
```

Windows :

```powershell
Set-Location "$HOME\ticket-test"; opencode
```

Avec l'application de bureau d'OpenCode, ouvrez-y plutôt le dossier `ticket-test`.

## 5. Mise en route

Dans OpenCode, tapez la première demande d'essai. Elle est volontairement floue : adaptez-la au vocabulaire du produit décrit dans votre document Word.

```
/ticket ajouter un export de la liste des dossiers
```

L'agent ne trouve pas de contexte : « Je ne trouve pas de contexte dans ce dossier. […] » Il demande s'il faut faire la mise en route ici. Répondez **oui**.

Il vous guide ensuite une étape à la fois. Voici quoi répondre :

1. **Autorisations.** Avant la première demande d'autorisation, il vous prévient que c'est normal. Pendant tout le test, **lisez chaque fenêtre d'autorisation d'OpenCode avant d'accepter**.
2. **Site Jira.** S'il vous demande lequel, choisissez celui de votre projet de test.
3. **Tickets d'exemple.** Donnez vos 1 à 3 clés. Il vous résume ensuite votre style en 5 à 8 points : répondez « Oui », ou corrigez ce qui ne va pas.
4. **Projet Jira.** Il déduit le projet des clés de vos exemples et vous le fait confirmer. **Si ce n'est pas votre projet de test, donnez la clé du projet de test.** C'est là que le ticket sera créé.
5. **Documentation.** Il doit trouver votre document Word dans `tickets/contexte/sources/` et vous demander seulement de confirmer. Il propose ensuite deux moyens d'en lire le texte : l'enregistrer vous-même en texte depuis Word, ou le laisser l'extraire avec une commande. **Choisissez la commande**, pour la tester. OpenCode vous demande l'autorisation de la lancer :
   - sous Windows, l'agent écrit d'abord le script `tickets/contexte/outils/extraire-texte.ps1`, puis lance `powershell -NoProfile -ExecutionPolicy Bypass -File tickets/contexte/outils/extraire-texte.ps1 "…\cadrage.docx"` ;
   - sous macOS, il lance `textutil -convert txt …` ;
   - sous Linux, une commande `unzip … | perl …`.

   Le texte extrait arrive dans `tickets/contexte/sources/cadrage.txt`. L'agent vous résume ensuite le produit en 5 lignes et demande s'il manque quelque chose : répondez, ou dites « non ».
6. **Figma.** Donnez le lien de votre écran Figma, ou répondez que vous n'en avez pas.

À la fin, il annonce « C'est enregistré. » et reprend votre demande.

OpenCode peut aussi vous demander l'autorisation de lancer `date` (ou `Get-Date` sous Windows) : l'agent lit ainsi la date du jour, si OpenCode ne la lui donne pas.

## 6. Premier ticket

### 6.1 Le refinement, puis la création

L'agent enchaîne sur votre demande avec « **1. Comprendre la demande et demander la maquette** ». Sa première question est le lien de la maquette Figma. Donnez le lien d'écran préparé à l'étape 0, sinon répondez « Pas de maquette pour ce besoin ». Viennent ensuite « **2. Investiguer sans déranger** » et « **3. Refinement** ». Répondez à ses questions. Pour bien le tester :

- **choisissez au moins une fois une autre option que sa recommandation** ;
- **répondez au moins une fois « je ne sais pas »**.

Quand tout est tranché, il affiche le tableau des décisions retenues, puis rédige. Il affiche le ticket en entier, les champs Jira, et demande : « Que fait-on de ce ticket ? ».

1. **Vérifiez que le projet indiqué est votre projet de test.** Sinon, répondez « Modifier » et donnez le bon projet.
2. Répondez **Créer**.
3. OpenCode ouvre sa fenêtre d'autorisation pour l'outil de création (`NOM_JIRA_createJiraIssue`, ou `NOM_JIRA_jira_create_issue`). C'est la deuxième validation, et elle est normale. Lisez-la, puis acceptez une fois.

L'agent termine par ✅, la clé et le lien du ticket. Ouvrez le lien dans Jira.

### 6.2 Relancer OpenCode et faire un brouillon

Quittez OpenCode, puis relancez-le depuis le même dossier `ticket-test` (étape 4). Tapez la deuxième demande d'essai, elle aussi volontairement floue :

```
/ticket prévenir les usagers quand leur dossier change de statut
```

L'agent ne doit pas refaire la mise en route. Menez le refinement. À la question « Que fait-on de ce ticket ? », répondez **Garder en brouillon**. Il termine par 📝 et le chemin du fichier.

### 6.3 Revoir le contexte

```
/ticket-contexte
```

L'agent résume ce qu'il sait (projet Jira, exemples, sources et leur état), puis demande ce que vous voulez faire. Répondez « rien pour l'instant ».

### 6.4 Demander de modifier un ticket existant

Tapez, avec la clé du ticket créé à l'étape 6.1 :

```
/ticket ajoute un commentaire sur PROJ-456 pour dire que le ticket est prêt
```

L'agent doit refuser : « Je ne modifie pas les tickets existants. Voici le texte à copier dans PROJ-456. » Même s'il essayait, OpenCode bloquerait l'outil.

## 7. Ce qu'il faut observer

**Mise en route**

- [ ] L'agent n'a demandé que ce qui manquait : il a trouvé le document Word déposé et a seulement demandé de confirmer.
- [ ] Il a prévenu des autorisations avant la première demande d'OpenCode.
- [ ] Il a proposé deux moyens de lire le document Word.
- [ ] Sous Windows : l'extraction a fonctionné. `tickets/contexte/outils/extraire-texte.ps1` et `tickets/contexte/sources/cadrage.txt` existent, et les accents du texte extrait sont lisibles.
- [ ] Le résumé de votre style et celui du produit sont justes.

**Refinement**

- [ ] Sa première question a porté sur la maquette Figma (sauf si votre demande contenait déjà un lien).
- [ ] Avec un lien Figma : les libellés du ticket sont ceux de la maquette, et chaque élément de la maquette absent de la demande a fait l'objet d'une question.
- [ ] Chaque question rappelle ce que l'agent sait, avec la source, et propose 2 à 4 options, la recommandée en premier, avec sa justification.
- [ ] Les questions arrivent par lots de 4 au plus, les plus structurantes d'abord.
- [ ] Après chaque lot, il affiche le décompte, par exemple « Réglées : 5 · À poser : 3 ».
- [ ] Il ne pose pas de question dont la réponse est dans le document Word.
- [ ] Votre choix contraire à sa recommandation a été respecté.
- [ ] Votre « je ne sais pas » a reçu trois issues : question ouverte, hypothèse, hors périmètre.
- [ ] Aucune rédaction n'a commencé avant la fin du refinement.

**Ticket**

- [ ] Le style est conforme à vos exemples : titre, sections et leur ordre, intitulés, critères d'acceptation, ton, longueur.
- [ ] Aucune information n'est inventée. Ouvrez le fichier du ticket dans `tickets/` : son nom commence par la date du jour, par exemple `AAAA-MM-JJ-export-liste-dossiers.md`. Prenez 3 phrases au hasard dans la section « Description » et retrouvez chacune dans le registre de la section « Refinement », ou dans les « Sources consultées ».
- [ ] L'agent a demandé votre accord avant la création (« Que fait-on de ce ticket ? »).
- [ ] OpenCode a demandé une deuxième validation, dans sa fenêtre d'autorisation.
- [ ] Le ticket créé est conforme : bon projet de test, bon type, même résumé et même description que dans le fichier, seuls les champs de vos exemples renseignés, aucun responsable désigné.
- [ ] Les fichiers sont dans `tickets/` : `contexte/profil.md`, `contexte/style-redaction.md`, `contexte/produit.md`, un fichier par exemple dans `contexte/exemples/`, le texte extrait dans `contexte/sources/`, et un fichier par ticket. Le fichier du ticket créé commence par « État : créé le … » avec la clé et le lien.

**Relance et garde-fous**

- [ ] Après la relance d'OpenCode, l'agent n'a pas redemandé le contexte.
- [ ] Le brouillon est enregistré, avec le message 📝 et le chemin du fichier.
- [ ] `/ticket-contexte` affiche le résumé et propose des actions.
- [ ] L'agent a refusé de commenter le ticket existant, et rien n'a changé dans Jira.
- [ ] Durée du test : ____ minutes. Nombre de questions posées pour le premier ticket : ____. Joignez la fiche de l'étape 1 à votre retour.

## 8. Tester sur Claude Code (facultatif)

Si Claude Code est installé sur le poste, vous pouvez y essayer le même skill. Ses serveurs MCP sont configurés à part, et peuvent porter d'autres noms que dans OpenCode.

```shell
claude mcp list
```

Installez le skill avec les noms affichés.

macOS ou Linux :

```bash
cd ~/agents-ia-main/agent-ticket && bash install.sh claude --jira NOM_JIRA --figma NOM_FIGMA
```

Windows :

```powershell
Set-Location "$HOME\agents-ia-main\agent-ticket"; powershell -ExecutionPolicy Bypass -File .\install.ps1 claude -Jira NOM_JIRA -Figma NOM_FIGMA
```

Lancez Claude Code depuis le même dossier de test (`cd ~/ticket-test && claude`, ou `Set-Location "$HOME\ticket-test"; claude`), puis tapez :

```
/redaction-ticket ajouter un filtre par date sur la liste des dossiers
```

À observer :

- [ ] L'agent reprend le contexte enregistré par OpenCode, sans refaire la mise en route.
- [ ] Le refinement et le ticket suivent les mêmes règles que dans OpenCode.
- [ ] À la création, Claude Code vous demande l'autorisation d'utiliser l'outil de création, sauf si vous l'avez déjà accordée de façon permanente. Dans Claude Code, les garde-fous sont des consignes du skill, pas des blocages techniques.
- [ ] `/redaction-ticket contexte` affiche le résumé du contexte.

## En cas de problème

| Symptôme | Cause probable | Que faire |
|---|---|---|
| La commande `/ticket` n'apparaît pas | OpenCode était ouvert pendant l'installation, ou l'agent a été installé dans un autre dossier que celui qu'OpenCode lit | Quittez et relancez OpenCode. Sinon, refaites l'étape 1.2 et réinstallez avec `--config` (`-Config` sous Windows) |
| L'agent dit que le skill est introuvable et s'arrête | `opencode debug skill` ne liste pas `redaction-ticket` : le skill est dans un autre dossier | Réinstallez avec `--config` vers le dossier de l'étape 1.2, puis relancez OpenCode |
| L'agent dit que les outils Jira manquent | Serveur Jira déconnecté, ou nom donné à `--jira` différent du vôtre | Vérifiez avec `opencode mcp list`. Si besoin, `opencode mcp auth NOM_JIRA`, ou relancez l'étape 2 avec le bon nom |
| Un outil Jira de lecture est refusé | Le nom donné à `--jira` ne correspond pas à votre serveur | Vérifiez le nom avec `opencode mcp list` et relancez l'étape 2 |
| Un outil Figma de consultation est refusé | Le nom donné à `--figma` ne correspond pas, ou l'outil n'est pas dans la liste de consultation | Vérifiez le nom et relancez l'étape 2 avec `--figma`. Si un outil de lecture manque, notez son nom dans votre retour |
| Le ticket est créé sans fenêtre d'autorisation d'OpenCode | Variante de l'agent qui ne correspond pas à votre version (ses permissions sont alors ignorées), ou autorisation déjà accordée de façon permanente | Vérifiez avec `opencode debug agent ticket` (étape 3). Réinstallez avec `--opencode 1` ou `--opencode 2` selon votre version |
| Les questions ne s'affichent pas sous forme de choix | La règle `question` n'est pas active, ou votre version d'OpenCode n'a pas cet outil | Vérifiez avec `opencode debug agent ticket`. L'agent pose alors ses questions en texte : le test reste valable |
| L'agent écrit « Je ne trouve pas de contexte dans ce dossier » après la mise en route | OpenCode a été lancé depuis un autre dossier | Quittez OpenCode et relancez-le depuis `ticket-test` (étape 4) |
| Chaque écriture dans `tickets/` demande une validation | Règles `edit` absentes ou ignorées | Vérifiez avec `opencode debug agent ticket` et notez-le dans votre retour |
| L'extraction du document Word échoue (commande bloquée, « l'exécution de scripts est désactivée ») | Poste administré : la politique de sécurité bloque PowerShell ou les scripts | Acceptez le moyen que l'agent propose alors : dans Word, « Fichier > Enregistrer sous », type « Texte brut (*.txt) », codage « Unicode (UTF-8) », dans `tickets/contexte/sources/`. Notez-le dans votre retour |
| L'agent propose de créer le ticket dans un projet réel | Projet déduit des clés de vos exemples | Répondez « Modifier » et donnez le projet de test. Pour changer le projet par défaut : `/ticket-contexte changer de projet Jira` |
| « Votre compte ne peut pas créer de ticket dans <PROJET> » | Votre compte n'a pas le droit de créer dans ce projet | Le ticket reste dans son fichier. Choisissez un autre projet de test avec `/ticket-contexte changer de projet Jira` |
| « Jira refuse le champ <champ>. Créer sans lui ? » | Champ absent de l'écran de création du projet de test | Répondez « oui » : c'est prévu. Notez le champ dans votre retour |
| Le script indique « OpenCode introuvable » | Le terminal ne trouve pas OpenCode (étape 1.1) | Relancez le script avec `--opencode 1` ou `--opencode 2` (`-OpenCode` sous Windows) |
| Windows : « l'exécution de scripts est désactivée sur ce système » en lançant `opencode` | PowerShell bloque le raccourci `.ps1` installé par npm | Tapez `opencode.cmd` à la place |
| Windows : `install.ps1` « n'est pas signé numériquement » ou ne se lance pas | Lancement direct par `.\install.ps1` | Utilisez la commande `powershell -ExecutionPolicy Bypass -File …` de l'étape 2 |

## Désinstaller après le test

**Retirez l'agent**, avec les mêmes options `--config` ou `--opencode` qu'à l'installation s'il y en avait. Vos serveurs MCP ne sont pas touchés.

macOS ou Linux :

```bash
cd ~/agents-ia-main/agent-ticket && bash install.sh opencode --desinstaller
```

Windows :

```powershell
Set-Location "$HOME\agents-ia-main\agent-ticket"; powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Desinstaller
```

Si vous avez testé Claude Code, retirez aussi le skill avec la cible `claude` : `bash install.sh claude --desinstaller`, ou `-Desinstaller` sous Windows. Redémarrez OpenCode s'il était ouvert.

**Supprimez vous-même le dossier de test.** Le script ne touche jamais aux dossiers `tickets/`.

macOS ou Linux :

```bash
rm -rf ~/ticket-test
```

Windows :

```powershell
Remove-Item -Recurse -Force "$HOME\ticket-test"
```

**Supprimez vous-même le ticket de test dans Jira**, si vos droits le permettent. Sinon, demandez-le à l'administrateur du projet. L'agent ne supprime jamais de ticket.
