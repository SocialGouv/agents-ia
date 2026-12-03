# Piloter l'onglet de pré-production

## Reconnaître le serveur du navigateur

Le serveur MCP s'appelle `navigateur`, quel que soit le navigateur. Ses outils indiquent lequel est installé :

| Navigateur | Serveur MCP | Outils qui le distinguent |
|---|---|---|
| Chrome | Chrome DevTools MCP | `take_snapshot`, `click`, `take_screenshot` |
| Edge (ou Chrome) | Playwright MCP, mode extension | `browser_snapshot`, `browser_click`, `browser_tabs` |
| Firefox | Firefox MCP (Mozilla) | `take_snapshot`, `click_by_uid`, `screenshot_page` |

## Correspondance des outils

Le nom complet d'un outil dépend du harness (`navigateur_click` dans OpenCode, `mcp__navigateur__click` dans Claude Code…). Les paramètres exacts figurent dans la description de chaque outil.

| Action | Chrome DevTools MCP | Playwright MCP | Firefox MCP |
|---|---|---|---|
| Lister les onglets | `list_pages` | `browser_tabs` (liste) | `list_pages` |
| Sélectionner un onglet | `select_page` (`pageId`, `bringToFront: true`) | `browser_tabs` (sélection) | `select_page` (`pageIdx`, URL ou titre) |
| Lire la page et obtenir les identifiants des éléments | `take_snapshot` | `browser_snapshot` | `take_snapshot` |
| Cliquer | `click` (`uid`) | `browser_click` (`target`) | `click_by_uid` (`uid`) |
| Saisir dans un champ, choisir dans une liste | `fill`, `fill_form` | `browser_type`, `browser_fill_form`, `browser_select_option` | `fill_by_uid`, `fill_form_by_uid` |
| Taper au clavier | `press_key`, `type_text` | `browser_press_key` | `press_key`, `type_text` |
| Survoler | `hover` | `browser_hover` | `hover_by_uid` |
| Téléverser un fichier | `upload_file` | `browser_file_upload` | `upload_file_by_uid` |
| Attendre un texte | `wait_for` | `browser_wait_for` | `wait_for` |
| Naviguer, recharger, revenir en arrière | `navigate_page` | `browser_navigate`, `browser_navigate_back` | `navigate_page`, `navigate_history` |
| Répondre à une boîte de dialogue | `handle_dialog` | `browser_handle_dialog` | `accept_dialog`, `dismiss_dialog` |
| Capture d'écran dans un fichier | `take_screenshot` (`filePath`) | `browser_take_screenshot` (`filename`) | `screenshot_page` (`saveTo`) |
| Messages de la console | `list_console_messages` | `browser_console_messages` | `list_console_messages` |
| Requêtes réseau | `list_network_requests` | `browser_network_requests` | `list_network_requests` |
| Taille d'écran, mobile | `resize_page`, `emulate` | `browser_resize` | `set_viewport_size` |
| Lire une valeur par script | `evaluate_script` | `browser_evaluate` | `evaluate_script` |

Particularités :

- **Chrome DevTools MCP** : la plupart des outils demandent le `pageId` de l'onglet choisi.
- **Playwright MCP** : un élément se désigne par la référence obtenue dans `browser_snapshot`, passée dans `target`. Renseigne aussi `element` avec une description lisible, par exemple « bouton Enregistrer ».
- **Firefox MCP** : `take_snapshot` limite sa sortie à 100 lignes par défaut ; augmente `maxLines` si la page est longue. Firefox n'accepte qu'un client à la fois.

## Choisir l'onglet

1. Liste les onglets ouverts. Ne regarde que leur URL et leur titre ; n'ouvre pas les autres onglets.
2. Cherche l'onglet de pré-production, dans cet ordre :
   1. l'URL donnée par l'utilisateur avec la commande ;
   2. une URL de pré-production citée dans le ticket (champ Environnement, description : « URL de recette », « preprod »…) ;
   3. les onglets dont l'URL contient un marqueur d'environnement : `preprod`, `pre-prod`, `ppd`, `recette`, `rec.`, `staging`, `stg`, `qualif`, `qa`, `uat`, `integ`, `demo`, `test`.
3. S'il y a exactement un candidat, sélectionne-le et mets-le au premier plan.
4. S'il n'y en a aucun, ou plusieurs, demande à l'utilisateur. Présente-lui seulement les candidats (titre et domaine) et ne choisis jamais au hasard.
5. Lis la page sélectionnée pour confirmer qu'il s'agit de la bonne application et que la session est ouverte. Si la page de connexion s'affiche, applique la règle sur les identifiants du SKILL.

Avec Playwright MCP (Edge), tu ne vois que les onglets que l'utilisateur a partagés dans la page de connexion de l'extension. Si tu n'as reçu qu'un onglet vide et que tu connais l'URL de la pré-production, ouvre-la dans cet onglet. Sinon, demande à l'utilisateur de partager l'onglet de pré-production.

## Si la connexion au navigateur échoue

Explique à l'utilisateur quoi vérifier, selon son navigateur (le README détaille chaque point) :

- **Chrome** : Chrome 144 ou plus récent est ouvert ; le débogage à distance est activé dans `chrome://inspect/#remote-debugging` ; la demande d'autorisation de Chrome a été acceptée.
- **Edge** : l'extension Playwright est installée dans Edge ; la page de connexion de l'extension a été validée, avec l'onglet de pré-production sélectionné.
- **Firefox** : Firefox a été lancé avec le profil de recette et les options `--marionette --remote-debugging-port` ; aucun autre agent n'y est déjà connecté.

## Bonnes pratiques

- **Relis la page avant chaque action.** Les identifiants d'éléments changent après une navigation ou une mise à jour de l'affichage.
- **Repère les éléments par leur nom accessible** : libellé, texte du bouton, titre. Si un élément visible à l'écran n'apparaît pas dans la lecture de la page, signale-le en observation : c'est souvent un défaut d'accessibilité.
- **Attends un état explicite** (un texte qui apparaît, un indicateur de chargement qui disparaît) plutôt qu'un délai fixe.
- **Passe par l'interface, comme un utilisateur.** N'utilise pas de script pour modifier la page, forcer une valeur ou cliquer sur un élément caché. Un script ne sert qu'à lire une information.
- **Captures d'écran.** Enregistre-les dans un fichier, sous `recettes/<CLE>/`, avec un chemin relatif au dossier de travail. N'affiche une capture dans la conversation que si tu as besoin d'en juger le rendu visuel.
- **Ne touche pas au navigateur lui-même** : pas d'effacement des cookies ou du stockage, pas de changement de réglages, pas d'installation d'extension.
- **Session expirée** : demande à l'utilisateur de se reconnecter dans l'onglet, puis reprends au début du cas en cours.
- **Requêtes réseau** : dans le compte rendu, cite la méthode, le chemin et le code de retour. Retire les paramètres de requête, les jetons et les données personnelles.
