<#
.SYNOPSIS
  Lists the labels in a CrmTranslations zip that still need a translation.
.EXAMPLE
  .\extract.ps1 -ZipPath C:\Downloads\CrmTranslations_X.zip -Target 1025 -OutFile pending.json
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Target,      # e.g. 1025 Arabic
    [string]$Source = '1033',                   # base language column
    [string]$OutFile = 'pending.json',
    [switch]$All                                # also re-list rows that already have a translation
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$doc = Open-TranslationXml $ZipPath
$ns = Get-Ns $doc
$items = New-Object System.Collections.Generic.List[object]
$existing = 0

foreach ($s in Get-LanguageSheets $doc $ns $Source $Target) {
    for ($r = $s.HeaderRowIndex + 1; $r -lt $s.Rows.Count; $r++) {
        $cells = Get-RowCells $s.Rows[$r] $ns
        $src = Get-CellText $cells[$s.SrcCol]
        $tgt = Get-CellText $cells[$s.TgtCol]
        if ([string]::IsNullOrWhiteSpace($src)) { continue }
        if ($tgt -and -not $All) { $existing++; continue }
        $ctx = [ordered]@{}
        foreach ($h in $s.Header.Keys) {
            if ($h -in @($Source, $Target) -or $h -match '^\d{4}$' -or $h -like 'Object ID*') { continue }
            $v = Get-CellText $cells[$s.Header[$h]]
            if ($v) { $ctx[$h] = $v }
        }
        $items.Add([pscustomobject]@{ id = "$($s.Name)|$r"; context = [pscustomobject]$ctx; source = $src; current = $tgt })
    }
}

$json = if ($items.Count) { [string](ConvertTo-Json -InputObject $items.ToArray() -Depth 5) } else { '[]' }
$outPath = [string](Join-Path (Get-Location).Path $OutFile)
[IO.File]::WriteAllText($outPath, $json, [Text.UTF8Encoding]::new($false))
Write-Output "To translate: $($items.Count)   already translated (skipped): $existing   -> $OutFile"
