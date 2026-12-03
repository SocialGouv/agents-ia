<#
.SYNOPSIS
  Installe l'agent de recette fonctionnelle sous Windows (PowerShell).

.DESCRIPTION
  Copie le skill, l'agent et la commande, puis configure les serveurs MCP
  « navigateur » et « atlassian » (ou seulement « navigateur » avec -Jira).
  Le script ne modifie jamais un fichier de configuration existant : il affiche
  alors le bloc MCP à y ajouter.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Navigateur edge -Jira jira
  Un serveur MCP Jira existe déjà sous le nom « jira » : seul le serveur du navigateur
  est proposé, et les garde-fous Jira de l'agent sont réglés sur ce serveur.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Jira jira -Figma "Figma Desktop"
  Le serveur MCP Figma ne s'appelle pas « figma » : l'accès en lecture seule de l'agent
  est réglé sur ce serveur.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode
  OpenCode, avec Chrome.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Navigateur edge
  OpenCode, avec Microsoft Edge.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 claude -Navigateur firefox
  Claude Code, avec Firefox.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Projet C:\code\mon-produit
  Dans un projet plutôt qu'en global.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -OpenCode 2
  Force la syntaxe OpenCode 2 (sinon, la version est détectée avec « opencode --version »).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -Config "$HOME\.config\opencode"
  Impose le dossier de configuration d'OpenCode (sinon, celui qu'indique « opencode debug paths »).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode -SansMcp
  Installe l'agent seul, sans toucher aux serveurs MCP déjà configurés.
#>
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidateSet('opencode', 'claude', 'agents', 'all')]
  [string]$Cible,

  [ValidateSet('chrome', 'edge', 'firefox')]
  [string]$Navigateur = 'chrome',

  [string]$Projet = '',

  [ValidateSet('1', '2')]
  [string]$OpenCode = '',

  [string]$Config = '',

  [string]$Jira = '',

  [string]$Figma = '',

  [switch]$SansMcp
)

$ErrorActionPreference = 'Stop'

$Source = $PSScriptRoot
$Skill = 'recette-fonctionnelle'
$AtlassianUrl = 'https://mcp.atlassian.com/v2/mcp'

if ($Projet) {
  if (-not (Test-Path -LiteralPath $Projet -PathType Container)) { throw "Dossier introuvable : $Projet" }
  $Projet = (Resolve-Path -LiteralPath $Projet).Path
}

# OpenCode nomme les outils « <serveur>_<outil> », en remplaçant par « _ » tout
# caractère autre qu'une lettre, un chiffre, « - » ou « _ ».
$JiraId = $(if ($Jira) { $Jira } else { 'atlassian' }) -replace '[^A-Za-z0-9_-]', '_'
$FigmaId = $(if ($Figma) { $Figma } else { 'figma' }) -replace '[^A-Za-z0-9_-]', '_'

# Commande du serveur MCP « navigateur » selon le navigateur choisi.
# Le nom du serveur ne change pas : l'agent et ses permissions restent les mêmes.
# Sous Windows, npx est lancé par l'intermédiaire de cmd /c.
switch ($Navigateur) {
  'chrome'  { $NavArgs = @('-y', 'chrome-devtools-mcp@latest', '--autoConnect') }
  'edge'    { $NavArgs = @('-y', '@playwright/mcp@latest', '--extension', '--browser', 'msedge') }
  'firefox' { $NavArgs = @('-y', '@mozilla/firefox-mcp@latest', '--connect-existing', '--marionette-port', '2828', '--tool-preset', 'developer') }
}
$NavCmd = @('cmd', '/c', 'npx') + $NavArgs

function ConvertTo-JsonList([string[]]$Items) {
  ($Items | ForEach-Object { '"' + $_ + '"' }) -join ', '
}

