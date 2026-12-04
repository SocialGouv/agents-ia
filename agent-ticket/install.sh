#!/usr/bin/env bash
# Installe l'agent de rédaction de tickets Jira pour un ou plusieurs harness.
#
# Usage :
#   ./install.sh opencode                              # OpenCode (version détectée)
#   ./install.sh opencode --jira jira                  # Jira déjà configuré (serveur « jira »)
#   ./install.sh opencode --jira mcp-atlassian --figma "Figma Desktop"
#                                                      # vos serveurs MCP portent d'autres noms
#   ./install.sh claude                                # Claude Code
#   ./install.sh all                                   # OpenCode et Claude Code
#   ./install.sh agents                                # dossier partagé ~/.agents/skills
#   ./install.sh opencode --projet ~/code/mon-produit  # dans un projet plutôt qu'en global
#   ./install.sh opencode --opencode 2                 # force la syntaxe OpenCode 2
#   ./install.sh opencode --config ~/.config/opencode  # impose le dossier de configuration
#   ./install.sh opencode --sans-mcp                   # agent seul : serveurs MCP déjà configurés
#   ./install.sh all --desinstaller                    # retire l'agent d'OpenCode et de Claude Code
#
# --jira NOM : un serveur MCP Jira existe déjà sous ce nom. Le script n'en propose alors
#   aucun et règle sur ce serveur les garde-fous Jira de l'agent (OpenCode) et la liste
#   des outils autorisés du skill (Claude Code).
# --figma NOM : nom du serveur MCP Figma, s'il ne s'appelle pas « figma ». L'agent n'a
#   accès à Figma qu'en lecture. Le script ne configure pas de serveur Figma.
# --project DOSSIER (ou --projet) : installe dans ce projet plutôt qu'en global.
# --desinstaller : retire le skill, l'agent et les commandes installés par ce script
#   (même cible, mêmes --project et --config). La configuration MCP et vos dossiers
#   tickets/ ne sont jamais touchés.
# Version d'OpenCode : détectée avec « opencode --version », sinon 1.
# Dossier de configuration : celui qu'indique « opencode debug paths », sinon ~/.config/opencode.
# Le script copie les fichiers de l'agent. Il ne modifie jamais un fichier de
# configuration existant : il affiche le bloc MCP à y ajouter.

set -euo pipefail

SOURCE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL="redaction-ticket"
AGENT="ticket"
ATLASSIAN_URL="https://mcp.atlassian.com/v2/mcp"

usage() {
  awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
  exit 1
}

[ $# -ge 1 ] || usage
TARGET="$1"; shift
case "$TARGET" in
  opencode|claude|agents|all) ;;
  *) usage ;;
esac
PROJECT=""
OC_VERSION=""
OC_CONFIG=""
SANS_MCP=0
DESINSTALLER=0
JIRA=""
FIGMA=""
while [ $# -gt 0 ]; do
  case "$1" in
    --sans-mcp)         SANS_MCP=1; shift ;;
    --desinstaller)     DESINSTALLER=1; shift ;;
    --jira)             JIRA="${2:?--jira attend le nom du serveur MCP Jira}"; shift 2 ;;
    --figma)            FIGMA="${2:?--figma attend le nom du serveur MCP Figma}"; shift 2 ;;
    --config)           OC_CONFIG="${2:?--config attend un dossier}"; shift 2 ;;
    --project|--projet) PROJECT="${2:?$1 attend un dossier}"; shift 2 ;;
    --opencode)         OC_VERSION="${2:?--opencode attend 1 ou 2}"; shift 2 ;;
    *) usage ;;
  esac
done
case "$OC_VERSION" in
  ""|1|2) ;;
  *) echo "Version d'OpenCode inconnue : $OC_VERSION (valeurs possibles : 1, 2)" >&2; exit 1 ;;
esac
if [ -n "$PROJECT" ]; then
  [ -d "$PROJECT" ] || { echo "Dossier introuvable : $PROJECT" >&2; exit 1; }
  PROJECT="$(cd "$PROJECT" && pwd)"
