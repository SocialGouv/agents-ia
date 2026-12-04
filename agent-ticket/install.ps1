<#
.SYNOPSIS
  Installe l'agent de rédaction de tickets Jira sous Windows (PowerShell).

.DESCRIPTION
  Copie le skill « redaction-ticket », l'agent « ticket » et les commandes /ticket et
  /ticket-contexte, puis configure le serveur MCP « atlassian » (Jira), sauf avec -Jira
  quand un serveur Jira existe déjà. L'accès à Figma, en lecture seule, passe par un
  serveur MCP Figma que vous configurez vous-même : le script n'en installe pas.
  Le script ne modifie jamais un fichier de configuration existant : il affiche
  alors le bloc MCP à y ajouter.
  Avec -Desinstaller, il retire le skill, l'agent et les commandes qu'il a installés
  (même cible, mêmes -Projet et -Config), sans toucher à la configuration MCP ni à vos
  dossiers tickets\.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode
  OpenCode (la version est détectée avec « opencode --version »).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Jira jira
  Un serveur MCP Jira existe déjà sous le nom « jira » : aucun serveur n'est proposé,
  et les garde-fous Jira de l'agent sont réglés sur ce serveur.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 all -Jira mcp-atlassian -Figma "Figma Desktop"
  Vos serveurs MCP portent d'autres noms : les garde-fous de l'agent (OpenCode) et la
  liste des outils autorisés du skill (Claude Code) sont réglés sur ces serveurs.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 claude
  Claude Code.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 all
  OpenCode et Claude Code.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 agents
  Dossier partagé ~\.agents\skills, lu par les harness compatibles Agent Skills.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Projet C:\code\mon-produit
  Dans un projet plutôt qu'en global (-Project est accepté aussi).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -OpenCode 2
  Force la syntaxe OpenCode 2 (sinon, la version est détectée avec « opencode --version »).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Config "$HOME\.config\opencode"
  Impose le dossier de configuration d'OpenCode (sinon, celui qu'indique « opencode debug paths »).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -SansMcp
  Installe l'agent seul, sans toucher aux serveurs MCP déjà configurés.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 all -Desinstaller
  Retire l'agent d'OpenCode et de Claude Code.
#>
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidateSet('opencode', 'claude', 'agents', 'all')]
  [string]$Cible,

  [Alias('Project')]
  [string]$Projet = '',

  [ValidateSet('1', '2')]
  [string]$OpenCode = '',

  [string]$Config = '',

  [string]$Jira = '',

  [string]$Figma = '',

  [switch]$SansMcp,

  [switch]$Desinstaller
)

$ErrorActionPreference = 'Stop'

$Source = $PSScriptRoot
$Skill = 'redaction-ticket'
$Agent = 'ticket'
$AtlassianUrl = 'https://mcp.atlassian.com/v2/mcp'

if ($Projet) {
  if (-not (Test-Path -LiteralPath $Projet -PathType Container)) { throw "Dossier introuvable : $Projet" }
  $Projet = (Resolve-Path -LiteralPath $Projet).Path
}
$SkillMdSource = Join-Path $Source "skills\$Skill\SKILL.md"
if (-not $Desinstaller -and -not (Test-Path -LiteralPath $SkillMdSource -PathType Leaf)) {
  throw "Fichier introuvable : $SkillMdSource"
}

# OpenCode nomme les outils « <serveur>_<outil> », et Claude Code « mcp__<serveur>__<outil> »,
# en remplaçant par « _ » tout caractère autre qu'une lettre, un chiffre, « - » ou « _ ».
$JiraId = $(if ($Jira) { $Jira } else { 'atlassian' }) -replace '[^A-Za-z0-9_-]', '_'
$FigmaId = $(if ($Figma) { $Figma } else { 'figma' }) -replace '[^A-Za-z0-9_-]', '_'

