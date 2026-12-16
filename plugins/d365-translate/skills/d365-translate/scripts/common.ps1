# Shared helpers for reading/writing CrmTranslations.xml (Excel 2003 SpreadsheetML).
$script:SS = 'urn:schemas-microsoft-com:office:spreadsheet'

function Open-TranslationXml([string]$ZipPath) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $ZipPath))
    try {
        $entry = $zip.Entries | Where-Object { $_.FullName -eq 'CrmTranslations.xml' }
        if (-not $entry) { throw "CrmTranslations.xml not found in $ZipPath" }
        $reader = New-Object IO.StreamReader($entry.Open(), [Text.Encoding]::UTF8)
        $text = $reader.ReadToEnd(); $reader.Close()
    } finally { $zip.Dispose() }
    $doc = New-Object Xml.XmlDocument
    $doc.PreserveWhitespace = $true
    $doc.LoadXml($text)
    return $doc
}

function Get-Ns($doc) {
    $ns = New-Object Xml.XmlNamespaceManager $doc.NameTable
    $ns.AddNamespace('ss', $script:SS)
    return ,$ns   # comma: stop PowerShell unrolling the (enumerable) namespace manager
}

# Returns hashtable: 1-based column index -> Cell element (honours ss:Index on sparse rows).
function Get-RowCells($row, $ns) {
    $map = @{}; $col = 0
    foreach ($c in $row.SelectNodes('ss:Cell', $ns)) {
        $idx = $c.GetAttribute('Index', $script:SS)
        if ($idx) { $col = [int]$idx } else { $col++ }
        $map[$col] = $c
    }
    return $map
}

function Get-CellText($cell) { if ($cell) { return $cell.InnerText } else { return '' } }

# Yields one object per worksheet that has both language columns:
# @{ Name; Rows; Header (name->col); SrcCol; TgtCol; HeaderRowIndex }
function Get-LanguageSheets($doc, $ns, [string]$Source, [string]$Target) {
    foreach ($ws in $doc.SelectNodes('//ss:Worksheet', $ns)) {
        $name = $ws.GetAttribute('Name', $script:SS)
        $rows = @($ws.SelectNodes('ss:Table/ss:Row', $ns))
        for ($i = 0; $i -lt $rows.Count; $i++) {
            $cells = Get-RowCells $rows[$i] $ns
            $header = @{}
            foreach ($k in $cells.Keys) { $header[(Get-CellText $cells[$k]).Trim()] = $k }
            # Header row = first row whose cells include the source LCID plus a name column
            # (skips the 'Information' sheet, which also contains "1033" as a value).
            if ($header.ContainsKey($Source) -and ($header.Keys -match 'name|key')) {
                if (-not $header.ContainsKey($Target)) {
                    Write-Warning "Sheet '$name' has no $Target column. Enable that language in the environment and export again."
                    break
                }
                [pscustomobject]@{ Name = $name; Rows = $rows; Header = $header
                    SrcCol = $header[$Source]; TgtCol = $header[$Target]; HeaderRowIndex = $i }
                break
            }
        }
    }
}
