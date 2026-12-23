<#
.SYNOPSIS
  Checks the translations, then writes a CrmTranslations zip ready for "Import translations", an undo zip with the
  previous texts, and review.csv. If the check finds an error, nothing is written except check.json.
.PARAMETER Translations
  translations.json { "<id>": "text" } with ids from extract.ps1 / tables.ps1, or an edited review.csv.
  "<id>@<entity>": "text" gives one table a different translation of the same text.
.PARAMETER Groups
  The .groups.json written by extract.ps1: copies each translation to every label with the same text.
.PARAMETER Full
  Keep every row in the output zip. By default only the changed rows are kept.
.EXAMPLE
  .\apply.ps1 -ZipPath in.zip -Translations translations.json -Groups pending.groups.json -Target 1025 -OutZip out.zip
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Translations,
    [Parameter(Mandatory)][string]$Target,
    [string]$Source = '1033',
    [Parameter(Mandatory)][string]$OutZip,
    [string]$Groups,
    [string]$UndoZip = 'undo.zip',
    [string]$ReviewCsv = 'review.csv',
    [string]$CheckFile = 'check.json',
    [switch]$Full
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

# Results of an earlier run must not be mistaken for this one, also when the check fails.
$inFull = (Resolve-Path $ZipPath).Path; $outFull = Resolve-OutPath $OutZip; $undoPath = Resolve-OutPath $UndoZip
if ($inFull -in $outFull, $undoPath) { throw 'OutZip and UndoZip must not be the input zip.' }
foreach ($f in $outFull, $undoPath) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f } }

$doc = Open-TranslationXml $ZipPath
$rows = Get-RowInfo $doc (Get-Ns $doc) $Source $Target
$errors = New-Object System.Collections.Generic.List[object]
$warnings = New-Object System.Collections.Generic.List[object]
function Add-Issue($list, [string]$problem, [string]$id, [string]$src, [string]$text) {
    $list.Add([pscustomobject][ordered]@{ problem = $problem; id = $id; source = $src; text = $text })
}

# 1. Read the translations and spread each one to all labels with the same text.
$given = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)
$isCsv = [IO.Path]::GetExtension($Translations) -eq '.csv'
if ($isCsv) {
    $first = Get-Content $Translations -TotalCount 1 -Encoding UTF8
    $delim = if ($first -match "`t") { "`t" } elseif ($first -match ';' -and $first -notmatch ',') { ';' } else { ',' }
    foreach ($r in Import-Csv $Translations -Delimiter $delim -Encoding UTF8) { $given[$r.id] = [string]$r.new }
} else {
    $json = Get-Content $Translations -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($p in $json.PSObject.Properties) { $given[$p.Name] = [string]$p.Value }
}
$members = @{}
if ($Groups -and -not $isCsv) {
    $g = Get-Content $Groups -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($g.zip -ne (Get-FileHash -LiteralPath (Resolve-Path $ZipPath) -Algorithm SHA256).Hash) { throw "$Groups was made from a different export than $ZipPath. Run extract.ps1 again." }
    foreach ($x in $g.groups) { $members[$x.id] = @($x.members) }
} elseif (-not $isCsv) { Write-Warning 'No -Groups file: only the exact ids are translated, not the other labels with the same text.' }

$map = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)
$plain = @($given.Keys | Where-Object { $_ -notmatch '\|\d+@' })
# Same text everywhere, then per-table exceptions, then ids given on their own (e.g. table names): the most specific wins.
foreach ($id in $plain) { if ($members.ContainsKey($id)) { foreach ($m in $members[$id]) { $map[$m] = $given[$id] } } }
foreach ($key in @($given.Keys | Where-Object { $_ -match '\|\d+@' })) {
    $id, $ent = $key -split '(?<=\|\d+)@', 2
    $hit = @(@(if ($members.ContainsKey($id)) { $members[$id] } else { $id }) | Where-Object { $rows.Contains($_) -and $rows[$_].entity -eq $ent })
    if (-not $hit.Count) { Add-Issue $errors 'Unknown id or table' $key '' $given[$key] }
    foreach ($m in $hit) { $map[$m] = $given[$key] }
}
foreach ($id in $plain) { if (-not $members.ContainsKey($id)) { $map[$id] = $given[$id] } }

