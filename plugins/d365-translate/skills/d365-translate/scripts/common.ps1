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

# Name of the column that says what kind of label a row is (differs per sheet).
function Get-RowKind($sheet, $cells) {
    foreach ($h in 'Object Column Name', 'Display String Key') {
        if ($sheet.Header.ContainsKey($h)) { return (Get-CellText $cells[$sheet.Header[$h]]) }
    }
    return ''
}

# Ordered map: row id ("Sheet|rowIndex") -> @{ entity; column; source; old } for every row with a source text.
function Get-RowInfo($doc, $ns, [string]$Source, [string]$Target) {
    $rows = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)
    foreach ($s in Get-LanguageSheets $doc $ns $Source $Target) {
        $entCol = $s.Header['Entity name']
        for ($r = $s.HeaderRowIndex + 1; $r -lt $s.Rows.Count; $r++) {
            $cells = Get-RowCells $s.Rows[$r] $ns
            $src = Get-CellText $cells[$s.SrcCol]
            if ([string]::IsNullOrWhiteSpace($src)) { continue }
            $ent = if ($entCol) { Get-CellText $cells[$entCol] } else { '' }
            $rows["$($s.Name)|$r"] = @{ entity = $ent; column = (Get-RowKind $s $cells)
                source = $src; old = (Get-CellText $cells[$s.TgtCol]) }
        }
    }
    return ,$rows
}

function Write-Utf8([string]$Path, [string]$Text, [bool]$Bom = $false) {
    [IO.File]::WriteAllText($Path, $Text, [Text.UTF8Encoding]::new($Bom))
}

function Resolve-OutPath([string]$Path) {
    if ([IO.Path]::IsPathRooted($Path)) { return $Path }
    return [IO.Path]::GetFullPath((Join-Path (Get-Location).Path $Path))
}

# Writes $Map (row id -> text) into a copy of the zip. Without -Full only the rows in $Map are kept, so the
# file Dataverse has to import is small and the import finishes fast (large full files time out in the UI).
# Returns the number of rows removed.
function Save-TranslationZip([string]$ZipPath, $Map, [string]$Source, [string]$Target, [string]$OutPath, [bool]$Full) {
    $doc = Open-TranslationXml $ZipPath
    $ns = Get-Ns $doc
    $sheets = @{}
    foreach ($s in Get-LanguageSheets $doc $ns $Source $Target) { $sheets[$s.Name] = $s }
    $touched = New-Object 'System.Collections.Generic.HashSet[object]'
    foreach ($id in $Map.Keys) {
        $sheetName, $rowIdx = $id -split '\|', 2
        $s = $sheets[$sheetName]
        $row = $s.Rows[[int]$rowIdx]
        $touched.Add($row) | Out-Null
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
        $data.InnerText = [string]$Map[$id]
    }

    $removed = 0
    if (-not $Full) {
        foreach ($s in $sheets.Values) {
            for ($r = $s.HeaderRowIndex + 1; $r -lt $s.Rows.Count; $r++) {
                $row = $s.Rows[$r]
                if (-not $touched.Contains($row)) { $row.ParentNode.RemoveChild($row) | Out-Null; $removed++ }
            }
            $table = $s.Rows[0].ParentNode
            # Row counts / absolute row positions are no longer valid after trimming.
            $table.RemoveAttribute('ExpandedRowCount', $script:SS)
            foreach ($row in $table.SelectNodes('ss:Row', $ns)) { $row.RemoveAttribute('Index', $script:SS) }
        }
    }

    # Rebuild the zip: copy every entry, replace CrmTranslations.xml.
    if (Test-Path -LiteralPath $OutPath) { Remove-Item -LiteralPath $OutPath }
    $src = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $ZipPath))
    $dst = [IO.Compression.ZipFile]::Open($OutPath, 'Create')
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
    return $removed
}
