# Agents IA pour les chefs de projet IPM

Ce dépôt rassemble les agents IA développés pour les chefs de projet IPM. Chaque agent a son propre dossier, avec un README qui explique ce qu'il fait, ce qu'il lui faut et comment l'installer.

## Agents disponibles

| Agent | Usage | Harness |
|---|---|---|
| [agent-recette](agent-recette/) | Recette fonctionnelle d'un ticket Jira dans l'onglet de pré-production (Chrome, Edge ou Firefox). Rédige un compte rendu par cas de test, à lire dans le harness, sans rien publier sur Jira. | OpenCode, Claude Code |
| [agent-ticket](agent-ticket/) | Rédaction de tickets Jira (story, bug, tâche, spécification) dans le style de vos tickets d'exemple, à partir de la documentation produit et des maquettes Figma. Pose ses questions avec une recommandation avant d'écrire, n'invente rien et ne crée le ticket qu'après votre accord. | OpenCode, Claude Code |

## Télécharger

[Téléchargez le dépôt complet](https://github.com/SocialGouv/agents-ia/archive/refs/heads/main.zip), ou bouton « Code » puis « Download ZIP » sur cette page. L'archive `agents-ia-main.zip` contient un dossier par agent : décompressez-la, puis suivez le README de l'agent qui vous intéresse.

Avec git :

```bash
git clone https://github.com/SocialGouv/agents-ia.git
```

## Ajouter un agent

1. Créez un dossier à la racine du dépôt, nommé `agent-<usage>` en minuscules avec des tirets (par exemple `agent-compte-rendu`).
2. Mettez-y tous les fichiers de l'agent et un `README.md` : ce que fait l'agent, les prérequis, l'installation et les garde-fous.
3. Ajoutez une ligne au tableau « Agents disponibles » ci-dessus.

Un agent ne doit contenir aucun secret : ni jeton, ni mot de passe, ni donnée personnelle. Ce dépôt est public.
