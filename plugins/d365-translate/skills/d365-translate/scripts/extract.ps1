<#
.SYNOPSIS
  Lists the texts in a CrmTranslations zip that need a translation. Each different text is listed ONCE,
  however many labels use it; apply.ps1 copies the translation to all of them (via <OutFile>.groups.json).
.EXAMPLE
  .\extract.ps1 -ZipPath in.zip -Source 1033 -Target 1025 -OutFile pending.json
.EXAMPLE
  # Only labels containing the word "Case" or "Work Order" (whole word, any case), even if already translated
  .\extract.ps1 -ZipPath in.zip -Target 1025 -Words 'Case','Work Order'
.EXAMPLE
  # New labels plus already translated ones that contain "Case"
  .\extract.ps1 -ZipPath in.zip -Target 1025 -Words 'Case' -PlusNew
.EXAMPLE
  # Only labels of the Work Order table
  .\extract.ps1 -ZipPath in.zip -Target 1025 -Entity 'Work Order','msdyn_workorder'
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Target,      # e.g. 1025 Arabic
    [string]$Source = '1033',                   # base language column
    [string]$OutFile = 'pending.json',
    [switch]$All,                               # also list labels that already have a translation
    [string[]]$Words,                           # only labels containing one of these words, translated or not
    [switch]$PlusNew,                           # with -Words: also every label without a translation
    [string[]]$Entity,                          # only rows whose "Entity name" equals one of these
    [string[]]$ExcludeIds                       # row ids to leave alone (names of tables the user skipped)
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$doc = Open-TranslationXml $ZipPath
$rows = Get-RowInfo $doc (Get-Ns $doc) $Source $Target
$existing = 0; $filtered = 0; $selected = 0
$wordRx = if ($Words) { '(?i)(?<![\p{L}\p{N}])(' + (($Words | ForEach-Object { [regex]::Escape($_.Trim()) }) -join '|') + ')(?![\p{L}\p{N}])' }
$groups = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)

foreach ($id in $rows.Keys) {
    $row = $rows[$id]
    if ($ExcludeIds -and $id -in $ExcludeIds) { $filtered++; continue }
    if ($Entity -and $row.entity -notin $Entity) { $filtered++; continue }
    $isNew = -not $row.old
    if ($wordRx) {
        if ($row.source -notmatch $wordRx -and -not ($PlusNew -and $isNew)) { $filtered++; continue }
    } elseif (-not $isNew -and -not $All) { $existing++; continue }
    if (-not $groups.Contains($row.source)) { $groups[$row.source] = New-Object System.Collections.Generic.List[string] }
    $groups[$row.source].Add($id); $selected++
}

$pending = New-Object System.Collections.Generic.List[string]
$members = New-Object System.Collections.Generic.List[string]
foreach ($src in $groups.Keys) {
    $ids = $groups[$src]
    $uses = @($ids | ForEach-Object { "$($rows[$_].entity) / $($rows[$_].column)" } | Group-Object)
    $usedIn = @($uses | Select-Object -First 5 | ForEach-Object { if ($_.Count -gt 1) { "$($_.Name) x$($_.Count)" } else { $_.Name } })
    if ($uses.Count -gt 5) { $usedIn += "+$($uses.Count - 5) more" }
    $item = [ordered]@{ id = $ids[0]; source = $src }
    $current = @($ids | ForEach-Object { $rows[$_].old } | Where-Object { $_ } | Select-Object -Unique)
    if ($current.Count -eq 1) { $item.current = [string]$current[0] } elseif ($current.Count) { $item.current = $current }
    $item.usedIn = $usedIn
    $pending.Add((ConvertTo-Json -InputObject $item -Depth 3 -Compress))
    $members.Add((ConvertTo-Json -InputObject ([ordered]@{ id = $ids[0]; members = $ids.ToArray() }) -Depth 3 -Compress))
}

$outPath = Resolve-OutPath $OutFile
$groupPath = [IO.Path]::ChangeExtension($outPath, '.groups.json')
$hash = (Get-FileHash -LiteralPath (Resolve-Path $ZipPath) -Algorithm SHA256).Hash
Write-Utf8 $outPath ("[`n" + ($pending -join ",`n") + "`n]")
Write-Utf8 $groupPath ("{`"zip`":`"$hash`",`"groups`":[`n" + ($members -join ",`n") + "`n]}")
$msg = "To translate: $($groups.Count) different texts, used by $selected labels   already translated (skipped): $existing"
if ($filtered) { $msg += "   not selected: $filtered" }
Write-Output "$msg   -> $OutFile + $(Split-Path $groupPath -Leaf)"
