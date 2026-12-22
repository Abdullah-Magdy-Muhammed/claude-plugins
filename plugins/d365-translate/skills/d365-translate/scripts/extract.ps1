<#
.SYNOPSIS
  Lists the labels in a CrmTranslations zip that still need a translation.
.EXAMPLE
  .\extract.ps1 -ZipPath C:\Downloads\CrmTranslations_X.zip -Target 1025 -OutFile pending.json
.EXAMPLE
  # Only labels containing the word "Case" or "Work Order" (whole word, any case), even if already translated
  .\extract.ps1 -ZipPath X.zip -Target 1025 -Words 'Case','Work Order'
.EXAMPLE
  # Only labels of the Work Order table
  .\extract.ps1 -ZipPath X.zip -Target 1025 -Entity 'Work Order','msdyn_workorder'
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Target,      # e.g. 1025 Arabic
    [string]$Source = '1033',                   # base language column
    [string]$OutFile = 'pending.json',
    [switch]$All,                               # also re-list rows that already have a translation
    [string[]]$Words,                           # only labels containing one of these words; implies -All for them
    [string[]]$Entity                           # only rows whose "Entity name" equals one of these
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$doc = Open-TranslationXml $ZipPath
$ns = Get-Ns $doc
$items = New-Object System.Collections.Generic.List[object]
$existing = 0; $filtered = 0
$wordRx = if ($Words) { '(?i)(?<![\p{L}\p{N}])(' + (($Words | ForEach-Object { [regex]::Escape($_.Trim()) }) -join '|') + ')(?![\p{L}\p{N}])' }

foreach ($s in Get-LanguageSheets $doc $ns $Source $Target) {
    $entCol = $s.Header['Entity name']
    for ($r = $s.HeaderRowIndex + 1; $r -lt $s.Rows.Count; $r++) {
        $cells = Get-RowCells $s.Rows[$r] $ns
        $src = Get-CellText $cells[$s.SrcCol]
        $tgt = Get-CellText $cells[$s.TgtCol]
        if ([string]::IsNullOrWhiteSpace($src)) { continue }
        if ($Entity -and $entCol -and ((Get-CellText $cells[$entCol]) -notin $Entity)) { $filtered++; continue }
        if ($wordRx -and $src -notmatch $wordRx) { $filtered++; continue }
        if ($tgt -and -not $All -and -not $Words) { $existing++; continue }
        $ctx = [ordered]@{}
        foreach ($h in $s.Header.Keys) {
            if ($h -in @($Source, $Target) -or $h -match '^\d{4,5}$' -or $h -like 'Object ID*') { continue }
            $v = Get-CellText $cells[$s.Header[$h]]
            if ($v) { $ctx[$h] = $v }
        }
        $items.Add([pscustomobject]@{ id = "$($s.Name)|$r"; context = [pscustomobject]$ctx; source = $src; current = $tgt })
    }
}

$json = if ($items.Count) { [string](ConvertTo-Json -InputObject $items.ToArray() -Depth 5) } else { '[]' }
$outPath = [string](Join-Path (Get-Location).Path $OutFile)
[IO.File]::WriteAllText($outPath, $json, [Text.UTF8Encoding]::new($false))
$msg = "To translate: $($items.Count)   already translated (skipped): $existing"
if ($Words -or $Entity) { $msg += "   not matching filter: $filtered" }
Write-Output "$msg   -> $OutFile"
