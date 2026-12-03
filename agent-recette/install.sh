#!/usr/bin/env bash
# Installe l'agent de recette fonctionnelle pour un ou plusieurs harness.
#
# Usage :
#   ./install.sh opencode                              # OpenCode, avec Chrome
#   ./install.sh opencode --navigateur edge            # OpenCode, avec Microsoft Edge
#   ./install.sh opencode --navigateur edge --jira jira  # Jira déjà configuré (serveur « jira »)
#   ./install.sh claude --navigateur firefox           # Claude Code, avec Firefox
#   ./install.sh all --navigateur edge                 # OpenCode et Claude Code
#   ./install.sh agents                                # dossier partagé ~/.agents/skills
#   ./install.sh opencode --project ~/code/mon-produit # dans un projet plutôt qu'en global
#   ./install.sh opencode --opencode 2                 # force la syntaxe OpenCode 2
#   ./install.sh opencode --config ~/.config/opencode  # impose le dossier de configuration
#   ./install.sh opencode --sans-mcp                   # agent seul : tous les serveurs MCP déjà configurés
#
# Navigateurs : chrome (par défaut), edge, firefox.
# --jira NOM : un serveur MCP Jira existe déjà sous ce nom. Le script ne propose alors
#   que le serveur du navigateur et règle les garde-fous Jira de l'agent sur ce serveur.
# --figma NOM : nom du serveur MCP Figma, s'il ne s'appelle pas « figma ». L'agent n'a
#   accès à Figma qu'en lecture.
# Version d'OpenCode : détectée avec « opencode --version », sinon 1.
# Dossier de configuration : celui qu'indique « opencode debug paths », sinon ~/.config/opencode.
# Le script copie les fichiers de l'agent. Il ne modifie jamais un fichier de
# configuration existant : il affiche le bloc MCP à y ajouter.

set -euo pipefail

SOURCE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL="recette-fonctionnelle"
ATLASSIAN_URL="https://mcp.atlassian.com/v2/mcp"

usage() {
  awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
  exit 1
}

[ $# -ge 1 ] || usage
TARGET="$1"; shift
PROJECT=""
NAV="chrome"
OC_VERSION=""
OC_CONFIG=""
SANS_MCP=0
JIRA=""
FIGMA=""
while [ $# -gt 0 ]; do
  case "$1" in
    --sans-mcp)   SANS_MCP=1; shift ;;
    --jira)       JIRA="${2:?--jira attend le nom du serveur MCP Jira}"; shift 2 ;;
    --figma)      FIGMA="${2:?--figma attend le nom du serveur MCP Figma}"; shift 2 ;;
    --config)     OC_CONFIG="${2:?--config attend un dossier}"; shift 2 ;;
    --project)    PROJECT="${2:?--project attend un dossier}"; shift 2 ;;
    --navigateur) NAV="${2:?--navigateur attend chrome, edge ou firefox}"; shift 2 ;;
    --opencode)   OC_VERSION="${2:?--opencode attend 1 ou 2}"; shift 2 ;;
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
# OpenCode nomme les outils « <serveur>_<outil> », en remplaçant par « _ » tout
# caractère autre qu'une lettre, un chiffre, « - » ou « _ ».
JIRA_ID="$(printf '%s' "${JIRA:-atlassian}" | sed 's/[^A-Za-z0-9_-]/_/g')"
FIGMA_ID="$(printf '%s' "${FIGMA:-figma}" | sed 's/[^A-Za-z0-9_-]/_/g')"

# Commande du serveur MCP « navigateur » selon le navigateur choisi.
# Le nom du serveur ne change pas : l'agent et ses permissions restent les mêmes.
case "$NAV" in
  chrome)  NAV_CMD=(npx -y chrome-devtools-mcp@latest --autoConnect) ;;
  edge)    NAV_CMD=(npx -y @playwright/mcp@latest --extension --browser msedge) ;;
  firefox) NAV_CMD=(npx -y @mozilla/firefox-mcp@latest --connect-existing --marionette-port 2828 --tool-preset developer) ;;
  *) echo "Navigateur inconnu : $NAV (valeurs possibles : chrome, edge, firefox)" >&2; exit 1 ;;
esac

json_list() { # "a" "b" → "a", "b"
  local out="" x
  for x in "$@"; do out="${out:+$out, }\"$x\""; done
  printf '%s' "$out"
}

opencode_servers() { # $1 = indentation ; le serveur atlassian est omis avec --jira
  local i="$1"
  printf '%s"navigateur": {\n%s  "type": "local",\n%s  "command": [%s]\n%s}' \
    "$i" "$i" "$i" "$(json_list "${NAV_CMD[@]}")" "$i"
  if [ -z "$JIRA" ]; then
    printf ',\n%s"atlassian": {\n%s  "type": "remote",\n%s  "url": "%s"\n%s}' \
      "$i" "$i" "$i" "$ATLASSIAN_URL" "$i"
  fi
  printf '\n'
}

opencode_config() {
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
}

claude_config() {
  local atlassian=""
  if [ -z "$JIRA" ]; then
    atlassian="$(printf ',\n    "atlassian": {\n      "type": "http",\n      "url": "%s"\n    }' "$ATLASSIAN_URL")"
  fi
  cat <<EOF
{
  "mcpServers": {
    "navigateur": {
      "type": "stdio",
      "command": "${NAV_CMD[0]}",
      "args": [$(json_list "${NAV_CMD[@]:1}")]
    }$atlassian
  }
}
EOF
}