# 2. Check.
$rx = '\{[^{}]*\}|%[sd]\b'
$scripts = @{ '1025' = '\p{IsArabic}'; '1065' = '\p{IsArabic}'; '1056' = '\p{IsArabic}'; '1037' = '\p{IsHebrew}'; '1049' = '\p{IsCyrillic}'; '1058' = '\p{IsCyrillic}'; '1032' = '\p{IsGreek}' }
$nameCols = 'displayname', 'name', 'friendlyname', 'localizedname', 'localizedcollectionname'
$seen = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($id in @($map.Keys)) {
    $new = $map[$id]
    if (-not $rows.Contains($id)) { Add-Issue $errors 'Unknown id' $id '' $new; continue }
    $row = $rows[$id]
    if (-not $seen.Add("$($row.source)`0$new")) { continue }   # report a repeated text once
    if ([string]::IsNullOrWhiteSpace($new)) { Add-Issue $errors 'Empty translation' $id $row.source $new; continue }
    $a = @([regex]::Matches($row.source, $rx) | ForEach-Object { $_.Value } | Sort-Object) -join ' '
    $b = @([regex]::Matches($new, $rx) | ForEach-Object { $_.Value } | Sort-Object) -join ' '
    if ($a -cne $b) { Add-Issue $errors 'Placeholder missing or changed' $id $row.source $new }
    if ($new.Length -gt 500) { Add-Issue $errors 'Longer than 500 characters (Dataverse import limit)' $id $row.source $new }
    elseif ($new.Length -gt 100 -and $row.column -in $nameCols -and $new.Length -gt $row.source.Length) { Add-Issue $warnings 'Long name (over 100 characters)' $id $row.source $new }
    if ($new -ceq $row.source) { Add-Issue $warnings 'Same as the source text' $id $row.source $new }
    elseif ($scripts[$Target] -and $row.source -match '\p{L}{2}' -and $new -notmatch $scripts[$Target]) { Add-Issue $warnings 'Not written in the target language' $id $row.source $new }
}
# Same source text ending up with two translations, counting labels this run does not touch.
$touchedSources = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
foreach ($id in $map.Keys) { if ($rows.Contains($id)) { $touchedSources.Add($rows[$id].source) | Out-Null } }
$final = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
foreach ($id in $rows.Keys) {
    $src = $rows[$id].source
    if (-not $touchedSources.Contains($src)) { continue }
    $t = if ($map.Contains($id)) { $map[$id] } else { $rows[$id].old }
    if (-not $t) { continue }
    if (-not $final.ContainsKey($src)) { $final[$src] = New-Object System.Collections.Generic.List[string] }
    if (-not $final[$src].Contains($t)) { $final[$src].Add($t) }
}
foreach ($src in $final.Keys) { if ($final[$src].Count -gt 1) { Add-Issue $warnings 'Same text translated in different ways' '' $src ($final[$src] -join ' / ') } }
$left = @($members.Keys | Where-Object { -not $given.Contains($_) })
if ($left.Count) { Add-Issue $warnings "$($left.Count) texts from the list have no translation" (($left | Select-Object -First 20) -join ', ') '' '' }

$report = [ordered]@{ ok = ($errors.Count -eq 0); errors = $errors.ToArray(); warnings = $warnings.ToArray() }
Write-Utf8 (Resolve-OutPath $CheckFile) ([string](ConvertTo-Json -InputObject $report -Depth 4))
foreach ($set in @(@('ERROR', $errors), @('Review', $warnings))) {
    foreach ($grp in $set[1] | Group-Object problem) { Write-Output "$($set[0]): $($grp.Name) - $($grp.Count)" }
}
if ($errors.Count) { throw "CHECK FAILED: $($errors.Count) errors, no zip written. See $CheckFile, fix the translations and run again." }

# 3. Write the files. Rows whose text does not change are left out of the import.
$change = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)
$undo = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)
$fresh = 0
$review = foreach ($id in $map.Keys) {
    $row = $rows[$id]
    if ($map[$id] -cne $row.old) {
        $change[$id] = $map[$id]
        if ($row.old) { $undo[$id] = $row.old } else { $fresh++ }
    }
    [pscustomobject][ordered]@{ id = $id; entity = $row.entity; column = $row.column; source = $row.source; old = $row.old; new = $map[$id] }
}
if (-not $isCsv -and $review) { Write-Utf8 (Resolve-OutPath $ReviewCsv) ((($review | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n") $true }
if (-not $change.Count) { Write-Output 'Check OK. Nothing to import: every label already has this translation.'; return }
$removed = Save-TranslationZip $ZipPath $change $Source $Target $outFull ([bool]$Full)
$trimMsg = if ($Full) { 'full file' } else { "left out $removed unchanged" }
Write-Output "Check OK. $($change.Count) labels to import ($trimMsg) -> $outFull"
if ($undo.Count) {
    Save-TranslationZip $ZipPath $undo $Source $Target $undoPath $false | Out-Null
    Write-Output "Undo file: previous text of $($undo.Count) labels -> $undoPath"
}
if ($fresh) { Write-Output "$fresh labels had no translation before; undo cannot empty them again." }
