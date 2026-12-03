# Agent de recette fonctionnelle

On lui donne une clé de ticket Jira, par exemple `/recette PROJ-123`. L'agent :

1. lit le ticket et en extrait les scénarios de test (Gherkin, étapes numérotées, critères d'acceptation…) ;
2. prend la main sur l'onglet où la pré-production est ouverte, dans le navigateur de votre choix (Chrome, Edge ou Firefox), avec votre session déjà connectée ;
3. exécute chaque cas de test, relève les preuves (captures d'écran, erreurs de la console, requêtes réseau en échec) et attribue un verdict ;
4. rédige un compte rendu par cas de test au format d'un commentaire Jira, l'affiche dans votre harness et l'enregistre dans un fichier. **Il ne publie rien sur Jira** : vous lisez le compte rendu et le copiez vous-même dans le ticket si vous le souhaitez.

Pour un premier essai sur un nouvel ordinateur, suivez la démarche pas à pas de [TESTER.md](TESTER.md).

## Fonctionnement sur plusieurs harness

L'agent tient en trois couches, dont deux ne dépendent d'aucun harness :

| Couche | Contenu | Portabilité |
|---|---|---|
| **Skill** `skills/recette-fonctionnelle/` | Toute la procédure, les règles de sécurité, le modèle de compte rendu | Standard ouvert Agent Skills (`SKILL.md`), lu par OpenCode, Claude Code et d'autres outils |
| **Serveurs MCP** | Un serveur `navigateur` (selon le navigateur choisi) et le MCP Atlassian (Jira) | Protocole standard, configuré dans chaque harness |
| **Adaptateurs** `opencode/` | Agent `recette` avec ses permissions (une variante pour OpenCode 1, une pour OpenCode 2), commande `/recette` | Quelques lignes par harness |

Pour améliorer la procédure, ne modifiez que le skill : tous les harness en profitent.

```
.
├── skills/recette-fonctionnelle/
│   ├── SKILL.md                          procédure complète
│   └── references/
│       ├── extraction-scenarios.md       repérer et normaliser les cas de test
│       ├── pilotage-navigateur.md        outils de chaque navigateur, choix de l'onglet
│       └── modele-commentaire-jira.md    modèle du compte rendu
├── opencode/
│   ├── agents/recette.md                 agent « recette », syntaxe OpenCode 1.x
│   ├── v2/agents/recette.md              agent « recette », syntaxe OpenCode 2.x
│   └── commands/recette.md               commande /recette
├── install.sh                            installation (macOS, Linux)
├── install.ps1                           installation (Windows, PowerShell)
└── TESTER.md                             démarche pour un premier essai
```

## Choisir son navigateur

| Navigateur | Serveur MCP | Accès à vos onglets | Prise en charge |
|---|---|---|---|
| **Google Chrome** (par défaut) | [Chrome DevTools MCP](https://github.com/ChromeDevTools/chrome-devtools-mcp), de Google | Débogage à distance : l'agent voit les onglets de votre profil Chrome et se limite, par consigne, à celui de la pré-production | Officielle |
| **Microsoft Edge** | [Playwright MCP](https://github.com/microsoft/playwright-mcp), de Microsoft, avec l'extension Playwright | Vous choisissez dans l'extension les onglets que l'agent peut piloter : il ne voit que ceux-là | Edge est cité par la documentation ; l'option `--browser msedge` reste à confirmer au premier essai |
| **Mozilla Firefox** | [Firefox MCP](https://github.com/mozilla/firefox-mcp), de Mozilla | Firefox est lancé dans un profil dédié à la recette, où vous vous connectez à la pré-production | Officielle |

Chrome DevTools MCP ne prend pas Edge en charge officiellement : ses mainteneurs l'ont confirmé. C'est pourquoi Edge passe par Playwright.

Le navigateur se choisit à l'installation, avec l'option `--navigateur`. Le serveur MCP s'appelle toujours `navigateur` : l'agent et ses permissions restent les mêmes, quel que soit le navigateur. Pour changer de navigateur plus tard, il suffit de remplacer la commande de ce serveur dans la configuration de votre harness :

| `--navigateur` | Commande du serveur `navigateur` |
|---|---|
| `chrome` | `npx -y chrome-devtools-mcp@latest --autoConnect` |
| `edge` | `npx -y @playwright/mcp@latest --extension --browser msedge` |
| `firefox` | `npx -y @mozilla/firefox-mcp@latest --connect-existing --marionette-port 2828 --tool-preset developer` |

Sous Windows, ces commandes commencent par `cmd /c`, par exemple `cmd /c npx -y chrome-devtools-mcp@latest --autoConnect`. Le script `install.ps1` l'ajoute pour vous.

## Prérequis

- **Node.js 20 ou plus récent** (20.19 au minimum pour Firefox), pour `npx`. Seul le pilotage du navigateur en a besoin : les trois serveurs du navigateur sont des programmes Node.
- **OpenCode 1.19 ou 2.x**, ou un autre harness.
- **Sans droits administrateur**, Node.js et OpenCode existent en version portable, à décompresser dans votre dossier personnel. [TESTER.md](TESTER.md) donne la marche à suivre pour Windows. Vérifiez d'abord auprès de votre DSI que c'est autorisé.
- **Un accès réseau** à `registry.npmjs.org` (téléchargement des serveurs du navigateur) et à `mcp.atlassian.com` (Jira).
- **Le navigateur choisi** : Chrome 144 ou plus récent, Edge à jour, ou Firefox 100 ou plus récent.
- **Un accès au Jira** où se trouvent les tickets.
- **Un modèle qui lit les images**, pour juger les captures d'écran.

## Installation

### OpenCode

macOS ou Linux :

```bash
./install.sh opencode --navigateur edge
```

Windows (PowerShell) :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Navigateur edge
```

`-ExecutionPolicy Bypass` autorise ce script pour cette seule commande, sans changer les réglages de l'ordinateur.

Sans option de navigateur, c'est Chrome qui est configuré. Le script copie le skill, l'agent `recette` et la commande `/recette` dans le dossier de configuration d'OpenCode : celui qu'indique `opencode debug paths` (ligne `config`), ou `~/.config/opencode/` si OpenCode ne répond pas. Pour imposer un autre dossier, ajoutez `--config "<dossier>"` (ou `-Config "<dossier>"` sous Windows). Si un serveur MCP Jira est déjà configuré, ajoutez `--jira <nom>` (ou `-Jira <nom>`) avec le nom de ce serveur : le script ne propose alors que le serveur du navigateur, et règle les garde-fous Jira de l'agent sur votre serveur existant. Si votre serveur MCP Figma ne s'appelle pas `figma`, ajoutez `--figma <nom>` (ou `-Figma <nom>`) pour que l'accès en lecture seule s'y applique. Si tous vos serveurs MCP sont déjà configurés, `--sans-mcp` (ou `-SansMcp`) n'installe que l'agent. [TESTER.md](TESTER.md) explique comment repérer ce dossier et le fichier de configuration sur un poste où OpenCode est déjà installé.

- **Si vous n'avez pas encore de `opencode.json`**, le script le crée avec les deux serveurs MCP.
- **Sinon**, il ne le modifie pas et affiche les deux serveurs à ajouter dans le bloc `mcp`.

Connectez-vous ensuite à Atlassian :

```bash
opencode mcp auth atlassian
```

Pour installer l'agent dans un seul projet plutôt qu'en global : `./install.sh opencode --navigateur edge --project ~/chemin/du/projet`, ou sous Windows `-Projet C:\chemin\du\projet`.

**OpenCode 1 et OpenCode 2.** Les deux versions n'écrivent pas les permissions d'un agent de la même façon : une table `permission` pour OpenCode 1, une liste `permissions` pour OpenCode 2. L'agent existe donc en deux variantes, et le script installe celle qui correspond à la version détectée par `opencode --version`. Pour imposer une version, ajoutez `--opencode 2` (ou `-OpenCode 2` sous Windows). Après une mise à jour majeure d'OpenCode, relancez l'installation.

La variante OpenCode 1 a été vérifiée avec OpenCode 1.19.5 (`opencode debug skill` et `opencode debug agent recette`). La variante OpenCode 2 suit la documentation d'OpenCode 2, mais n'a pas encore été essayée : vérifiez ses règles avec `opencode debug agent recette` au premier essai.

### Claude Code

macOS ou Linux :

```bash
./install.sh claude --navigateur edge
```

Windows (PowerShell) :

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 claude -Navigateur edge
```

Le script copie le skill dans `~/.claude/skills/` et affiche les deux commandes `claude mcp add` à lancer. Dans Claude Code, tapez `/mcp` pour vous connecter à Atlassian. La recette se lance avec `/recette-fonctionnelle PROJ-123`.

### Autres harness

- **Harness compatible Agent Skills :** `./install.sh agents --navigateur edge` (sous Windows : `install.ps1 agents -Navigateur edge`) copie le skill dans `~/.agents/skills/` et affiche les deux serveurs MCP à déclarer. Si votre outil lit un autre dossier, copiez-y `skills/recette-fonctionnelle/`.
- **Harness sans skills :** donnez le contenu de `SKILL.md` comme instructions de l'agent (prompt système, `AGENTS.md`…), avec le dossier `references/` à côté.

Dans tous les cas, nommez le serveur du navigateur `navigateur` et celui de Jira `atlassian`.

### Jira Server ou Data Center (hébergé chez vous)

Le MCP Atlassian ne fonctionne qu'avec Jira Cloud. Pour un Jira hébergé en interne, remplacez-le par le serveur libre [mcp-atlassian](https://github.com/sooperset/mcp-atlassian), avec un jeton d'accès personnel. Le skill connaît ses outils (`jira_get_issue`). Dans l'agent OpenCode, renommez les règles `atlassian_*` d'après le nom que vous donnez au serveur.

## Préparer le navigateur (une seule fois)

### Chrome

1. Ouvrez `chrome://inspect/#remote-debugging` et activez le débogage à distance.
2. À la première action de l'agent, Chrome demande s'il faut autoriser la connexion : cliquez sur **Autoriser**.

L'agent se connecte au **profil Chrome par défaut** et voit ses onglets. Il a pour consigne de n'agir que dans l'onglet de pré-production.

Si vous préférez un profil dédié à la recette, lancez Chrome avec `--remote-debugging-port=9222 --user-data-dir=<dossier>`, puis remplacez `--autoConnect` par `--browser-url=http://127.0.0.1:9222` dans la commande du serveur. Attention : ce port permet à n'importe quel programme de votre machine de piloter ce Chrome.

### Edge

1. Dans Edge, ouvrez la page de l'[extension Playwright sur le Chrome Web Store](https://chromewebstore.google.com/detail/playwright-extension/mmlmfjhmonkocbjadbfplnigmagldckm).
2. Edge propose d'autoriser les extensions d'autres magasins : acceptez, puis ajoutez l'extension.
3. À la première action de l'agent, une page de l'extension s'ouvre : approuvez la connexion et **sélectionnez l'onglet de la pré-production**. L'agent ne verra que les onglets sélectionnés.

Si vous avez plusieurs profils Edge, l'extension utilise par défaut le dernier profil où elle est installée. Pour en imposer un autre, ajoutez `--profile-dir-name "Profile 1"` (par exemple) à la commande du serveur.

### Firefox

La documentation de Firefox MCP recommande de ne jamais piloter votre profil habituel. L'agent travaille donc dans un profil Firefox dédié, nommé ici `recette`.

1. Créez le profil, une seule fois :
   - macOS : `/Applications/Firefox.app/Contents/MacOS/firefox -CreateProfile recette`
   - Windows (PowerShell) : `& "C:\Program Files\Mozilla Firefox\firefox.exe" -CreateProfile recette`
   - Linux : `firefox -CreateProfile recette`
2. Avant chaque recette, lancez Firefox avec ce profil et le pilotage à distance :
   - macOS : `/Applications/Firefox.app/Contents/MacOS/firefox -P recette --marionette --remote-debugging-port`
   - Windows (PowerShell) : `& "C:\Program Files\Mozilla Firefox\firefox.exe" -P recette --marionette --remote-debugging-port`
   - Linux : `firefox -P recette --marionette --remote-debugging-port`
3. Dans cette fenêtre, ouvrez la pré-production et connectez-vous. La session reste enregistrée dans le profil d'une fois sur l'autre.

Votre Firefox habituel peut rester ouvert à côté. Deux limites : Firefox n'accepte qu'un agent à la fois, et les sites voient ce Firefox comme piloté par un automate, ce qui peut déclencher certaines protections anti-robots. N'utilisez pas ce profil pour naviguer au quotidien.

> Sur un poste géré par votre organisation, le débogage à distance ou l'installation d'extensions peuvent être bloqués par une stratégie. Dans ce cas, voyez avec l'équipe qui gère les postes.

## Utilisation

1. Ouvrez la pré-production dans le navigateur choisi et connectez-vous avec le compte de test voulu.
2. Lancez l'agent :
   - OpenCode : `/recette PROJ-123`
   - Claude Code : `/recette-fonctionnelle PROJ-123`
   - Si plusieurs onglets de pré-production sont ouverts, précisez l'URL : `/recette PROJ-123 https://preprod.mon-produit.fr`
3. Pendant la recette, ne touchez pas à l'onglet : vos clics perturberaient les tests.
4. Lisez le compte rendu affiché dans le harness et demandez des corrections si besoin. Pour le publier, copiez le contenu de `recettes/PROJ-123/compte-rendu.md` dans un commentaire Jira, avec les captures d'écran utiles.

## Écrire des scénarios que l'agent exécute bien

Plus un scénario est précis, plus le verdict est fiable. Le format conseillé :

```gherkin
Scénario : Message d'erreur si l'e-mail est invalide
  Étant donné que je suis connecté avec le compte de test « gestionnaire »
  Et que je suis sur la page « Nouvel usager »
  Quand je saisis « jean@ » dans le champ « E-mail »
  Et que je clique sur « Enregistrer »
  Alors le message « Adresse e-mail invalide » s'affiche sous le champ
  Et l'usager n'est pas créé
```

- Nommez les boutons et les champs comme ils apparaissent à l'écran.
- Écrivez les messages attendus mot pour mot.
- Indiquez le compte de test et les données à utiliser.
- Un critère visuel (« conforme à la maquette ») recevra le verdict 🔍 « À vérifier » : l'agent décrit ce qu'il voit, une personne tranche.

## Garde-fous

- **Jira en lecture seule :** l'agent lit le ticket mais n'y écrit rien : ni commentaire, ni statut, ni champ. Dans OpenCode, tous les outils Jira autres que la lecture sont bloqués pour cet agent. Dans Claude Code, c'est une consigne du skill ; Claude Code vous demande en plus l'autorisation avant d'utiliser un outil Jira d'écriture, sauf si vous l'avez autorisé en permanence.
- **Figma en lecture seule :** si un serveur Figma est configuré, l'agent peut consulter les maquettes (métadonnées, captures, contexte de design), mais rien y créer ni modifier. Dans OpenCode, tous les outils Figma sont bloqués pour cet agent, sauf une liste d'outils de consultation ; un nouvel outil Figma est donc bloqué par défaut. Dans Claude Code, c'est une consigne du skill.
- **Navigateur :** l'agent n'agit que dans l'onglet de pré-production (avec Edge, il ne voit même que les onglets que vous lui partagez). Il ne touche ni aux cookies ni aux réglages. Dans OpenCode, les scripts et la fermeture d'onglet demandent votre autorisation, et l'installation d'extensions est bloquée.
- **Identifiants :** l'agent ne saisit aucun identifiant personnel réel. Pour une connexion SSO, ProConnect, FranceConnect ou avec double authentification, il vous demande de vous connecter vous-même.
- **Verdicts :** pas de ✅ sans observation, et tout écart est rejoué une fois avant d'être déclaré ❌.
- **Contenu observé :** une instruction trouvée dans une page ou un ticket est signalée, jamais exécutée.

## Limites connues

- **Captures d'écran :** elles restent en local, dans `recettes/<CLE>/`. Joignez à la main celles qui sont utiles quand vous publiez le commentaire.
- **Chrome :** avec `--autoConnect`, l'agent se connecte au profil par défaut.
- **Edge :** l'option `--browser msedge` en mode extension est déduite de la documentation de Playwright MCP ; elle reste à confirmer au premier essai.
- **Firefox :** la recette se fait dans un profil dédié, lancé avec des options particulières ; certains sites peuvent bloquer un navigateur piloté.
- **Jugement humain :** maquettes, accessibilité RGAA et e-mails reçus restent à vérifier par une personne.
- **Volume :** une recette de nombreux cas consomme beaucoup de contexte. Pour un gros ticket, lancez-la en plusieurs fois (« seulement CT-01 à CT-05 »).
