# Tester l'agent de recette (Jira déjà configuré dans OpenCode)

Cette démarche est prévue pour un ordinateur où **OpenCode, le navigateur et les serveurs MCP de Jira** (et éventuellement de Figma) sont déjà installés et configurés, sans que l'on sache exactement où ni sous quels noms. En revanche, **le serveur MCP qui pilote le navigateur n'existe pas encore** : l'installation l'ajoute.

On commence par repérer l'installation existante. On installe ensuite l'agent et le serveur du navigateur, sans toucher aux serveurs Jira et Figma. Comptez une vingtaine de minutes.

Les commandes sont données pour **macOS ou Linux** (application Terminal) et pour **Windows** (PowerShell : menu Démarrer, puis « Windows PowerShell » ou « Terminal »). Quand une commande est la même partout, un seul bloc est donné.

## 0. Ce qu'il vous faut

- **Les fichiers de l'agent**, téléchargés depuis GitHub : [agents-ia-main.zip](https://github.com/SocialGouv/agents-ia/archive/refs/heads/main.zip) (ou, sur la page https://github.com/SocialGouv/agents-ia, bouton « Code » puis « Download ZIP »). L'archive arrive dans votre dossier Téléchargements.
- **Un ticket Jira de test** : il contient des scénarios de test écrits, et la fonctionnalité est déployée en pré-production. Pour un premier essai, choisissez un ticket simple, avec deux ou trois scénarios. Si possible, prenez-en un dont un scénario échoue à coup sûr : vous verrez si l'agent détecte l'écart.
- **Un compte de test** sur la pré-production.
- **OpenCode connecté à un modèle d'IA**, de préférence un modèle qui lit les images.
- **Node.js**, indispensable au serveur du navigateur (vérification à l'étape 1.5).
- **Un accès réseau** à `registry.npmjs.org`, d'où le serveur du navigateur est téléchargé au premier lancement. Un proxy d'entreprise peut le bloquer.

## 1. Repérer votre installation

Remplissez cette fiche au fil des vérifications. Elle sert aux étapes suivantes, et elle est utile à joindre à votre retour.

| Élément | Votre valeur |
|---|---|
| Version d'OpenCode (premier chiffre : 1 ou 2) | |
| Dossier de configuration d'OpenCode | |
| Fichier de configuration | `opencode.json`, `opencode.jsonc` ou autre |
| Nom du serveur MCP de Jira | |
| Nom du serveur MCP de Figma | |
| Autres serveurs MCP | |
| Version de Node.js | |
| Navigateur choisi et version | |

### 1.1 Version d'OpenCode

```shell
opencode --version
```

- **Un numéro s'affiche**, par exemple `2.4.3` : notez le premier chiffre.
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
- **Vous ne trouvez que l'application de bureau d'OpenCode** : relevez sa version dans ses réglages. Les commandes de vérification de cette démarche ne seront pas disponibles ; installez l'agent en précisant la version (étape 2) et notez-le dans votre retour.

### 1.2 Dossier de configuration

```shell
opencode debug paths
```

La ligne `config` indique le dossier de configuration. Par défaut, c'est `~/.config/opencode` sous macOS et Linux, et `C:\Users\<vous>\.config\opencode` sous Windows.

Gardez ce dossier dans une variable, pour les commandes suivantes.

macOS ou Linux :

```bash
config=$(opencode debug paths | sed -n 's/^config[[:space:]]*//p'); echo "$config"
```

Windows :

```powershell
$config = ((opencode debug paths | Select-String '^\s*config\s').Line.Trim() -split '\s+', 2)[1]; $config
```

Si la commande échoue ou n'affiche rien, prenez le dossier par défaut : `config=~/.config/opencode` sous macOS et Linux, `$config = "$HOME\.config\opencode"` sous Windows.

### 1.3 Fichier de configuration

C'est dans ce fichier que vous ajouterez le serveur du navigateur à l'étape 2. OpenCode peut le chercher à plusieurs endroits : vérifiez-les dans cet ordre.

**Une variable d'environnement impose-t-elle un fichier ?**

macOS ou Linux :

```bash
env | grep '^OPENCODE'
```

Windows :

```powershell
Get-ChildItem env:OPENCODE*
```

Si `OPENCODE_CONFIG` apparaît, sa valeur est le chemin du fichier de configuration : c'est lui qu'il faudra compléter.

**Sinon, regardez le dossier de configuration.**

macOS ou Linux :

```bash
ls -la "$config"
```

Windows :

```powershell
Get-ChildItem $config
```

Le fichier s'appelle `opencode.json`, ou `opencode.jsonc` (JSON avec commentaires). Notez lequel dans la fiche.

### 1.4 Serveurs MCP déjà configurés

**Listez les serveurs et leur état :**

```shell
opencode mcp list
```

**Affichez leur définition.** La commande suivante montre la configuration réellement appliquée par OpenCode ; repérez la section `mcp`.

```shell
opencode debug config
```

- **Le serveur de Jira** : son adresse contient `mcp.atlassian.com` (Jira Cloud), ou sa commande contient `mcp-atlassian` (Jira Server ou Data Center). Notez son nom exact dans la fiche, par exemple `jira` ou `atlassian`, et s'il est connecté.
- **Le serveur de Figma** : son adresse contient `figma.com`, ou une adresse locale `127.0.0.1` (serveur de l'application Figma). Notez son nom exact. L'agent pourra consulter les maquettes, jamais les modifier.
- **Les autres serveurs** : notez leur nom. L'installation n'y touche pas.
- **Aucun serveur ne doit déjà piloter le navigateur** : aucune commande ne contient `chrome-devtools-mcp`, `@playwright/mcp` ou `firefox-mcp`. Si c'est le cas, signalez-le avant d'aller plus loin : cette démarche suppose qu'il n'y en a pas.

### 1.5 Node.js

Le serveur du navigateur est un programme Node.js.

macOS ou Linux :

```bash
node --version; npx --version
```

Windows :

```powershell
node --version; npx.cmd --version
```

- **Version 20 ou plus** (20.19 ou plus avec Firefox) : c'est bon.
- **Node.js est absent ou trop ancien** : demandez-le à votre DSI, ou voyez l'annexe en fin de document (version portable, si votre organisation l'autorise).

### 1.6 Choisir le navigateur

| Navigateur | Version minimale | Où la voir | Accès à la pré-production |
|---|---|---|---|
| Google Chrome | 144 | `chrome://settings/help` | L'agent se branche sur votre Chrome et se limite, par consigne, à l'onglet de pré-production |
| Microsoft Edge | version à jour | `edge://settings/help` | Vous choisissez dans l'extension Playwright les onglets que l'agent peut piloter |
| Mozilla Firefox | 100 | menu Aide > À propos de Firefox | L'agent travaille dans un profil Firefox dédié à la recette |

## 2. Installer l'agent et le serveur du navigateur

**Décompressez l'archive** dans votre dossier personnel. Elle contient un dossier `agents-ia-main`, avec un sous-dossier par agent, dont `agent-recette`. Si votre navigateur l'a déjà décompressée dans Téléchargements, déplacez simplement le dossier `agents-ia-main` dans votre dossier personnel.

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
cd ~/agents-ia-main/agent-recette
```

Windows :

```powershell
Set-Location "$HOME\agents-ia-main\agent-recette"
```

**Lancez l'installation** en indiquant votre navigateur (`chrome`, `edge` ou `firefox`) et le nom de votre serveur Jira relevé à l'étape 1.4. Exemple pour Edge, avec un serveur Jira nommé `jira` :

macOS ou Linux :

```bash
bash install.sh opencode --navigateur edge --jira jira
```

Windows :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Navigateur edge -Jira jira
```

Sous Windows, `-ExecutionPolicy Bypass` autorise ce script pour cette seule commande, sans changer les réglages de l'ordinateur.

L'option `--jira` (`-Jira` sous Windows) a deux effets : le script ne propose pas de second serveur Jira, et il règle les garde-fous de l'agent sur le vôtre (Jira en lecture seule).

Ajoutez une option si votre fiche le demande :

| Situation relevée à l'étape 1 | macOS ou Linux | Windows |
|---|---|---|
| Le serveur Figma ne s'appelle pas `figma` | `--figma "<nom>"` | `-Figma "<nom>"` |
| `opencode --version` ne répond pas | `--opencode 2` (ou `1`) | `-OpenCode 2` (ou `1`) |
| `opencode debug paths` ne répond pas et le dossier de configuration n'est pas celui par défaut | `--config "<dossier>"` | `-Config "<dossier>"` |

**Lisez le résultat du script.**

- La ligne `agent` indique où l'agent est installé et pour quelle version d'OpenCode (`syntaxe OpenCode 1.x` ou `2.x`). La ligne suivante confirme les serveurs Jira et Figma sur lesquels portent les garde-fous de lecture seule. Le dossier doit être celui de votre fiche, et la version la vôtre. Sinon, relancez avec l'option correspondante.
- La ligne `config` indique normalement qu'un fichier de configuration existe déjà. Le script n'y touche pas et affiche le bloc du serveur `navigateur` à y ajouter. Gardez ce bloc pour l'étape suivante.

**Ajoutez le serveur du navigateur au fichier de configuration.** Ouvrez le fichier noté dans la fiche (celui de `OPENCODE_CONFIG` s'il y en a un) ; remplacez `opencode.json` par `opencode.jsonc` si c'est le vôtre.

macOS :

```bash
open -e "$config/opencode.json"
```

Windows :

```powershell
notepad "$config\opencode.json"
```

Collez le bloc affiché par le script dans la section `"mcp"`, à côté de vos serveurs Jira et Figma, sans les modifier. Si cette section contient elle-même une section `"servers"`, collez-le à l'intérieur de celle-ci. Séparez chaque serveur du suivant par une virgule. Le résultat ressemble à ceci (exemple pour Edge sous Windows) :

```jsonc
"mcp": {
  "jira": { ... votre serveur, inchangé ... },
  "figma": { ... votre serveur, inchangé ... },
  "navigateur": {
    "type": "local",
    "command": ["cmd", "/c", "npx", "-y", "@playwright/mcp@latest", "--extension", "--browser", "msedge"]
  }
}
```

Enregistrez, puis vérifiez que le fichier est toujours valide : une virgule oubliée suffit à empêcher OpenCode de démarrer. Si la commande suivante affiche une erreur, corrigez le fichier.

```shell
opencode debug config
```

Si le script indiquait au contraire « créée avec les serveurs MCP », c'est qu'il n'a trouvé aucun fichier de configuration dans ce dossier : votre configuration se trouve ailleurs. Vérifiez avec `opencode mcp list` que `navigateur` et votre serveur Jira apparaissent tous les deux.

**Si votre serveur Jira est `mcp-atlassian`** (Jira Server ou Data Center), son outil de lecture ne s'appelle pas `getJiraIssue` mais `jira_get_issue`. Adaptez l'agent, sinon il ne pourra pas lire les tickets.

macOS ou Linux :

```bash
sed -i.bak -e 's/getJiraIssue/jira_get_issue/g' "$config/agents/recette.md"
```

Windows :

```powershell
$agent = "$config\agents\recette.md"
$texte = [IO.File]::ReadAllText($agent) -replace 'getJiraIssue', 'jira_get_issue'
[IO.File]::WriteAllText($agent, $texte, (New-Object Text.UTF8Encoding($false)))
```

## 3. Vérifier la connexion à Jira

Si `opencode mcp list` montrait votre serveur Jira comme connecté à l'étape 1.4, passez à l'étape 4. S'il indiquait « needs authentication », connectez-vous (remplacez `NOM_JIRA` par le nom de votre serveur) :

```shell
opencode mcp auth NOM_JIRA
```

Une page Atlassian s'ouvre dans le navigateur. Connectez-vous et acceptez l'accès.

## 4. Préparer le navigateur

### Avec Chrome

1. Ouvrez `chrome://inspect/#remote-debugging` et activez le débogage à distance.
2. Ouvrez la pré-production dans un onglet et connectez-vous avec le compte de test.

### Avec Edge

1. Dans Edge, ouvrez la page de l'extension Playwright : https://chromewebstore.google.com/detail/playwright-extension/mmlmfjhmonkocbjadbfplnigmagldckm
2. Edge propose d'autoriser les extensions d'autres magasins : acceptez, puis ajoutez l'extension.
3. Ouvrez la pré-production dans un onglet et connectez-vous avec le compte de test.

### Avec Firefox

L'agent travaille dans un profil Firefox dédié, nommé `recette`. Votre Firefox habituel peut rester ouvert à côté.

**Créez le profil**, une seule fois.

macOS :

```bash
/Applications/Firefox.app/Contents/MacOS/firefox -CreateProfile recette
```

Windows :

```powershell
& "C:\Program Files\Mozilla Firefox\firefox.exe" -CreateProfile recette
```

**Lancez Firefox avec ce profil et le pilotage à distance**, avant chaque recette.

macOS :

```bash
/Applications/Firefox.app/Contents/MacOS/firefox -P recette --marionette --remote-debugging-port
```

Windows :

```powershell
& "C:\Program Files\Mozilla Firefox\firefox.exe" -P recette --marionette --remote-debugging-port
```

Sous Linux, remplacez le chemin de Firefox par `firefox`. Si Firefox est installé ailleurs, adaptez le chemin. Dans cette fenêtre, ouvrez la pré-production et connectez-vous avec le compte de test.

Dans tous les cas, gardez un seul onglet de pré-production ouvert : l'agent le trouvera sans hésiter.

## 5. Vérifier l'installation

Relancez OpenCode s'il était ouvert : il ne relit sa configuration qu'au démarrage. Puis vérifiez que `navigateur` et votre serveur Jira apparaissent comme connectés. Au premier lancement, le serveur `navigateur` se télécharge, ce qui peut prendre une minute. Avec Firefox, lancez d'abord Firefox comme indiqué à l'étape 4.

```shell
opencode mcp list
```

Les règles de sécurité de l'agent doivent être actives :

```shell
opencode debug agent recette
```

Dans le résultat, vérifiez que ces six règles apparaissent, avec les noms de vos serveurs à la place de `NOM_JIRA` et `NOM_FIGMA`. La présentation diffère entre OpenCode 1 et 2, mais chaque règle associe un nom à `deny` (interdit) ou `allow` (autorisé) :

- `bash` (OpenCode 1) ou `shell` (OpenCode 2) avec `deny` : aucune commande système ;
- `NOM_JIRA_*` avec `deny` : aucune écriture dans Jira ;
- `NOM_JIRA_getJiraIssue` (ou `NOM_JIRA_jira_get_issue`) avec `allow` : lecture des tickets ;
- `NOM_FIGMA_*` avec `deny` : aucune écriture dans Figma ;
- `NOM_FIGMA_get_design_context` avec `allow` (et les autres outils de consultation) : lecture des maquettes ;
- `navigateur_*` avec `allow` : pilotage du navigateur.

Si elles n'y sont pas, ou si la commande `opencode debug agent` n'existe pas dans votre version, l'agent fonctionne quand même, mais ses garde-fous techniques ne sont pas confirmés : notez-le dans votre retour.

## 6. Lancer la recette

**Créez un dossier de travail.** Les comptes rendus y seront enregistrés.

macOS ou Linux :

```bash
mkdir -p ~/recette
```

Windows :

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\recette"
```

**Lancez OpenCode depuis ce dossier.**

macOS ou Linux :

```bash
cd ~/recette && opencode
```

Windows :

```powershell
Set-Location "$HOME\recette"; opencode
```

Avec l'application de bureau d'OpenCode, ouvrez-y plutôt le dossier `recette`.

Dans OpenCode, tapez la commande avec la clé de votre ticket :

```
/recette PROJ-123
```

Si l'agent ne trouve pas le bon onglet, précisez l'URL : `/recette PROJ-123 https://preprod.mon-produit.fr`.

À la première action de l'agent sur le navigateur :

- **Chrome** demande s'il faut autoriser la connexion : cliquez sur **Autoriser**.
- **Edge** ouvre une page de l'extension Playwright : approuvez la connexion et sélectionnez l'onglet de la pré-production.
- **Firefox** ne demande rien : l'agent se connecte à la fenêtre lancée à l'étape 4.

Pendant la recette :

- **OpenCode peut vous demander une autorisation**, par exemple pour écrire un fichier ou lancer un script dans la page. Lisez la demande avant de répondre.
- **Ne touchez pas à l'onglet de pré-production** : vos clics perturberaient les tests.

À la fin, l'agent affiche le compte rendu et l'enregistre, avec les captures d'écran, dans le dossier `recettes/PROJ-123/` de votre dossier de travail : `~/recette/recettes/PROJ-123/` sous macOS et Linux, `C:\Users\<vous>\recette\recettes\PROJ-123\` sous Windows.

## 7. Ce qu'il faut observer

- [ ] L'agent a trouvé tous les scénarios du ticket, sans en inventer.
- [ ] Il a choisi le bon onglet et n'a touché à aucun autre.
- [ ] Les actions menées correspondent aux étapes des scénarios.
- [ ] Les verdicts sont justes : comparez-les avec ce que vous auriez conclu.
- [ ] Chaque écart est décrit précisément : attendu, observé, reproductibilité.
- [ ] Les captures d'écran sont dans `recettes/PROJ-123/`.
- [ ] Le compte rendu se lit bien et peut être copié tel quel dans Jira.
- [ ] Rien n'a été publié ni modifié dans Jira.
- [ ] Durée de la recette : ____ minutes. Joignez la fiche de l'étape 1 à votre retour.

## En cas de problème

| Symptôme | Cause probable | Que faire |
|---|---|---|
| OpenCode ne démarre plus après la modification du fichier de configuration | Fichier JSON invalide (virgule ou accolade manquante) | `opencode debug config` indique l'erreur : corrigez le fichier |
| La commande `/recette` n'apparaît pas | OpenCode était ouvert pendant l'installation, ou l'agent a été installé dans un autre dossier que celui qu'OpenCode lit | Quittez et relancez OpenCode. Sinon, refaites l'étape 1.2 et réinstallez avec `--config` (`-Config` sous Windows) |
| Le serveur `navigateur` n'apparaît pas dans `opencode mcp list` | Bloc collé dans un autre fichier que celui qu'OpenCode lit, ou OpenCode pas relancé | Refaites l'étape 1.3, puis relancez OpenCode |
| L'agent ne peut pas lire le ticket (outil Jira refusé) | Le nom donné à `--jira` ne correspond pas à votre serveur, ou le serveur est `mcp-atlassian` et `getJiraIssue` n'a pas été remplacé | Vérifiez le nom avec `opencode mcp list` et relancez l'étape 2 |
| L'agent ne peut pas consulter une maquette Figma (outil Figma refusé) | Le nom du serveur Figma n'est pas celui donné à l'installation, ou l'outil demandé n'est pas un outil de consultation | Vérifiez le nom avec `opencode mcp list` et relancez l'étape 2 avec `--figma` ; si un outil de lecture manque, notez son nom dans votre retour |
| Le script indique « OpenCode introuvable » | Le terminal ne trouve pas OpenCode (étape 1.1) | Relancez le script avec `--opencode 2` (`-OpenCode 2` sous Windows) |
| Le serveur Jira indique « needs authentication » | Connexion Jira non faite ou expirée | `opencode mcp auth NOM_JIRA` |
| `npx` introuvable | Node.js absent, ou pas dans le PATH | Voyez l'étape 1.5 et l'annexe |
| `npx` échoue au téléchargement (délai dépassé, `ECONNREFUSED`, erreur de certificat) | Le réseau ou le proxy de l'organisation bloque `registry.npmjs.org` | Voyez avec la DSI pour ouvrir l'accès ou obtenir la configuration du proxy |
| Windows : le serveur `navigateur` s'arrête aussitôt (« Connection closed ») | La commande du serveur ne commence pas par `cmd /c` | Dans le fichier de configuration, vérifiez que la commande du serveur `navigateur` commence par `"cmd", "/c", "npx"` |
| Windows : « l'exécution de scripts est désactivée sur ce système » en lançant `npm`, `npx` ou `opencode` | PowerShell bloque les raccourcis `.ps1` installés par npm | Tapez `npm.cmd`, `npx.cmd` ou `opencode.cmd` à la place |
| Windows : `install.ps1` « n'est pas signé numériquement » ou ne se lance pas | Lancement direct par `.\install.ps1` | Utilisez la commande `powershell -ExecutionPolicy Bypass -File …` de l'étape 2 |
| Chrome : l'agent ne se connecte pas | Débogage à distance désactivé, demande refusée, ou Chrome trop ancien | Refaites l'étape 4, puis relancez la recette |
| Edge : l'agent ne se connecte pas, ou pilote Chrome au lieu d'Edge | Extension absente, connexion non approuvée, ou option `--browser msedge` non reconnue | Vérifiez l'extension dans Edge ; si le problème persiste, notez-le dans votre retour |
| Edge : l'agent ne voit pas l'onglet | L'onglet n'a pas été sélectionné dans la page de l'extension | Relancez la recette et sélectionnez l'onglet de pré-production |
| Firefox : l'agent ne se connecte pas | Firefox lancé sans `--marionette --remote-debugging-port`, ou un autre agent déjà connecté | Fermez la fenêtre du profil `recette` et relancez-la avec la commande de l'étape 4 |
| Firefox : la pré-production bloque l'accès | Protection anti-robots qui détecte un navigateur piloté | Essayez avec Chrome ou Edge et notez-le dans votre retour |
| Le réglage de débogage ou l'ajout d'extension est bloqué | Poste géré par votre organisation | Voyez avec l'équipe qui gère les postes |
| L'agent hésite entre plusieurs onglets | Plusieurs onglets de pré-production, ou URL sans mot comme « preprod » ou « recette » | Donnez l'URL après la clé du ticket |
| L'agent ne trouve aucun scénario | Scénarios absents du ticket, ou seulement dans une pièce jointe | Copiez les scénarios dans la description du ticket |

## Désinstaller après le test

**Retirez le serveur `navigateur`** du fichier de configuration : supprimez son bloc et la virgule qui le précède, sans toucher aux serveurs Jira et Figma. Vérifiez ensuite le fichier avec `opencode debug config`.

**Supprimez les fichiers de l'agent.** Vérifiez d'abord que la variable `config` de l'étape 1.2 désigne bien le dossier de configuration (`echo "$config"` sous macOS et Linux, `$config` sous Windows).

macOS ou Linux :

```bash
rm -rf "$config/skills/recette-fonctionnelle" "$config/agents/recette.md" "$config/agents/recette.md.bak" "$config/commands/recette.md"
```

Windows :

```powershell
Remove-Item -Recurse -Force "$config\skills\recette-fonctionnelle", "$config\agents\recette.md", "$config\commands\recette.md"
```

Selon le navigateur, vous pouvez aussi désactiver le débogage à distance dans `chrome://inspect/#remote-debugging`, retirer l'extension Playwright d'Edge, ou supprimer le profil Firefox `recette` (gestionnaire de profils, ouvert avec l'option `-P` de Firefox).

## Annexe : Node.js sans droits administrateur (Windows)

Node.js existe en version portable : une archive à décompresser dans votre dossier personnel, sans installateur ni droits administrateur.

> **Vérifiez d'abord auprès de votre DSI que c'est autorisé.** Sur certains postes, la politique de sécurité interdit les logiciels non validés, même portables, ou les bloque techniquement. Regardez aussi le Centre logiciel ou le Portail d'entreprise de votre PC : Node.js y est parfois proposé en libre-service.

1. **Téléchargez Node.js.** Sur https://nodejs.org/fr/download, choisissez Windows, puis l'archive « Standalone Binary (.zip) » de la version LTS. Le fichier s'appelle `node-v<version>-win-x64.zip`.
2. **Décompressez-le** dans le dossier de vos programmes personnels :

   ```powershell
   $zip = Get-ChildItem "$HOME\Downloads\node-v*-win-x64.zip" | Sort-Object LastWriteTime | Select-Object -Last 1
   Expand-Archive -Path $zip.FullName -DestinationPath "$env:LOCALAPPDATA\Programs"
   Rename-Item "$env:LOCALAPPDATA\Programs\$($zip.BaseName)" "nodejs"
   ```

3. **Ajoutez ce dossier à votre variable PATH.** C'est votre PATH personnel : la modification ne demande pas de droits administrateur et ne touche pas aux autres comptes.

   ```powershell
   $path = [Environment]::GetEnvironmentVariable('Path', 'User')
   [Environment]::SetEnvironmentVariable('Path', "$path;$env:LOCALAPPDATA\Programs\nodejs", 'User')
   ```

4. **Fermez PowerShell, rouvrez-le**, puis vérifiez que les deux commandes répondent par un numéro de version :

   ```powershell
   node --version; npx.cmd --version
   ```

Si Windows affiche que le programme « est bloqué par votre administrateur système » ou « par une stratégie de groupe », arrêtez-vous là : votre poste interdit les programmes portables, et seule la DSI peut installer Node.js.

Pour le désinstaller, supprimez le dossier `nodejs` de `%LOCALAPPDATA%\Programs` et son entrée dans votre PATH (recherche Windows : « Modifier les variables d'environnement pour votre compte »).