function Write-Utf8File([string]$Path, [string]$Content) {
  # UTF-8 sans BOM, pour que les harness lisent le JSON sans erreur.
  $dir = Split-Path -Parent $Path
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-OpenCodeMajor {
  # Version majeure d'OpenCode : imposée par -OpenCode, sinon détectée ; 0 si introuvable.
  if ($OpenCode) { return [int]$OpenCode }
  $ErrorActionPreference = 'Continue'
  $version = $null
  try {
    $version = & opencode --version 2>$null | Select-Object -First 1
  } catch {
    $version = $null
  }
  if ($version -and ("$version" -match '(\d+)')) { return [int]$Matches[1] }
  return 0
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

function Get-OpenCodeServers([string]$i) {
  # Le serveur atlassian est omis quand un serveur Jira existe déjà (-Jira).
  $text = @"
$i"navigateur": {
$i  "type": "local",
$i  "command": [$(ConvertTo-JsonList $NavCmd)]
$i}
"@
  if (-not $Jira) {
    $text += @"
,
$i"atlassian": {
$i  "type": "remote",
$i  "url": "$AtlassianUrl"
$i}
"@
  }
  return $text
}

function Get-OpenCodeConfig {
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
}

function Get-ClaudeConfig {
  $rest = $NavCmd[1..($NavCmd.Count - 1)]
  $claudeArgs = ConvertTo-JsonList $rest
  $atlassian = ''
  if (-not $Jira) {
    $atlassian = ",`n    `"atlassian`": {`n      `"type`": `"http`",`n      `"url`": `"$AtlassianUrl`"`n    }"
  }
@"
{
  "mcpServers": {
    "navigateur": {
      "type": "stdio",
      "command": "$($NavCmd[0])",
      "args": [$claudeArgs]
    }$atlassian
  }
}
"@
}

function Show-Preparation {
  switch ($Navigateur) {
    'chrome' {
      Write-Host 'Préparer Chrome : ouvrez chrome://inspect/#remote-debugging et activez le débogage à distance.'
    }
    'edge' {
      Write-Host "Préparer Edge : installez l'extension Playwright depuis"
      Write-Host '  https://chromewebstore.google.com/detail/playwright-extension/mmlmfjhmonkocbjadbfplnigmagldckm'
      Write-Host "  (Edge vous propose d'autoriser les extensions d'autres magasins : acceptez)."
    }
    'firefox' {
      Write-Host 'Préparer Firefox : créez une fois le profil « recette », puis lancez Firefox avec ce profil :'
      Write-Host '  & "C:\Program Files\Mozilla Firefox\firefox.exe" -CreateProfile recette'
      Write-Host '  & "C:\Program Files\Mozilla Firefox\firefox.exe" -P recette --marionette --remote-debugging-port'
    }
  }
}

function Copy-Skill([string]$SkillsDir) {
  New-Item -ItemType Directory -Force -Path $SkillsDir | Out-Null
  $dest = Join-Path $SkillsDir $Skill
  if (Test-Path -LiteralPath $dest) { Remove-Item -Recurse -Force -LiteralPath $dest }
  Copy-Item -Recurse -LiteralPath (Join-Path $Source "skills\$Skill") -Destination $dest
  Write-Host "  skill    -> $dest"
}

function Install-OpenCode {
  # Attention : PowerShell ne distingue pas $Config (paramètre) de $config ;
  # le fichier de configuration est donc nommé $configFile.
  if ($Projet) {
    $base = Join-Path $Projet '.opencode'
    $configFile = Join-Path $Projet 'opencode.json'
  } else {
    if ($Config) {
      $base = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Config)
    } else {
      $base = Get-OpenCodeConfigDir
    }
    $configFile = Join-Path $base 'opencode.json'
  }
  if ($SansMcp) { Write-Host 'OpenCode :' } else { Write-Host "OpenCode (navigateur : $Navigateur) :" }
  $major = Get-OpenCodeMajor
  if ($major -eq 0) {
    $major = 1
    Write-Host '  OpenCode introuvable : agent installé pour OpenCode 1.x.'
    Write-Host '  Si vous utilisez OpenCode 2, relancez avec -OpenCode 2.'
  }
  if ($major -ge 2) {
    $agentSrc = Join-Path $Source 'opencode\v2\agents\recette.md'
  } else {
    $agentSrc = Join-Path $Source 'opencode\agents\recette.md'
  }
  Copy-Skill (Join-Path $base 'skills')
  foreach ($d in 'agents', 'commands') {
    New-Item -ItemType Directory -Force -Path (Join-Path $base $d) | Out-Null
  }
  $agent = Join-Path $base 'agents\recette.md'
  $commande = Join-Path $base 'commands\recette.md'
  # Les garde-fous visent les serveurs « atlassian » et « figma » : on les règle sur vos noms.
  $texte = [System.IO.File]::ReadAllText($agentSrc) -replace 'atlassian_', "$($JiraId)_" -replace 'figma_', "$($FigmaId)_"
  Write-Utf8File $agent $texte
  Copy-Item -Force -LiteralPath (Join-Path $Source 'opencode\commands\recette.md') -Destination $commande
  Write-Host "  agent    -> $agent (syntaxe OpenCode $major.x)"
  Write-Host "             Jira en lecture seule : outils $($JiraId)_* ; Figma en lecture seule : outils $($FigmaId)_*"
  Write-Host "  commande -> $commande"
  if ($SansMcp) {
    Write-Host '  config   : non modifiée (-SansMcp), vos serveurs MCP sont conservés.'
    return
  }
  $jsonc = $configFile -replace '\.json$', '.jsonc'
  if (-not (Test-Path -LiteralPath $configFile) -and -not (Test-Path -LiteralPath $jsonc)) {
    Write-Utf8File $configFile (Get-OpenCodeConfig)
    Write-Host "  config   -> $configFile (créée avec les serveurs MCP)"
  } else {
    Write-Host "  config   : un fichier de configuration existe déjà dans $base, il n'a pas été modifié."
    Write-Host '  Ajoutez ce qui suit dans son bloc "mcp" (ou "mcp" > "servers" si votre'
    Write-Host '  fichier l''utilise), en remplaçant un éventuel serveur « navigateur » existant :'
    Write-Host ''
    Write-Host (Get-OpenCodeServers '    ')
    Write-Host ''
  }
  if (-not $Jira) { Write-Host '  Ensuite  : opencode mcp auth atlassian' }
}

