# Lire les sources

Dans une source, cherche ce dont un rédacteur de tickets a besoin : les utilisateurs et leurs droits, les parcours et les écrans, les règles de gestion, le vocabulaire et les contraintes transverses. Ne recopie pas une source dans `produit.md` : résume-la et indique où trouver le détail. Garde le texte des grosses sources dans `tickets/contexte/sources/`. Tu pourras y chercher plus tard sans tout relire.

Au premier passage, lis au plus une quinzaine de pages ou de fichiers par source. Liste les autres dans « Où chercher quoi » et marque la source « partiellement lue ».

## Selon la forme

### Ticket Jira
`getJiraIssue` avec `fields: ["*all"]`, `expand: "names"` et `responseContentFormat: "markdown"`. Avec Server ou Data Center, `jira_get_issue` avec `fields: "*all"`.

### Page Confluence
- Dans `https://<site>.atlassian.net/wiki/spaces/<ESPACE>/pages/<ID>/<titre>`, l'identifiant de la page est `<ID>`. Lis-la avec `getConfluencePage`, au format Markdown si l'outil le propose. Avec Server ou Data Center, utilise `confluence_get_page`.
- Pour une arborescence, liste les sous-pages (`getConfluencePageDescendants` ou `confluence_get_page_children`). Lis celles qui décrivent le fonctionnel et ignore les comptes rendus de réunion et les archives.
- Un lien court (`/wiki/x/…`) qui ne s'ouvre pas : demande le lien complet de la page.

### Site de documentation public
Lis la page avec l'outil web (`webfetch`…). Suis les liens du menu vers les grandes rubriques, sur le même site uniquement. Deux cas posent problème :
- tu reçois une page de connexion : la documentation est protégée ;
- la page revient vide : son contenu est affiché par un script.

Dans les deux cas, demande un export (PDF ou Word) à déposer dans `sources/`, ou un copier-coller.

### Notion, Google Docs, SharePoint, OneDrive, Teams
Ces documents sont presque toujours privés : ne tente pas de les lire par le web. Demande un export à déposer dans `tickets/contexte/sources/` :
- Notion : « ⋯ > Exporter > Markdown & CSV », ou PDF ;
- Google Docs : « Fichier > Télécharger > Microsoft Word (.docx) » ;
- SharePoint, OneDrive ou Teams : « Télécharger ».

### Dépôt GitHub ou GitLab
À lire, par ordre d'intérêt :
1. le README ;
2. le dossier `docs/` et les ADR ;
3. les fichiers de traduction de l'interface (`locales/fr.json`, `fr.yml`, `messages_fr.properties`…), qui donnent les libellés exacts ;
4. la liste des pages ou des routes, qui donne les écrans ;
5. le schéma d'API (OpenAPI) et les modèles de données, qui donnent les champs ;
6. le CHANGELOG.

Ne lis pas le code en profondeur. Fais une lecture ciblée quand une règle de gestion n'est écrite que là, et cite le fichier.