function Write-Utf8File([string]$Path, [string]$Content) {
  # UTF-8 sans BOM, pour que les harness lisent le JSON et le YAML sans erreur.
  $dir = Split-Path -Parent $Path
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-OpenCodeDetectedMajor {
  # Version majeure indiquée par « opencode --version » ; -1 si OpenCode est introuvable.
  $ErrorActionPreference = 'Continue'
  $version = $null
  try {
    $version = & opencode --version 2>$null | Select-Object -First 1
  } catch {
    $version = $null
  }
  if ($version -and ("$version" -match '(\d+)')) { return [int]$Matches[1] }
  return -1
}

function Get-OpenCodeSyntax([int]$Major) {
  # 1 pour OpenCode 1.x et avant, 2 au-delà.
  if ($Major -ge 2) { return 2 }
  return 1
}

function Get-OpenCodeConfigDir {
  # Dossier de configuration indiqué par OpenCode, sinon ~\.config\opencode.
  $ErrorActionPreference = 'Continue'
  $line = $null
  try {
    $line = & opencode debug paths 2>$null | Where-Object { $_ -match '^\s*config\s+' } | Select-Object -First 1
  } catch {
    $line = $null
  }
  if ($line) { return ($line -replace '^\s*config\s+', '').Trim() }
  $root = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
  return (Join-Path $root 'opencode')
}

function Get-OpenCodeBase {
  # Dossier où OpenCode lit skills\, agents\ et commands\.
  if ($Projet) { return (Join-Path $Projet '.opencode') }
  if ($Config) { return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Config) }
  return (Get-OpenCodeConfigDir)
}

function Get-ClaudeBase {
  if ($Projet) { return (Join-Path $Projet '.claude') }
  return (Join-Path $HOME '.claude')
}

function Get-AgentsBase {
  if ($Projet) { return (Join-Path $Projet '.agents\skills') }
  return (Join-Path $HOME '.agents\skills')
}

function Get-ExistingOpenCodeConfig([string]$Base) {
  # Premier fichier de configuration d'OpenCode trouvé, sinon une chaîne vide.
  if ($Projet) {
    $candidats = @((Join-Path $Projet 'opencode.json'), (Join-Path $Projet 'opencode.jsonc'),
      (Join-Path $Base 'opencode.json'), (Join-Path $Base 'opencode.jsonc'))
  } else {
    $candidats = @((Join-Path $Base 'opencode.json'), (Join-Path $Base 'opencode.jsonc'),
      (Join-Path $Base 'config.json'))
  }
  foreach ($f in $candidats) {
    if (Test-Path -LiteralPath $f) { return $f }
  }
  return ''
}

function Get-OpenCodeServers([string]$i) {
@"
$i"atlassian": {
$i  "type": "remote",
$i  "url": "$AtlassianUrl"
$i}
"@
}

function Get-OpenCodeConfig([int]$Major) {
  # OpenCode 1.x : chaque serveur est une entrée du bloc « mcp ».
  # OpenCode 2.x : les serveurs sont regroupés dans « mcp » > « servers ».
  if ($Major -ge 2) {
    $servers = Get-OpenCodeServers '      '
@"
{
  "`$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
$servers
    }
  }
}
"@
  } else {
    $servers = Get-OpenCodeServers '    '
@"
{
  "`$schema": "https://opencode.ai/config.json",
  "mcp": {
$servers
  }
}
"@
  }
}

function Get-ClaudeConfig {
@"
{
  "mcpServers": {
    "atlassian": {
      "type": "http",
      "url": "$AtlassianUrl"
    }
  }
}
"@
}

function Copy-Skill([string]$SkillsDir) {
  New-Item -ItemType Directory -Force -Path $SkillsDir | Out-Null
  $dest = Join-Path $SkillsDir $Skill
  if (Test-Path -LiteralPath $dest) { Remove-Item -Recurse -Force -LiteralPath $dest }
  Copy-Item -Recurse -LiteralPath (Join-Path $Source "skills\$Skill") -Destination $dest
  Write-Host "  skill    -> $dest"
}

function Rename-ClaudeTools([string]$SkillMd) {
  # La ligne « allowed-tools » du skill cite les outils « mcp__atlassian__* » et
  # « mcp__figma__* » : on les règle sur vos noms de serveurs, dans la copie installée.
  if (-not (Test-Path -LiteralPath $SkillMd -PathType Leaf)) { return }
  if (-not $Jira -and -not $Figma) { return }
  $texte = [System.IO.File]::ReadAllText($SkillMd)
  if ($Jira) { $texte = $texte -creplace 'mcp__atlassian__', "mcp__$($JiraId)__" }
  if ($Figma) { $texte = $texte -creplace 'mcp__figma__', "mcp__$($FigmaId)__" }
  Write-Utf8File $SkillMd $texte
}

function Remove-Installed([string]$Path) {
  # Supprime un fichier ou un dossier installé par ce script.
  if (Test-Path -LiteralPath $Path) {
    Remove-Item -Recurse -Force -LiteralPath $Path
    Write-Host "  supprimé : $Path"
  } else {
    Write-Host "  absent   : $Path"
  }
}

