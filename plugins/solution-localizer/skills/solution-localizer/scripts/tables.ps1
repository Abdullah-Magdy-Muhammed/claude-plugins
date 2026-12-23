<#
.SYNOPSIS
  Lists every table in a CrmTranslations zip with its name and plural name, and their current translation.
  The ids match extract.ps1 / apply.ps1, so a chosen name goes straight into translations.json.
.EXAMPLE
  .\tables.ps1 -ZipPath in.zip -Target 1025 -OutFile tables.json
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Target,      # e.g. 1025 Arabic
    [string]$Source = '1033',                   # base language column
    [string]$OutFile = 'tables.json'
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$doc = Open-TranslationXml $ZipPath
$ns = Get-Ns $doc
$tables = [ordered]@{}
$labels = @{}

foreach ($s in Get-LanguageSheets $doc $ns $Source $Target) {
    $entCol = $s.Header['Entity name']; $colCol = $s.Header['Object Column Name']
    if (-not $entCol -or -not $colCol) { continue }
    for ($r = $s.HeaderRowIndex + 1; $r -lt $s.Rows.Count; $r++) {
        $cells = Get-RowCells $s.Rows[$r] $ns
        $src = Get-CellText $cells[$s.SrcCol]
        if ([string]::IsNullOrWhiteSpace($src)) { continue }
        $ent = Get-CellText $cells[$entCol]
        $labels[$ent] = 1 + [int]$labels[$ent]
        $kind = Get-CellText $cells[$colCol]
        if ($kind -notin 'LocalizedName', 'LocalizedCollectionName') { continue }
        if (-not $tables.Contains($ent)) {
            $tables[$ent] = [ordered]@{ table = $ent; labels = 0; nameId = $null; name = ''; currentName = ''
                pluralId = $null; plural = ''; currentPlural = '' }
        }
        $t = $tables[$ent]; $id = "$($s.Name)|$r"; $tgt = Get-CellText $cells[$s.TgtCol]
        if ($kind -eq 'LocalizedName') { $t.nameId = $id; $t.name = $src; $t.currentName = $tgt }
        else { $t.pluralId = $id; $t.plural = $src; $t.currentPlural = $tgt }
    }
}

# Tables with the most labels first: those are the ones users see most.
$list = @(foreach ($k in $tables.Keys) { $tables[$k].labels = $labels[$k]; [pscustomobject]$tables[$k] }) |
    Sort-Object @{ Expression = 'labels'; Descending = $true }, name
$list = @($list)
$json = if ($list.Count) { [string](ConvertTo-Json -InputObject $list -Depth 4) } else { '[]' }
$outPath = [string](Join-Path (Get-Location).Path $OutFile)
[IO.File]::WriteAllText($outPath, $json, [Text.UTF8Encoding]::new($false))
$missing = @($list | Where-Object { -not $_.currentName -or -not $_.currentPlural }).Count
Write-Output "Tables: $($list.Count)   without a full translation: $missing   -> $OutFile"
$noName = @($labels.Keys | Where-Object { $_ -and -not $tables.Contains($_) } | Sort-Object)
if ($noName.Count) { Write-Output "Other names in the file with labels but no table-name row: $($noName -join ', ')" }