preparer_navigateur() {
  case "$NAV" in
    chrome)
      echo "Préparer Chrome : ouvrez chrome://inspect/#remote-debugging et activez le débogage à distance." ;;
    edge)
      echo "Préparer Edge : installez l'extension Playwright depuis"
      echo "  https://chromewebstore.google.com/detail/playwright-extension/mmlmfjhmonkocbjadbfplnigmagldckm"
      echo "  (Edge vous propose d'autoriser les extensions d'autres magasins : acceptez)." ;;
    firefox)
      echo "Préparer Firefox : créez un profil « recette », puis lancez Firefox avec"
      echo "  -P recette --marionette --remote-debugging-port (voir le README)." ;;
  esac
}

copy_skill() { # $1 = dossier « skills » de destination
  mkdir -p "$1"
  rm -rf "${1:?}/$SKILL"
  cp -R "$SOURCE/skills/$SKILL" "$1/$SKILL"
  echo "  skill    → $1/$SKILL"
}

install_opencode() {
  local base config
  if [ -n "$PROJECT" ]; then
    base="$PROJECT/.opencode"
  elif [ -n "$OC_CONFIG" ]; then
    base="$OC_CONFIG"
  else
    base="$(opencode debug paths 2>/dev/null | sed -n 's/^config[[:space:]]*//p' | head -1 || true)"
    [ -n "$base" ] || base="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
  fi
  if [ -n "$PROJECT" ]; then config="$PROJECT/opencode.json"; else config="$base/opencode.json"; fi
  local major agent_src
  major="${OC_VERSION:-$(opencode --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)}"
  if [ "$SANS_MCP" -eq 1 ]; then echo "OpenCode :"; else echo "OpenCode (navigateur : $NAV) :"; fi
  if [ -z "$major" ]; then
    major=1
    echo "  OpenCode introuvable : agent installé pour OpenCode 1.x."
    echo "  Si vous utilisez OpenCode 2, relancez avec --opencode 2."
  fi
  if [ "$major" -ge 2 ]; then
    agent_src="$SOURCE/opencode/v2/agents/recette.md"
  else
    agent_src="$SOURCE/opencode/agents/recette.md"
  fi
  copy_skill "$base/skills"
  mkdir -p "$base/agents" "$base/commands"
  # Les garde-fous visent les serveurs « atlassian » et « figma » : on les règle sur vos noms.
  sed -e "s/atlassian_/${JIRA_ID}_/g" -e "s/figma_/${FIGMA_ID}_/g" "$agent_src" > "$base/agents/recette.md"
  cp "$SOURCE/opencode/commands/recette.md" "$base/commands/recette.md"
  echo "  agent    → $base/agents/recette.md (syntaxe OpenCode $major.x)"
  echo "             Jira en lecture seule : outils ${JIRA_ID}_* ; Figma en lecture seule : outils ${FIGMA_ID}_*"
  echo "  commande → $base/commands/recette.md"
  if [ "$SANS_MCP" -eq 1 ]; then
    echo "  config   : non modifiée (--sans-mcp), vos serveurs MCP sont conservés."
    return
  fi
  if [ ! -e "$config" ] && [ ! -e "${config%.json}.jsonc" ]; then
    mkdir -p "$(dirname "$config")"
    opencode_config > "$config"
    echo "  config   → $config (créée avec les serveurs MCP)"
  else
    echo "  config   : un fichier de configuration existe déjà dans $base, il n'a pas été modifié."
    echo "  Ajoutez ce qui suit dans son bloc \"mcp\" (ou \"mcp\" > \"servers\" si votre"
    echo "  fichier l'utilise), en remplaçant un éventuel serveur « navigateur » existant :"
    echo
    opencode_servers "    "
    echo
  fi
  [ -n "$JIRA" ] || echo "  Ensuite  : opencode mcp auth atlassian"
}

install_claude() {
  local base
  if [ -n "$PROJECT" ]; then base="$PROJECT/.claude"; else base="$HOME/.claude"; fi
  echo "Claude Code (navigateur : $NAV) :"
  copy_skill "$base/skills"
  if [ "$SANS_MCP" -eq 1 ]; then
    echo "  serveurs MCP : non modifiés (--sans-mcp)."
    return
  fi
  if [ -n "$PROJECT" ] && [ ! -e "$PROJECT/.mcp.json" ]; then
    claude_config > "$PROJECT/.mcp.json"
    echo "  config   → $PROJECT/.mcp.json (créée avec les serveurs MCP)"
  else
    echo "  Serveurs MCP, à ajouter s'ils ne le sont pas déjà :"
    echo "    claude mcp add --scope user navigateur -- ${NAV_CMD[*]}"
    [ -n "$JIRA" ] || echo "    claude mcp add --scope user --transport http atlassian $ATLASSIAN_URL"
  fi
  [ -n "$JIRA" ] || echo "  Ensuite  : /mcp dans Claude Code pour vous connecter à Atlassian"
}

install_agents() {
  local base
  if [ -n "$PROJECT" ]; then base="$PROJECT/.agents/skills"; else base="$HOME/.agents/skills"; fi
  echo "Dossier partagé Agent Skills :"
  copy_skill "$base"
  [ "$SANS_MCP" -eq 1 ] && return
  echo "  Déclarez dans votre harness les serveurs MCP suivants :"
  echo "    navigateur (local) : ${NAV_CMD[*]}"
  [ -n "$JIRA" ] || echo "    atlassian (HTTP)   : $ATLASSIAN_URL"
}

case "$TARGET" in
  opencode) install_opencode ;;
  claude)   install_claude ;;
  agents)   install_agents ;;
  all)      install_opencode; echo; install_claude ;;
  *)        usage ;;
esac

echo
if [ "$SANS_MCP" -eq 0 ]; then
  preparer_navigateur
  echo
fi
echo "Installation terminée. Lancez la recette avec /recette CLE-123 (OpenCode)"
echo "ou /recette-fonctionnelle CLE-123 (Claude Code)."
