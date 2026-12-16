<#
.SYNOPSIS
  Writes translations back into a CrmTranslations zip, producing a new zip ready for "Import translations".
.PARAMETER Translations
  JSON object mapping item id (from extract.ps1) to translated text: { "Localized Labels|5": "..." }
.EXAMPLE
  .\apply.ps1 -ZipPath CrmTranslations_X.zip -Translations translations.json -Target 1025 -OutZip CrmTranslations_X_1025.zip
#>
param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Translations,
    [Parameter(Mandatory)][string]$Target,
    [string]$Source = '1033',
    [Parameter(Mandatory)][string]$OutZip
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$map = Get-Content $Translations -Raw -Encoding UTF8 | ConvertFrom-Json
$doc = Open-TranslationXml $ZipPath
$ns = Get-Ns $doc
$sheets = @{}
foreach ($s in Get-LanguageSheets $doc $ns $Source $Target) { $sheets[$s.Name] = $s }

$applied = 0; $missing = @()
foreach ($p in $map.PSObject.Properties) {
    $sheetName, $rowIdx = $p.Name -split '\|', 2
    $s = $sheets[$sheetName]
    if (-not $s -or [int]$rowIdx -ge $s.Rows.Count) { $missing += $p.Name; continue }
    $row = $s.Rows[[int]$rowIdx]
    $cells = Get-RowCells $row $ns
    # Make every cell's position explicit so inserting a cell cannot shift the others.
    foreach ($k in $cells.Keys) { $cells[$k].SetAttribute('Index', $script:SS, "$k") | Out-Null }
    $cell = $cells[$s.TgtCol]
    if (-not $cell) {
        $cell = $doc.CreateElement('Cell', $script:SS)
        $cell.SetAttribute('Index', $script:SS, "$($s.TgtCol)") | Out-Null
        $after = $cells.Keys | Where-Object { $_ -gt $s.TgtCol } | Sort-Object | Select-Object -First 1
        if ($after) { $row.InsertBefore($cell, $cells[$after]) | Out-Null } else { $row.AppendChild($cell) | Out-Null }
    }
    $data = $cell.SelectSingleNode('ss:Data', $ns)
    if (-not $data) {
        $data = $doc.CreateElement('Data', $script:SS)
        $data.SetAttribute('Type', $script:SS, 'String') | Out-Null
        $cell.AppendChild($data) | Out-Null
    }
    $data.InnerText = [string]$p.Value
    $applied++
}

# Rebuild the zip: copy every entry, replace CrmTranslations.xml.
$outFull = [IO.Path]::GetFullPath((Join-Path (Get-Location) $OutZip))
if (Test-Path $outFull) { Remove-Item $outFull }
$src = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $ZipPath))
$dst = [IO.Compression.ZipFile]::Open($outFull, 'Create')
try {
    foreach ($e in $src.Entries) {
        $ne = $dst.CreateEntry($e.FullName)
        $out = $ne.Open()
        if ($e.FullName -eq 'CrmTranslations.xml') {
            $ws = New-Object Xml.XmlWriterSettings
            $ws.Encoding = New-Object Text.UTF8Encoding $false
            $w = [Xml.XmlWriter]::Create($out, $ws); $doc.Save($w); $w.Close()
        } else {
            $in = $e.Open(); $in.CopyTo($out); $in.Close()
        }
        $out.Close()
    }
} finally { $src.Dispose(); $dst.Dispose() }

Write-Output "Applied $applied translations -> $outFull"
if ($missing) { Write-Warning "Unknown ids skipped: $($missing -join ', ')" }