function Get-CommandSources {
  Get-ChildItem -LiteralPath (Join-Path $Source 'opencode\commands') -Filter '*.md' -File | Sort-Object Name
}

function Install-OpenCode {
  # Attention : PowerShell ne distingue pas $Config (paramètre) de $config ;
  # le fichier de configuration est donc nommé $configFile.
  $base = Get-OpenCodeBase
  if ($Projet) { $configFile = Join-Path $Projet 'opencode.json' } else { $configFile = Join-Path $base 'opencode.json' }
  Write-Host 'OpenCode :'
  $detectee = Get-OpenCodeDetectedMajor
  if ($OpenCode) { $major = [int]$OpenCode } else { $major = $detectee }
  if ($major -lt 0) {
    $major = 1
    Write-Host '  OpenCode introuvable : agent installé pour OpenCode 1.x.'
    Write-Host '  Si vous utilisez OpenCode 2, relancez avec -OpenCode 2.'
  } elseif ($OpenCode -and $detectee -ge 0 -and ((Get-OpenCodeSyntax $detectee) -ne [int]$OpenCode)) {
    # OpenCode 1 lit sans erreur un agent écrit pour OpenCode 2, mais en ignore les permissions.
    Write-Host "  Attention : « opencode --version » indique OpenCode $detectee.x, mais vous imposez la"
    Write-Host "  syntaxe OpenCode $OpenCode.x. Une version d'OpenCode peut ignorer, sans erreur, les"
    Write-Host "  garde-fous écrits pour l'autre : vérifiez-les avec « opencode debug agent $Agent »."
  }
  if ($major -ge 2) {
    $agentSrc = Join-Path $Source "opencode\v2\agents\$Agent.md"
  } else {
    $agentSrc = Join-Path $Source "opencode\agents\$Agent.md"
  }
  Copy-Skill (Join-Path $base 'skills')
  foreach ($d in 'agents', 'commands') {
    New-Item -ItemType Directory -Force -Path (Join-Path $base $d) | Out-Null
  }
  $agentFile = Join-Path $base "agents\$Agent.md"
  # Les garde-fous visent les serveurs « atlassian » et « figma » : on les règle sur vos noms.
  $texte = [System.IO.File]::ReadAllText($agentSrc) -creplace 'atlassian_', "$($JiraId)_" -creplace 'figma_', "$($FigmaId)_"
  Write-Utf8File $agentFile $texte
  Write-Host "  agent    -> $agentFile (syntaxe OpenCode $major.x)"
  Write-Host "             Jira : lecture, création sur validation (outils $($JiraId)_*) ;"
  Write-Host "             Figma : lecture seule (outils $($FigmaId)_*)"
  foreach ($cmd in (Get-CommandSources)) {
    $dest = Join-Path $base "commands\$($cmd.Name)"
    Copy-Item -Force -LiteralPath $cmd.FullName -Destination $dest
    Write-Host "  commande -> $dest"
  }
  if ($SansMcp) {
    Write-Host '  config   : non modifiée (-SansMcp), vos serveurs MCP sont conservés.'
    return
  }
  if ($Jira) {
    Write-Host "  config   : non modifiée, l'agent utilise votre serveur Jira « $Jira »."
    return
  }
  $existante = Get-ExistingOpenCodeConfig $base
  if (-not $existante) {
    Write-Utf8File $configFile (Get-OpenCodeConfig $major)
    Write-Host "  config   -> $configFile (créée avec le serveur MCP atlassian)"
  } else {
    Write-Host "  config   : $existante existe déjà, il n'a pas été modifié."
    Write-Host '  Ajoutez ce qui suit dans son bloc "mcp" (ou "mcp" > "servers" si votre'
    Write-Host '  fichier l''utilise). Si un serveur Jira y figure déjà, relancez plutôt avec -Jira NOM :'
    Write-Host ''
    Write-Host (Get-OpenCodeServers '    ')
    Write-Host ''
  }
  Write-Host '  Ensuite  : opencode mcp auth atlassian'
}