fi
if [ "$DESINSTALLER" -eq 0 ] && [ ! -f "$SOURCE/skills/$SKILL/SKILL.md" ]; then
  echo "Fichier introuvable : $SOURCE/skills/$SKILL/SKILL.md" >&2
  exit 1
fi
# OpenCode nomme les outils « <serveur>_<outil> », et Claude Code « mcp__<serveur>__<outil> »,
# en remplaçant par « _ » tout caractère autre qu'une lettre, un chiffre, « - » ou « _ ».
JIRA_ID="$(printf '%s' "${JIRA:-atlassian}" | sed 's/[^A-Za-z0-9_-]/_/g')"
FIGMA_ID="$(printf '%s' "${FIGMA:-figma}" | sed 's/[^A-Za-z0-9_-]/_/g')"

opencode_base() { # dossier où OpenCode lit skills/, agents/ et commands/
  local base
  if [ -n "$PROJECT" ]; then
    base="$PROJECT/.opencode"
  elif [ -n "$OC_CONFIG" ]; then
    base="$OC_CONFIG"
  else
    base="$(opencode debug paths 2>/dev/null | sed -n 's/^config[[:space:]]*//p' | head -1 || true)"
    [ -n "$base" ] || base="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
  fi
  printf '%s\n' "$base"
}

claude_base() {
  if [ -n "$PROJECT" ]; then echo "$PROJECT/.claude"; else echo "$HOME/.claude"; fi
}

agents_base() {
  if [ -n "$PROJECT" ]; then echo "$PROJECT/.agents/skills"; else echo "$HOME/.agents/skills"; fi
}

syntaxe_opencode() { # $1 = version majeure ; 1 pour OpenCode 1.x et avant, 2 au-delà
  if [ "$1" -ge 2 ]; then echo 2; else echo 1; fi
}

opencode_config_existante() { # $1 = dossier de base ; affiche le premier fichier de configuration trouvé
  local f
  if [ -n "$PROJECT" ]; then
    set -- "$PROJECT/opencode.json" "$PROJECT/opencode.jsonc" "$1/opencode.json" "$1/opencode.jsonc"
  else
    set -- "$1/opencode.json" "$1/opencode.jsonc" "$1/config.json"
  fi
  for f in "$@"; do
    if [ -e "$f" ]; then printf '%s\n' "$f"; return 0; fi
  done
  return 0
}

opencode_servers() { # $1 = indentation
  local i="$1"
  printf '%s"atlassian": {\n%s  "type": "remote",\n%s  "url": "%s"\n%s}\n' \
    "$i" "$i" "$i" "$ATLASSIAN_URL" "$i"
}

opencode_config() { # $1 = version majeure d'OpenCode
  # OpenCode 1.x : chaque serveur est une entrée du bloc « mcp ».
  # OpenCode 2.x : les serveurs sont regroupés dans « mcp » > « servers ».
  if [ "$1" -ge 2 ]; then
    cat <<EOF
{
  "\$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
$(opencode_servers "      ")
    }
  }
}
EOF
  else
    cat <<EOF
{
  "\$schema": "https://opencode.ai/config.json",
  "mcp": {
$(opencode_servers "    ")
  }
}
EOF
  fi
}

claude_config() {
  cat <<EOF
{
  "mcpServers": {
    "atlassian": {
      "type": "http",
      "url": "$ATLASSIAN_URL"
    }
  }
}
EOF
}

copy_skill() { # $1 = dossier « skills » de destination
  mkdir -p "$1"
  rm -rf "${1:?}/$SKILL"
  cp -R "$SOURCE/skills/$SKILL" "$1/$SKILL"
  echo "  skill    → $1/$SKILL"
}

renommer_outils_claude() { # $1 = SKILL.md installé
  # La ligne « allowed-tools » du skill cite les outils « mcp__atlassian__* » et
  # « mcp__figma__* » : on les règle sur vos noms de serveurs, dans la copie installée.
  local f="$1"
  [ -f "$f" ] || return 0
  if [ -n "$JIRA" ]; then
    sed "s/mcp__atlassian__/mcp__${JIRA_ID}__/g" "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  fi
  if [ -n "$FIGMA" ]; then
    sed "s/mcp__figma__/mcp__${FIGMA_ID}__/g" "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  fi
}

