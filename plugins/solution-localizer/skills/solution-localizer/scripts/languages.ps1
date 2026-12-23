<#
.SYNOPSIS
  Lists the languages installed in the environment, read from a CrmTranslations zip.
  Dataverse writes one column per enabled language, so the file shows exactly what can be a target.
.EXAMPLE
  .\languages.ps1 -ZipPath in.zip -OutFile languages.json
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [string]$OutFile = 'languages.json'
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$doc = Open-TranslationXml $ZipPath
$ns = Get-Ns $doc
$base = ''
$stats = [ordered]@{}   # LCID -> translated label count
$total = 0

foreach ($ws in $doc.SelectNodes('//ss:Worksheet', $ns)) {
    $langCols = $null
    foreach ($row in $ws.SelectNodes('ss:Table/ss:Row', $ns)) {
        $cells = Get-RowCells $row $ns
        if (-not $langCols) {
            # Information sheet: "Base language ID:" | 1033
            if ((Get-CellText $cells[1]).Trim() -like 'Base language ID*') { $base = (Get-CellText $cells[2]).Trim(); break }
            $texts = @($cells.Keys | ForEach-Object { (Get-CellText $cells[$_]).Trim() })
            if (-not ($texts -match 'name|key')) { continue }
            $found = [ordered]@{}
            foreach ($k in ($cells.Keys | Sort-Object)) {
                $h = (Get-CellText $cells[$k]).Trim()
                if ($h -match '^\d{4,5}$') { $found[$h] = $k }
            }
            if (-not $found.Count) { continue }
            $langCols = $found
            foreach ($l in $langCols.Keys) { if (-not $stats.Contains($l)) { $stats[$l] = 0 } }
            continue
        }
        if ($base -and $langCols.Contains($base) -and [string]::IsNullOrWhiteSpace((Get-CellText $cells[$langCols[$base]]))) { continue }
        $total++
        foreach ($l in $langCols.Keys) { if (Get-CellText $cells[$langCols[$l]]) { $stats[$l]++ } }
    }
}
if (-not $stats.Count) { throw "No language columns found in $ZipPath" }
if (-not $base) { $base = if ($stats.Contains('1033')) { '1033' } else { @($stats.Keys)[0] } }

$list = @(foreach ($l in $stats.Keys) {
    $name = "Language $l"; $native = ''
    try { $c = [Globalization.CultureInfo]::GetCultureInfo([int]$l); $name = $c.EnglishName; $native = $c.NativeName } catch { }
    [pscustomobject][ordered]@{ lcid = $l; name = $name; nativeName = $native; isBase = ($l -eq $base); labels = $total; translated = $stats[$l] }
})
$outPath = [string](Join-Path (Get-Location).Path $OutFile)
[IO.File]::WriteAllText($outPath, [string](ConvertTo-Json -InputObject $list -Depth 3), [Text.UTF8Encoding]::new($false))
Write-Output "Base language: $base"
foreach ($t in $list | Where-Object { -not $_.isBase }) { Write-Output "Target: $($t.lcid) $($t.name) - $($t.translated) of $($t.labels) labels translated" }
if ($list.Count -lt 2) { Write-Output 'No target language is installed in this environment.' }
Write-Output "-> $OutFile"