function Install-Claude {
  $base = Get-ClaudeBase
  Write-Host 'Claude Code :'
  $skillsDir = Join-Path $base 'skills'
  Copy-Skill $skillsDir
  Rename-ClaudeTools (Join-Path $skillsDir "$Skill\SKILL.md")
  $outils = @()
  if ($Jira) { $outils += "Jira : outils mcp__$($JiraId)__*" }
  if ($Figma) { $outils += "Figma : outils mcp__$($FigmaId)__*" }
  if ($outils.Count -gt 0) { Write-Host "             $($outils -join ' ; ')" }
  if ($SansMcp) {
    Write-Host '  serveurs MCP : non modifiés (-SansMcp).'
    return
  }
  if ($Jira) {
    Write-Host "  serveurs MCP : rien à ajouter, le skill utilise votre serveur Jira « $Jira »."
    return
  }
  $mcpJson = if ($Projet) { Join-Path $Projet '.mcp.json' } else { '' }
  if ($mcpJson -and -not (Test-Path -LiteralPath $mcpJson)) {
    Write-Utf8File $mcpJson (Get-ClaudeConfig)
    Write-Host "  config   -> $mcpJson (créée avec le serveur MCP atlassian)"
  } else {
    Write-Host "  Serveur MCP, à ajouter s'il ne l'est pas déjà :"
    Write-Host "    claude mcp add --scope user --transport http atlassian $AtlassianUrl"
  }
  Write-Host '  Ensuite  : /mcp dans Claude Code pour vous connecter à Atlassian'
}

function Install-Agents {
  $base = Get-AgentsBase
  Write-Host 'Dossier partagé Agent Skills :'
  Copy-Skill $base
  if (-not $SansMcp -and -not $Jira) {
    Write-Host '  Déclarez dans votre harness le serveur MCP suivant :'
    Write-Host "    atlassian (HTTP) : $AtlassianUrl"
  }
}

function Uninstall-OpenCode {
  $base = Get-OpenCodeBase
  Write-Host 'OpenCode :'
  Remove-Installed (Join-Path $base "skills\$Skill")
  Remove-Installed (Join-Path $base "agents\$Agent.md")
  foreach ($cmd in (Get-CommandSources)) {
    Remove-Installed (Join-Path $base "commands\$($cmd.Name)")
  }
}

function Uninstall-Claude {
  Write-Host 'Claude Code :'
  Remove-Installed (Join-Path (Get-ClaudeBase) "skills\$Skill")
}

function Uninstall-Agents {
  Write-Host 'Dossier partagé Agent Skills :'
  Remove-Installed (Join-Path (Get-AgentsBase) $Skill)
}

if ($Desinstaller) {
  switch ($Cible) {
    'opencode' { Uninstall-OpenCode }
    'claude'   { Uninstall-Claude }
    'agents'   { Uninstall-Agents }
    'all'      { Uninstall-OpenCode; Write-Host ''; Uninstall-Claude }
  }
  Write-Host ''
  Write-Host 'Désinstallation terminée. La configuration MCP et vos dossiers tickets\'
  Write-Host "n'ont pas été modifiés : retirez vous-même les serveurs MCP qui ne servent plus."
  if ($Cible -eq 'opencode' -or $Cible -eq 'all') { Write-Host 'Si OpenCode était ouvert, redémarrez-le.' }
  return
}

switch ($Cible) {
  'opencode' { Install-OpenCode }
  'claude'   { Install-Claude }
  'agents'   { Install-Agents }
  'all'      { Install-OpenCode; Write-Host ''; Install-Claude }
}

Write-Host ''
if (-not $SansMcp -and -not $Figma) {
  Write-Host "Figma (facultatif) : si un serveur MCP Figma est configuré, l'agent consulte les"
  Write-Host "maquettes en lecture seule. S'il ne s'appelle pas « figma », relancez avec -Figma NOM."
  Write-Host ''
}
Write-Host 'Installation terminée. Lancez votre harness depuis le dossier de travail de votre'
Write-Host "produit : l'agent y crée un dossier tickets\, qui contient le contexte enregistré"
Write-Host 'et les brouillons de tickets.'
if ($Cible -eq 'opencode' -or $Cible -eq 'all') {
  Write-Host '  OpenCode    : /ticket <votre demande>'
  Write-Host "                /ticket-contexte pour afficher ou compléter ce que l'agent sait de votre produit"
}
if ($Cible -eq 'claude' -or $Cible -eq 'all') {
  Write-Host '  Claude Code : /redaction-ticket <votre demande>'
  Write-Host "                /redaction-ticket contexte pour afficher ou compléter ce que l'agent sait de votre produit"
}
if ($Cible -eq 'agents') {
  Write-Host "  Dans votre harness : demandez d'appliquer le skill redaction-ticket à votre demande."
}
if ($Cible -eq 'opencode' -or $Cible -eq 'all') {
  Write-Host "Si OpenCode était ouvert, redémarrez-le pour qu'il charge l'agent et les commandes."
}