retirer() { # $1 = fichier ou dossier installé par ce script
  if [ -e "$1" ] || [ -L "$1" ]; then
    rm -rf "${1:?}"
    echo "  supprimé : $1"
  else
    echo "  absent   : $1"
  fi
}

install_opencode() {
  local base config existante detectee major agent_src f
  base="$(opencode_base)"
  if [ -n "$PROJECT" ]; then config="$PROJECT/opencode.json"; else config="$base/opencode.json"; fi
  detectee="$(opencode --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)"
  major="${OC_VERSION:-$detectee}"
  echo "OpenCode :"
  if [ -z "$major" ]; then
    major=1
    echo "  OpenCode introuvable : agent installé pour OpenCode 1.x."
    echo "  Si vous utilisez OpenCode 2, relancez avec --opencode 2."
  elif [ -n "$OC_VERSION" ] && [ -n "$detectee" ] && [ "$(syntaxe_opencode "$detectee")" != "$OC_VERSION" ]; then
    # OpenCode 1 lit sans erreur un agent écrit pour OpenCode 2, mais en ignore les permissions.
    echo "  Attention : « opencode --version » indique OpenCode $detectee.x, mais vous imposez la"
    echo "  syntaxe OpenCode $OC_VERSION.x. Une version d'OpenCode peut ignorer, sans erreur, les"
    echo "  garde-fous écrits pour l'autre : vérifiez-les avec « opencode debug agent $AGENT »."
  fi
  if [ "$major" -ge 2 ]; then
    agent_src="$SOURCE/opencode/v2/agents/$AGENT.md"
  else
    agent_src="$SOURCE/opencode/agents/$AGENT.md"
  fi
  copy_skill "$base/skills"
  mkdir -p "$base/agents" "$base/commands"
  # Les garde-fous visent les serveurs « atlassian » et « figma » : on les règle sur vos noms.
  sed -e "s/atlassian_/${JIRA_ID}_/g" -e "s/figma_/${FIGMA_ID}_/g" "$agent_src" > "$base/agents/$AGENT.md"
  echo "  agent    → $base/agents/$AGENT.md (syntaxe OpenCode $major.x)"
  echo "             Jira : lecture, création sur validation (outils ${JIRA_ID}_*) ;"
  echo "             Figma : lecture seule (outils ${FIGMA_ID}_*)"
  for f in "$SOURCE"/opencode/commands/*.md; do
    [ -e "$f" ] || continue
    cp "$f" "$base/commands/"
    echo "  commande → $base/commands/$(basename "$f")"
  done
  if [ "$SANS_MCP" -eq 1 ]; then
    echo "  config   : non modifiée (--sans-mcp), vos serveurs MCP sont conservés."
    return
  fi
  if [ -n "$JIRA" ]; then
    echo "  config   : non modifiée, l'agent utilise votre serveur Jira « $JIRA »."
    return
  fi
  existante="$(opencode_config_existante "$base")"
  if [ -z "$existante" ]; then
    mkdir -p "$(dirname "$config")"
    opencode_config "$major" > "$config"
    echo "  config   → $config (créée avec le serveur MCP atlassian)"
  else
    echo "  config   : $existante existe déjà, il n'a pas été modifié."
    echo "  Ajoutez ce qui suit dans son bloc \"mcp\" (ou \"mcp\" > \"servers\" si votre"
    echo "  fichier l'utilise). Si un serveur Jira y figure déjà, relancez plutôt avec --jira NOM :"
    echo
    opencode_servers "    "
    echo
  fi
  echo "  Ensuite  : opencode mcp auth atlassian"
}

install_claude() {
  local base outils=""
  base="$(claude_base)"
  echo "Claude Code :"
  copy_skill "$base/skills"
  renommer_outils_claude "$base/skills/$SKILL/SKILL.md"
  [ -z "$JIRA" ] || outils="Jira : outils mcp__${JIRA_ID}__*"
  [ -z "$FIGMA" ] || outils="${outils:+$outils ; }Figma : outils mcp__${FIGMA_ID}__*"
  [ -z "$outils" ] || echo "             $outils"
  if [ "$SANS_MCP" -eq 1 ]; then
    echo "  serveurs MCP : non modifiés (--sans-mcp)."
    return
  fi
  if [ -n "$JIRA" ]; then
    echo "  serveurs MCP : rien à ajouter, le skill utilise votre serveur Jira « $JIRA »."
    return
  fi
  if [ -n "$PROJECT" ] && [ ! -e "$PROJECT/.mcp.json" ]; then
    claude_config > "$PROJECT/.mcp.json"
    echo "  config   → $PROJECT/.mcp.json (créée avec le serveur MCP atlassian)"
  else
    echo "  Serveur MCP, à ajouter s'il ne l'est pas déjà :"
    echo "    claude mcp add --scope user --transport http atlassian $ATLASSIAN_URL"
  fi
  echo "  Ensuite  : /mcp dans Claude Code pour vous connecter à Atlassian"
}

install_agents() {
  local base
  base="$(agents_base)"
  echo "Dossier partagé Agent Skills :"
  copy_skill "$base"
  if [ "$SANS_MCP" -eq 0 ] && [ -z "$JIRA" ]; then
    echo "  Déclarez dans votre harness le serveur MCP suivant :"
    echo "    atlassian (HTTP) : $ATLASSIAN_URL"
  fi
}

desinstaller_opencode() {
  local base f
  base="$(opencode_base)"
  echo "OpenCode :"
  retirer "$base/skills/$SKILL"
  retirer "$base/agents/$AGENT.md"
  for f in "$SOURCE"/opencode/commands/*.md; do
    [ -e "$f" ] || continue
    retirer "$base/commands/$(basename "$f")"
  done
}

desinstaller_claude() {
  echo "Claude Code :"
  retirer "$(claude_base)/skills/$SKILL"
}

desinstaller_agents() {
  echo "Dossier partagé Agent Skills :"
  retirer "$(agents_base)/$SKILL"
}

if [ "$DESINSTALLER" -eq 1 ]; then
  case "$TARGET" in
    opencode) desinstaller_opencode ;;
    claude)   desinstaller_claude ;;
    agents)   desinstaller_agents ;;
    all)      desinstaller_opencode; echo; desinstaller_claude ;;
  esac
  echo
  echo "Désinstallation terminée. La configuration MCP et vos dossiers tickets/"
  echo "n'ont pas été modifiés : retirez vous-même les serveurs MCP qui ne servent plus."
  case "$TARGET" in
    opencode|all) echo "Si OpenCode était ouvert, redémarrez-le." ;;
  esac
  exit 0
fi

case "$TARGET" in
  opencode) install_opencode ;;
  claude)   install_claude ;;
  agents)   install_agents ;;
  all)      install_opencode; echo; install_claude ;;
esac

echo
if [ "$SANS_MCP" -eq 0 ] && [ -z "$FIGMA" ]; then
  echo "Figma (facultatif) : si un serveur MCP Figma est configuré, l'agent consulte les"
  echo "maquettes en lecture seule. S'il ne s'appelle pas « figma », relancez avec --figma NOM."
  echo
fi
echo "Installation terminée. Lancez votre harness depuis le dossier de travail de votre"
echo "produit : l'agent y crée un dossier tickets/, qui contient le contexte enregistré"
echo "et les brouillons de tickets."
case "$TARGET" in
  opencode|all)
    echo "  OpenCode    : /ticket <votre demande>"
    echo "                /ticket-contexte pour afficher ou compléter ce que l'agent sait de votre produit"
    ;;
esac
case "$TARGET" in
  claude|all)
    echo "  Claude Code : /redaction-ticket <votre demande>"
    echo "                /redaction-ticket contexte pour afficher ou compléter ce que l'agent sait de votre produit"
    ;;
  agents)     echo "  Dans votre harness : demandez d'appliquer le skill redaction-ticket à votre demande." ;;
esac
case "$TARGET" in
  opencode|all) echo "Si OpenCode était ouvert, redémarrez-le pour qu'il charge l'agent et les commandes." ;;
esac
