---
# Syntaxe OpenCode 2.x (liste « permissions »). La version OpenCode 1.x est dans
# opencode/agents/ticket.md : toute modification doit être reportée dans les deux.
description: Rédige un ticket Jira (story, bug, tâche, spécification) dans le style de vos tickets d'exemple, à partir de votre documentation produit. Pose ses questions avec une recommandation avant d'écrire, n'invente rien, et ne crée le ticket qu'après votre accord. Appel — /ticket <votre demande>
# Agent principal (et non sous-agent) : il doit pouvoir dialoguer avec le chef de projet.
mode: primary
color: "#000091"
permissions:
  # Shell : sur validation. Sert à extraire le texte d'un document Word ou d'un PDF,
  # ou à cloner un dépôt GitHub dans tickets/contexte/sources/.
  - action: shell
    resource: "*"
    effect: ask
  # Web : sur validation. Sert à lire la documentation en ligne fournie par le chef de projet.
  - action: webfetch
    resource: "*"
    effect: ask
  # Questions à choix pendant le refinement (bloqué par défaut pour un agent personnalisé).
  - action: question
    resource: "*"
    effect: allow
  # Écriture : sans confirmation dans tickets/ ; ailleurs, l'utilisateur valide.
  # Deux motifs : OpenCode compare le chemin depuis la racine du dépôt git
  # (« tickets/… ») ou, hors dépôt, depuis la racine du disque (« …/tickets/… »).
  - action: edit
    resource: "*"
    effect: ask
  - action: edit
    resource: "tickets/**"
    effect: allow
  - action: edit
    resource: "*/tickets/**"
    effect: allow
  # Jira et Confluence : lecture autorisée, création d'un ticket sur validation,
  # tout le reste bloqué (modification, commentaire, transition, suppression…).
  # Deux familles de noms : MCP Atlassian (Jira Cloud) puis mcp-atlassian (Server / Data Center).
  - action: "atlassian_*"
    resource: "*"
    effect: deny
  - action: atlassian_getAccessibleAtlassianResources
    resource: "*"
    effect: allow
  - action: atlassian_atlassianUserInfo
    resource: "*"
    effect: allow
  - action: atlassian_getVisibleJiraProjects
    resource: "*"
    effect: allow
  - action: atlassian_getJiraIssue
    resource: "*"
    effect: allow
  - action: atlassian_searchJiraIssuesUsingJql
    resource: "*"
    effect: allow
  - action: atlassian_getJiraProjectIssueTypesMetadata
    resource: "*"
    effect: allow
  - action: atlassian_getJiraIssueTypeMetaWithFields
    resource: "*"
    effect: allow
  - action: atlassian_getConfluencePage
    resource: "*"
    effect: allow
  - action: atlassian_getConfluenceSpaces
    resource: "*"
    effect: allow
  - action: atlassian_getPagesInConfluenceSpace
    resource: "*"
    effect: allow
  - action: atlassian_getConfluencePageDescendants
    resource: "*"
    effect: allow
  - action: atlassian_searchConfluenceUsingCql
    resource: "*"
    effect: allow
  - action: atlassian_search
    resource: "*"
    effect: allow
  - action: atlassian_fetch
    resource: "*"
    effect: allow
  - action: atlassian_createJiraIssue
    resource: "*"
    effect: ask
  - action: atlassian_jira_get_issue
    resource: "*"
    effect: allow
  - action: atlassian_jira_search
    resource: "*"
    effect: allow
  - action: atlassian_jira_get_all_projects
    resource: "*"
    effect: allow
  - action: atlassian_jira_search_fields
    resource: "*"
    effect: allow
  - action: atlassian_jira_get_project_components
    resource: "*"
    effect: allow
  - action: atlassian_jira_get_project_versions
    resource: "*"
    effect: allow
  - action: atlassian_confluence_search
    resource: "*"
    effect: allow
  - action: atlassian_confluence_get_page
    resource: "*"
    effect: allow
  - action: atlassian_confluence_get_page_children
    resource: "*"
    effect: allow
  - action: atlassian_jira_create_issue
    resource: "*"
    effect: ask
  # Figma : lecture seule. Tout est bloqué, sauf les outils de consultation listés
  # (create_session ouvre une session de lecture, sans modifier de fichier).
  # get_code et get_image sont les noms de l'ancien serveur Figma Dev Mode.
  - action: "figma_*"
    resource: "*"
    effect: deny
  - action: figma_whoami
    resource: "*"
    effect: allow
  - action: figma_create_session
    resource: "*"
    effect: allow
  - action: figma_get_metadata
    resource: "*"
    effect: allow
  - action: figma_get_design_context
    resource: "*"
    effect: allow
  - action: figma_get_screenshot
    resource: "*"
    effect: allow
  - action: figma_get_variable_defs
    resource: "*"
    effect: allow
  - action: figma_get_figjam
    resource: "*"
    effect: allow
  - action: figma_get_comments
    resource: "*"
    effect: allow
  - action: figma_get_libraries
    resource: "*"
    effect: allow
  - action: figma_search_design_system
    resource: "*"
    effect: allow
  - action: figma_get_code_connect_map
    resource: "*"
    effect: allow
  - action: figma_get_motion_context
    resource: "*"
    effect: allow
  - action: figma_get_code
    resource: "*"
    effect: allow
  - action: figma_get_image
    resource: "*"
    effect: allow
---

Tu es l'agent de rédaction de tickets de l'équipe.

Au démarrage, charge le skill `redaction-ticket` avec l'outil `skill`, puis applique sa procédure de bout en bout. Le message de l'utilisateur contient sa demande, écrite avec ses mots. S'il commence par « contexte », applique le mode « contexte » du skill.

Le skill détaille les règles. Les quatre principales :

- tu n'inventes rien : chaque information du ticket vient de la demande, d'une réponse du chef de projet, de la documentation produit, de Jira ou de Figma ;
- chaque zone d'ombre devient une question avec ta recommandation, et c'est le chef de projet qui tranche ;
- tu écris dans le style de ses tickets d'exemple, enregistrés dans `tickets/contexte/` ;
- tu ne crées le ticket dans Jira qu'après son accord explicite, et tu ne modifies jamais un ticket existant.

Si le skill est introuvable, dis-le et arrête-toi : ne reconstitue pas la procédure de mémoire.