function Install-Claude {
  if ($Projet) { $base = Join-Path $Projet '.claude' } else { $base = Join-Path $HOME '.claude' }
  Write-Host "Claude Code (navigateur : $Navigateur) :"
  Copy-Skill (Join-Path $base 'skills')
  if ($SansMcp) {
    Write-Host '  serveurs MCP : non modifiés (-SansMcp).'
    return
  }
  $mcpJson = if ($Projet) { Join-Path $Projet '.mcp.json' } else { '' }
  if ($mcpJson -and -not (Test-Path -LiteralPath $mcpJson)) {
    Write-Utf8File $mcpJson (Get-ClaudeConfig)
    Write-Host "  config   -> $mcpJson (créée avec les serveurs MCP)"
  } else {
    Write-Host "  Serveurs MCP, à ajouter s'ils ne le sont pas déjà :"
    Write-Host "    claude mcp add --scope user navigateur -- $($NavCmd -join ' ')"
    if (-not $Jira) { Write-Host "    claude mcp add --scope user --transport http atlassian $AtlassianUrl" }
  }
  if (-not $Jira) { Write-Host '  Ensuite  : /mcp dans Claude Code pour vous connecter à Atlassian' }
}

function Install-Agents {
  if ($Projet) { $base = Join-Path $Projet '.agents\skills' } else { $base = Join-Path $HOME '.agents\skills' }
  Write-Host 'Dossier partagé Agent Skills :'
  Copy-Skill $base
  if ($SansMcp) { return }
  Write-Host '  Déclarez dans votre harness les serveurs MCP suivants :'
  Write-Host "    navigateur (local) : $($NavCmd -join ' ')"
  if (-not $Jira) { Write-Host "    atlassian (HTTP)   : $AtlassianUrl" }
}

switch ($Cible) {
  'opencode' { Install-OpenCode }
  'claude'   { Install-Claude }
  'agents'   { Install-Agents }
  'all'      { Install-OpenCode; Write-Host ''; Install-Claude }
}

Write-Host ''
if (-not $SansMcp) {
  Show-Preparation
  Write-Host ''
}
Write-Host 'Installation terminée. Lancez la recette avec /recette CLE-123 (OpenCode)'
Write-Host 'ou /recette-fonctionnelle CLE-123 (Claude Code).'