Moyens d'accès, du plus simple au plus lourd :
1. **Le dépôt est déjà sur le poste** : le chef de projet donne le chemin, et tu lis les fichiers directement.
2. **Un serveur MCP GitHub ou GitLab est installé** : utilise ses outils de lecture (contenu d'un fichier, recherche).
3. **Clone local**, si `git` est installé (terminal, avec accord) : `git clone --depth 1 <url> tickets/contexte/sources/depots/<nom>`. Pour un dépôt privé, git utilise les accès déjà configurés sur le poste. Tu ne saisis jamais d'identifiant.
4. **Le web, pour un dépôt public** :
   - README : `https://github.com/<org>/<depot>` ;
   - fichier brut : `https://raw.githubusercontent.com/<org>/<depot>/HEAD/<chemin>` ;
   - arborescence : `https://api.github.com/repos/<org>/<depot>/git/trees/HEAD?recursive=1`, sans jeton, dans la limite de 60 appels par heure.

### Word, PowerPoint, OpenDocument (.doc, .docx, .pptx, .odt, .odp)
Ton outil de lecture ne lit pas ces formats. Le texte doit d'abord être extrait dans un fichier `.txt` de `tickets/contexte/sources/`, que tu liras ensuite. Il y a deux moyens.

**A. Le chef de projet l'enregistre lui-même en texte.** C'est le moyen le plus sûr, et il marche sur tous les postes, même verrouillés. Dans Word : « Fichier > Enregistrer sous », type « Texte brut (*.txt) », codage « Unicode (UTF-8) », dans `tickets/contexte/sources/`. Pour PowerPoint, « Enregistrer sous » au format PDF, puis voir [PDF](#pdf).

**B. Tu l'extrais avec une commande.** La commande passe par l'accord de l'utilisateur. Elle peut être bloquée sur un poste administré (politique de sécurité Windows). Si elle échoue, ne réessaie pas et ne cherche pas de contournement : propose le moyen A.

Propose les deux moyens, avec B en recommandé s'il y a peu de documents, et A sinon.

**Windows.** Écris d'abord le script ci-dessous, tel quel, dans `tickets/contexte/outils/extraire-texte.ps1` avec ton outil d'écriture. Il est en ASCII exprès, pour fonctionner avec toutes les versions de PowerShell. Lance-le ensuite, depuis le dossier de travail. La commande marche depuis PowerShell, cmd ou Git Bash :

```
powershell -NoProfile -ExecutionPolicy Bypass -File tickets/contexte/outils/extraire-texte.ps1 "C:\chemin\vers\cadrage.docx"
```

Le texte est écrit dans `tickets/contexte/sources/<nom>.txt`, même si le document se trouve ailleurs.

```powershell
# Extrait le texte d'un fichier .docx, .pptx, .odt ou .odp vers tickets/contexte/sources/<nom>.txt (UTF-8).
# Usage, depuis le dossier de travail :
#   powershell -NoProfile -ExecutionPolicy Bypass -File tickets/contexte/outils/extraire-texte.ps1 "<fichier>"
param(
    [Parameter(Mandatory = $true)][string]$Chemin,
    [string]$Sortie = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$source = (Resolve-Path -LiteralPath $Chemin).ProviderPath
$extension = [IO.Path]::GetExtension($source).ToLowerInvariant()
if ($Sortie -eq '') {
    $dossier = Join-Path (Get-Location).ProviderPath 'tickets\contexte\sources'
    $Sortie = Join-Path $dossier ([IO.Path]::GetFileNameWithoutExtension($source) + '.txt')
}
[void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Sortie))
$zip = [IO.Compression.ZipFile]::OpenRead($source)
try {
    if ($extension -eq '.docx') { $noms = @('word/document.xml') }
    elseif ($extension -eq '.pptx') {
        $noms = @($zip.Entries | Where-Object { $_.FullName -match '^ppt/slides/slide\d+\.xml$' } |
            Sort-Object { [int]($_.FullName -replace '\D', '') } | ForEach-Object { $_.FullName })
    }
    elseif ($extension -eq '.odt' -or $extension -eq '.odp') { $noms = @('content.xml') }
    else { throw "Format non pris en charge : $extension" }
    $morceaux = foreach ($nom in $noms) {
        $entree = $zip.GetEntry($nom)
        if ($null -eq $entree) { throw "Contenu introuvable dans le fichier : $nom" }
        $lecteur = New-Object IO.StreamReader($entree.Open(), [Text.Encoding]::UTF8)
        try { $lecteur.ReadToEnd() } finally { $lecteur.Dispose() }
    }
} finally { $zip.Dispose() }
# Retire le texte supprime en mode revision et les codes de champ, puis les balises.
$texte = ($morceaux -join "`n") -replace '(?s)<w:delText[^>]*>.*?</w:delText>|<w:instrText[^>]*>.*?</w:instrText>', '' `
    -replace '</w:p>|</a:p>|</text:p>|</text:h>', "`n" `
    -replace '<w:tab/>|<text:tab/>', "`t" -replace '<w:br/>|<a:br/>|<text:line-break/>', "`n" `
    -replace '<[^>]+>', ''
$texte = [Net.WebUtility]::HtmlDecode($texte)
[IO.File]::WriteAllText($Sortie, $texte, (New-Object Text.UTF8Encoding($false)))
Write-Output ("Texte extrait : " + $Sortie + " (" + $texte.Length + " caracteres)")
```

**macOS.** L'outil `textutil`, fourni avec le système, lit les .doc, .docx et .odt :

```bash
textutil -convert txt -output "tickets/contexte/sources/cadrage.txt" "/chemin/vers/cadrage.docx"
```

**Linux, ou un .pptx sous macOS.** Utilise `unzip` et `perl`. Pour un .docx :

```bash
f="/chemin/vers/cadrage.docx"; unzip -p "$f" word/document.xml | perl -pe 's/<w:delText[^>]*>.*?<\/w:delText>//g; s/<\/w:p>/\n/g; s/<w:tab\/>/\t/g; s/<[^>]+>//g; s/&lt;/</g; s/&gt;/>/g; s/&quot;/"/g; s/&apos;/\x27/g; s/&amp;/&/g' > "tickets/contexte/sources/$(basename "${f%.*}").txt"
```

Pour un .pptx, les diapositives doivent être lues dans l'ordre :

```bash
f="/chemin/vers/presentation.pptx"; for s in $(unzip -Z1 "$f" | grep -E '^ppt/slides/slide[0-9]+\.xml$' | sort -n -k1.17); do unzip -p "$f" "$s"; echo; done | perl -pe 's/<\/a:p>/\n/g; s/<[^>]+>//g; s/&lt;/</g; s/&gt;/>/g; s/&quot;/"/g; s/&apos;/\x27/g; s/&amp;/&/g' > "tickets/contexte/sources/$(basename "${f%.*}").txt"
```

Sous Windows, un ancien format (.doc, .ppt) ne s'extrait pas ainsi : utilise le moyen A, ou demande de l'enregistrer en .docx.

### PDF
1. Essaie d'abord ton outil de lecture : certains harnesses lisent les PDF.
2. Sinon, si `pdftotext` est installé : `pdftotext -layout "<fichier>.pdf" "<fichier>.txt"`.
3. Sinon, propose deux solutions au chef de projet. Il peut ouvrir le PDF, tout sélectionner (Ctrl+A), copier, puis coller le texte dans la conversation ou dans un fichier `.txt` de `sources/`. Il peut aussi ouvrir le PDF avec Word, qui le convertit, et l'enregistrer en .docx.

Un PDF scanné (des images, sans texte) n'est pas lisible : demande la version d'origine.

### Excel, CSV
Lis un CSV directement. Pour un fichier Excel, demande un export CSV des onglets utiles.

### Markdown, texte
Lis-les directement.

### Captures d'écran
Si ton harness lit les images, regarde-les et cite-les comme « capture fournie le JJ/MM/AAAA ». Une capture montre un état, pas une règle : ce qu'elle ne montre pas reste à demander.

### Figma
- **Lire l'URL** : dans `figma.com/design/<fileKey>/<nom>?node-id=<a>-<b>`, l'identifiant du cadre est `<a>:<b>` (remplace le tiret par deux-points). Pour une branche (`/design/<fileKey>/branch/<branchKey>/…`), prends `<branchKey>`. Un lien `figma.com/board/…` est un FigJam : lis-le avec `get_figjam`.
- **Être économe.** Selon l'abonnement et le type de siège Figma, le nombre d'appels au serveur MCP peut être très limité, à quelques appels par mois pour certains comptes. Ne lis que les cadres utiles au ticket, jamais un fichier entier. Si un appel est refusé (quota, droit d'accès), ne réessaie pas : demande une capture.
- **Lire un cadre**, dans cet ordre :
  1. `get_design_context` sur le cadre : textes, composants, structure. C'est l'appel principal.
  2. `get_screenshot`, seulement si la disposition compte pour le ticket ou si le contexte est ambigu.
  3. `get_comments`, si les designers annotent le fichier : leurs remarques précisent souvent un comportement.
  4. `get_metadata`, seulement sans `node-id` : il sert à trouver le cadre par son nom dans la page. Si plusieurs cadres conviennent, demande lequel.
- **Un parcours sur plusieurs écrans** : lis les cadres dans l'ordre du parcours, et note pour chacun ce qui change (nouveau champ, message, état). Un FigJam de parcours utilisateur se lit avec `get_figjam` : il donne les étapes et les embranchements, souvent mieux qu'une suite d'écrans.
- **Ce que tu relèves** : les libellés exacts (boutons, titres, champs, messages), les champs et leur caractère obligatoire s'il est indiqué, les états (vide, erreur, chargement, succès), les variantes (mobile, ordinateur) et les annotations.
- **Ce que tu n'en déduis pas** : une maquette ne dit ni les règles de gestion, ni les droits, ni les comportements en cas d'erreur qu'elle ne montre pas. Un écart entre la maquette et la demande devient une zone d'ombre.
- **Ce que la maquette apporte au refinement** : chaque élément visible que la demande ne mentionne pas est une question utile. Par exemple : un bouton « Annuler », un filtre, un état vide, un compteur ou une mention légale. Fait-il partie du ticket ? Que fait-il ?
- **La trace** : note chaque lien lu dans « Sources consultées » du fichier du ticket, avec le nom du cadre. Mets le lien dans le ticket là où ses exemples placent les maquettes.

## Relecture ciblée pendant un ticket

1. Regarde la rubrique « Où chercher quoi » de `produit.md`.
2. Cherche les mots-clés du besoin dans les textes de `tickets/contexte/sources/` avec ton outil de recherche, puis lis seulement les passages utiles.
3. Cite le passage dans le registre (source et section).
4. Si une source contredit `produit.md`, ou une autre source, ne tranche pas : ajoute la contradiction au registre, en citant les deux passages. Ne corrige `produit.md` qu'après la réponse du chef de projet.
