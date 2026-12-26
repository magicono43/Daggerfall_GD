#Requires -Version 7.0

<#
.SYNOPSIS
Navigate the pinned Daggerfall Unity 1.1.1 source without building or running it.
.DESCRIPTION
Run -Build once and when a source change is reported. Only -Build writes
tools/.dfu-index.tsv (ignored, declaration metadata only). Queries check
file names, contents and index integrity. No arguments shows the inventory.
The reference root is reference_material/daggerfall-unity-1.1.1-cve-2025.
Paths are relative to Assets/. C# scope is Scripts, Game/Addons and Editor.

-Find searches declaration names by substring. -Kind file searches paths.
-Exact, -Read, -Refs, -Key and paths are case-sensitive.
Use -Kind to filter, -Under for a folder and -File for a
unique path suffix or an outline. -Read accepts Type.Member or a short name.
Ambiguous reads preview the first source line. Select an overload with
-Line and the declaration's starting line.
-Limit and -Skip page results (20 matches or 80 source lines including
adjacent /// comments). -All expands. Missing or ambiguous -Read exits 1,
index or path errors exit 2. Use -Refs for inactive branches or resource IDs.

The PowerShell-bundled Roslyn parser uses default preprocessor symbols.
Check conditional variants separately. -Refs finds literal text on C# lines,
including strings, comments, declarations and inactive branches. Check actual
callers, signatures, overrides, events and resources before drawing conclusions.
-Key reads the pinned Unity shared and English string tables live by ID.
It shows raw serialized text. Check the master CSV, other data sources and
runtime fallbacks separately. VersionInfo.cs identifies only the version file.
.EXAMPLE
& ./tools/dfu_index.ps1 -Build
.EXAMPLE
& ./tools/dfu_index.ps1 -Find Inventory -Kind class
.EXAMPLE
& ./tools/dfu_index.ps1 -File DaggerfallInventoryWindow.cs -Kind method
.EXAMPLE
& ./tools/dfu_index.ps1 -Read DaggerfallInventoryWindow.EquipItem
.EXAMPLE
& ./tools/dfu_index.ps1 -Refs INVE00I0.IMG -Under Scripts/Game
.EXAMPLE
& ./tools/dfu_index.ps1 -Key wagonFullGold
#>
[CmdletBinding(DefaultParameterSetName='Find')]
param(
    [Parameter(Mandatory,ParameterSetName='Build')][switch]$Build,
    [Parameter(Position=0,ParameterSetName='Find')][string]$Find,
    [Parameter(ParameterSetName='Find')]
    [ValidateSet('file','class','struct','interface','record','enum','enummember','delegate','method',
        'constructor','destructor','field','const','property','indexer','event','operator','conversionoperator')]
    [string]$Kind,
    [Parameter(ParameterSetName='Find')][switch]$Exact,
    [Parameter(Mandatory,ParameterSetName='Read')][ValidateNotNullOrEmpty()][string]$Read,
    [Parameter(ParameterSetName='Read')][ValidateRange(1,2147483647)][int]$Line,
    [Parameter(Mandatory,ParameterSetName='Refs')][ValidateNotNullOrEmpty()][string]$Refs,
    [Parameter(Mandatory,ParameterSetName='Key')][ValidateNotNullOrEmpty()][string]$Key,
    [Parameter(ParameterSetName='Find')][Parameter(ParameterSetName='Read')][Parameter(ParameterSetName='Refs')]
    [ValidateNotNullOrEmpty()][string]$File,
    [Parameter(ParameterSetName='Find')][Parameter(ParameterSetName='Read')][Parameter(ParameterSetName='Refs')]
    [ValidateNotNullOrEmpty()][string]$Under,
    [ValidateRange(1,10000)][int]$Limit = 20,
    [ValidateRange(0,2147483647)][int]$Skip = 0,
    [switch]$All
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3
$assets = [IO.Path]::GetFullPath("$PSScriptRoot/../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets")
$cache = "$PSScriptRoot/.dfu-index.tsv"
$utf8 = [Text.UTF8Encoding]::new($false,$true)
$versionHash = '4c39e46bc10eb8ea96511a16fc0096466ef16059989512fafe9350782b77e166'
$rebuild = 'Run & ./tools/dfu_index.ps1 -Build'

function Assert-LocalSource([string]$Path) {
    if ([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint) {
        throw "Unexpected link in pinned input: $Path"
    }
}

function Get-CSharpPaths([IO.DirectoryInfo]$Folder) {
    Assert-LocalSource $Folder.FullName
    foreach ($entry in $Folder.EnumerateFileSystemInfos()) {
        if ($entry.Name.StartsWith('.')) { continue }
        if ($entry -is [IO.DirectoryInfo]) { Get-CSharpPaths $entry }
        elseif ($entry.Extension -ceq '.cs') {
            Assert-LocalSource $entry.FullName
            [IO.Path]::GetRelativePath($assets,$entry.FullName).Replace('\','/')
        }
    }
}

function Get-Digest([byte[]]$Bytes) {
    $hash = [Security.Cryptography.SHA256]::Create()
    try { [Convert]::ToBase64String($hash.ComputeHash($Bytes)) }
    finally { $hash.Dispose() }
}

function Get-SourceSnapshot {
    # Read once. Hash and display the same text. Never open a path from the
    # generated index or a user query. Include additions, renames and removals.
    Assert-LocalSource "$assets/Game"
    [string[]]$paths = @(foreach ($dir in 'Scripts','Game/Addons','Editor') { Get-CSharpPaths "$assets/$dir" })
    [Array]::Sort($paths,[StringComparer]::Ordinal)
    $sources = [Collections.Specialized.OrderedDictionary]::new([StringComparer]::Ordinal)
    $manifest = [Text.StringBuilder]::new()
    foreach ($path in $paths) {
        # ReadAllText detects both UTF-8 and UTF-16 byte order marks in DFU.
        $text = [IO.File]::ReadAllText("$assets/$path",$utf8).Replace("`r`n","`n")
        [void]$manifest.Append("$path`t$(Get-Digest $utf8.GetBytes($text))`n")
        $sources.Add($path,$text)
    }
    [pscustomobject]@{ Text=$sources; Id=(Get-Digest $utf8.GetBytes($manifest.ToString())) }
}

# Only walk namespaces and declared members. Skip bodies and locals.
# Each file section holds start, end, kind and type-qualified name.
function Add-Declarations($Tree,$Members,[string]$Prefix,[Text.StringBuilder]$OutputText) {
    foreach ($node in $Members) {
        $type = $node.GetType().Name
        if ($type -in 'NamespaceDeclarationSyntax','FileScopedNamespaceDeclarationSyntax') {
            Add-Declarations $Tree $node.Members $Prefix $OutputText
            continue
        }
        $kind = $type.Replace('DeclarationSyntax','').ToLowerInvariant()
        $nested = $kind -in 'class','struct','interface','enum','record'
        $names = switch ($kind) {
            'field' { $node.Declaration.Variables.Identifier.ValueText }
            'eventfield' { $node.Declaration.Variables.Identifier.ValueText }
            'indexer' { 'this' }
            'operator' { 'operator' + $node.OperatorToken.Text }
            'conversionoperator' { $node.ImplicitOrExplicitKeyword.Text + ' operator ' + $node.Type.ToString() }
            'destructor' { '~' + $node.Identifier.ValueText }
            default { $node.Identifier.ValueText }
        }
        if ($kind -eq 'eventfield') { $kind = 'event' }
        if ($kind -eq 'field' -and $node.Modifiers.Count -and $node.Modifiers.Text -contains 'const') { $kind = 'const' }
        $span = $Tree.GetLineSpan($node.Span)
        $start = $span.StartLinePosition.Line+1
        $end = $span.EndLinePosition.Line+1
        foreach ($name in $names) {
            [void]$OutputText.Append("$start`t$end`t$kind`t$Prefix$name`n")
        }
        if ($nested) { Add-Declarations $Tree $node.Members "$Prefix$names." $OutputText }
    }
}

function New-Catalog($Sources) {
    $body = [Text.StringBuilder]::new()
    foreach ($path in $Sources.Keys) {
        $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($Sources[$path])
        $root = $tree.GetRoot()
        if ($root.ContainsDiagnostics) {
            foreach ($issue in $tree.GetDiagnostics()) {
                if ($issue.Severity -eq 'Error') { throw "$path $issue" }
            }
        }
        [void]$body.Append("@$path`n")
        Add-Declarations $tree $root.Members '' $body
    }
    $body.ToString()
}

function Get-Catalog([string]$Saved,[string]$SourceId) {
    $header,$body = $Saved -split "`n",2
    if (!$body -or $header -cne "DFU1`t$SourceId`t$(Get-Digest $utf8.GetBytes($body))") {
        throw "Missing, outdated or damaged index. $rebuild"
    }
    $body
}

function Get-AssetPath([string]$Value) {
    $path = $Value.Replace('\','/') -creplace '^(?:\./)?(?:Assets/)?',''
    if (!$path -or $path -match '(^/|:|(?:^|/)\.\.(?:/|$))') { throw "Use a path relative to Assets/: $Value" }
    $path.TrimEnd('/')
}

function Get-StringLocations([string]$Shared,[string]$English,[string]$Name) {
    # This is the layout of the pinned Unity tables. Join by table-local id,
    # never by position or by equating the string key with its numeric id.
    $pattern = '(?m)^  - m_Id: (-?\d+)\n    m_Key: ' + [regex]::Escape($Name) + '$'
    foreach ($entry in [regex]::Matches($Shared,$pattern)) {
        $id = $entry.Groups[1].Value
        $keyLine = $Shared.Substring(0,$entry.Index).Split("`n").Length+1
        $value = [regex]::Match($English,"(?m)^  - m_Id: $id\n    m_Localized: *(.*)$")
        $detail = "id $id | Shared Data:$keyLine"
        if (!$value.Success) { "$detail | English entry missing"; continue }
        $valueLine = $English.Substring(0,$value.Index).Split("`n").Length+1
        $preview = $value.Groups[1].Value
        if ($preview.Length -gt 120) { $preview = $preview.Substring(0,120)+'…' }
        "$detail | en:$valueLine | $preview"
    }
}

function Find-Keys([string]$Name) {
    $folder = "$assets/Localization/StringTables"
    Assert-LocalSource "$assets/Localization"
    Assert-LocalSource $folder
    $tables = [IO.Directory]::GetFiles($folder,'* Shared Data.asset')
    [Array]::Sort($tables,[StringComparer]::Ordinal)
    foreach ($shared in $tables) {
        Assert-LocalSource $shared
        $text = [IO.File]::ReadAllText($shared,$utf8).Replace("`r`n","`n")
        if (!$text.Contains("m_Key: $Name`n")) { continue }
        $table = [IO.Path]::GetFileName($shared).Replace(' Shared Data.asset','')
        $english = "$folder/$($table)_en.asset"
        Assert-LocalSource $english
        $en = [IO.File]::ReadAllText($english,$utf8).Replace("`r`n","`n")
        foreach ($detail in Get-StringLocations $text $en $Name) {
            [pscustomobject]@{ Path=$table; Detail=$detail }
        }
    }
}

function Find-ReferenceLines([string]$Path,[string]$Text,[string]$Entries,[regex]$Pattern) {
    $lines = $Text.Split("`n")
    $members = $Entries.TrimEnd().Split("`n",[StringSplitOptions]::RemoveEmptyEntries)
    $i = 0
    $stack = [Collections.Generic.Stack[object]]::new()
    for ($n=1; $n -le $lines.Length; $n++) {
        if (!$Pattern.IsMatch($lines[$n-1])) { continue }
        while ($i -lt $members.Length) {
            $start,$end,$kind,$symbol = $members[$i] -split "`t",4
            if ([int]$start -gt $n) { break }
            if ([int]$end -ge $n) { $stack.Push(@([int]$end,$symbol)) }
            $i++
        }
        while ($stack.Count -and $stack.Peek()[0] -lt $n) { [void]$stack.Pop() }
        $owner = if ($stack.Count) { $stack.Peek()[1] } else { '<file>' }
        [pscustomobject]@{ Path=$Path; Detail="$n $owner" }
    }
}

function Write-Page($Rows,[string]$Title,$PreviewSources=$null) {
    $end = if ($All) { $Rows.Count } else { [Math]::Min([long]$Rows.Count,[long]$Skip+$Limit) }
    $shown = if ($Skip -ge $end) { '0' } else { "$($Skip+1)-$end" }
    $more = if ($end -lt $Rows.Count) { " | next -Skip $end or -All" } else { '' }
    "$Title | $shown of $($Rows.Count)$more"
    $lastPath = ''
    for ($i=$Skip; $i -lt $end; $i++) {
        $row = $Rows[$i]
        if ($row.Path -cne $lastPath) {
            $row.Path
            $lastPath = $row.Path
            if ($null -ne $PreviewSources) { $lines = $PreviewSources[$lastPath].Split("`n") }
        }
        if ($row.Detail) { "  $($row.Detail)" }
        if ($null -ne $PreviewSources) {
            $preview = $lines[$row.Start-1].Trim()
            if ($preview.Length -gt 144) { $preview = $preview.Substring(0,144)+'…' }
            "    $preview"
        }
    }
}

function Write-Excerpt($Row,[string]$Text) {
    $lines = $Text.Split("`n")
    $start = $Row.Start
    while ($start -gt 1 -and $lines[$start-2].TrimStart().StartsWith('///')) { $start-- }
    $first = [long]$start+$Skip
    $last = if ($All) { $Row.End } else { [Math]::Min([long]$Row.End,$first+$Limit-1) }
    if ($first -gt $last) { throw "Offset outside lines $start-$($Row.End)" }
    "$($Row.Path):$($Row.Detail)"
    for ($i=$first; $i -le $last; $i++) { "$i $($lines[$i-1])" }
    if ($last -lt $Row.End) { "More through $($Row.End) | next -Skip $($last-$start+1) or -All" }
}

# In-memory fixture tests load the helpers without running a query.
if ($MyInvocation.InvocationName -eq '.') { return }

try {
    foreach ($dir in '../..','..','.','Scripts','Scripts/VersionInfo.cs') {
        Assert-LocalSource ([IO.Path]::GetFullPath("$assets/$dir"))
    }
    $pin = (Get-FileHash -LiteralPath "$assets/Scripts/VersionInfo.cs" -Algorithm SHA256).Hash
    if ($pin -ne $versionHash) { throw 'Unexpected VersionInfo.cs. Check the pinned DFU snapshot before use.' }
    if ($Key) {
        $hits = @(Find-Keys $Key)
        Write-Page $hits "Localization/StringTables | $Key | Shared Data.asset and _en.asset (first line)"
        exit 0
    }
    Assert-LocalSource $PSScriptRoot
    if ([IO.File]::Exists($cache)) { Assert-LocalSource $cache }
    elseif (!$Build) { throw "DFU index missing. $rebuild" }
    $snapshot = Get-SourceSnapshot
    if ($Build) {
        $catalog = New-Catalog $snapshot.Text
        $saved = "DFU1`t$($snapshot.Id)`t$(Get-Digest $utf8.GetBytes($catalog))`n$catalog"
        # Replace only the generated file, after a complete successful parse.
        $temp = "$cache.$([guid]::NewGuid().ToString('N')).tmp"
        [IO.File]::WriteAllText($temp,$saved,$utf8)
        [IO.File]::Move($temp,$cache,$true)
    }
    $catalog = Get-Catalog ([IO.File]::ReadAllText($cache,$utf8)) $snapshot.Id
    if ($Exact -and !$Find) { throw '-Exact requires -Find' }
    if (!$Find -and !$Kind -and !$File -and !$Under -and !$Read -and !$Refs) {
        $count = $catalog.Split("`n").Length-1-$snapshot.Text.Count
        "DFU 1.1.1 | $($snapshot.Text.Count) C# files | $count declarations | default preprocessor symbols"
        'Use -Find name, -File path, -Read Type.Member, -Refs text or -Key name. Paths start at Assets/.'
        exit 0
    }

    $paths = $snapshot.Text.Keys
    if ($Under) {
        $prefix = (Get-AssetPath $Under) + '/'
        $paths = @($paths | Where-Object { $_.StartsWith($prefix,[StringComparison]::Ordinal) })
        if (!$paths.Count) { throw "No C# sources under $Under" }
    }
    if ($File) {
        $requested = Get-AssetPath $File
        if ($paths -ccontains $requested) { $paths = @($requested) }
        else { $paths = @($paths | Where-Object { $_.EndsWith("/$requested",[StringComparison]::Ordinal) }) }
        if (!$paths.Count) { throw "Unknown C# file: $requested" }
        if ($paths.Count -gt 1) { throw "Ambiguous file. Specify a longer path: $($paths -join ', ')" }
    }
    $scope = [Collections.Generic.HashSet[string]]::new([string[]]$paths,[StringComparer]::Ordinal)
    $rows = [Collections.Generic.List[object]]::new()
    $partial = [Collections.Generic.List[object]]::new()
    $query = if ($Read) { $Read } else { $Find }
    if ($Refs) {
        $left = if ($Refs -match '^\w') { '(?<!\w)' } else { '' }
        $right = if ($Refs -match '\w$') { '(?!\w)' } else { '' }
        $pattern = [regex]::new($left+[regex]::Escape($Refs)+$right)
    }
    foreach ($section in $catalog -split '(?m)^@') {
        if (!$section) { continue }
        $path,$entries = $section -split "`n",2
        if (!$scope.Contains($path)) { continue }
        if ($Refs) {
            $text = $snapshot.Text[$path]
            if (!$text.Contains($Refs)) { continue }
            foreach ($hit in Find-ReferenceLines $path $text $entries $pattern) { $rows.Add($hit) }
            continue
        }
        if ($Kind -eq 'file' -or ($Under -and !$Kind -and !$File -and !$query)) {
            if (!$query -or $path -ceq $query -or [IO.Path]::GetFileName($path) -ceq $query -or
                (!$Exact -and $path.Contains($query,[StringComparison]::OrdinalIgnoreCase))) {
                $rows.Add([pscustomobject]@{ Path=$path; Detail='' })
            }
            continue
        }
        if ($query -and !$entries.Contains($query,[StringComparison]::OrdinalIgnoreCase)) { continue }
        foreach ($entry in $entries.Split("`n",[StringSplitOptions]::RemoveEmptyEntries)) {
            $begin,$end,$type,$name = $entry -split "`t",4
            if (($Kind -and $Kind -ne $type) -or ($Line -and $Line -ne [int]$begin)) { continue }
            $short = $name.Substring($name.LastIndexOf('.')+1)
            $match = !$query -or $name -ceq $query -or $short -ceq $query
            if (!$match) {
                $candidate = if ($query.Contains('.')) { $name } else { $short }
                if ($Read -or $Exact -or !$candidate.Contains($query,[StringComparison]::OrdinalIgnoreCase)) { continue }
            }
            $range = if ($begin -eq $end) { $begin } else { "$begin-$end" }
            $row = [pscustomobject]@{ Path=$path; Detail="$range $type $name"; Start=[int]$begin; End=[int]$end }
            if ($match) { $rows.Add($row) } else { $partial.Add($row) }
        }
    }
    if ($Read) {
        if ($rows.Count -ne 1) {
            Write-Page $rows "Expected one definition for $Read. Narrow with -File, Type.Member or -Line" $snapshot.Text
            exit 1
        }
        if (!$PSBoundParameters.ContainsKey('Limit')) { $Limit = 80 }
        Write-Excerpt $rows[0] $snapshot.Text[$rows[0].Path]
    } elseif ($Refs) {
        Write-Page $rows "C# text candidates for $Refs (all branches, strings and comments)"
    } else {
        $rows.AddRange($partial)
        Write-Page $rows 'DFU declarations and files (default preprocessor symbols)'
    }
    exit 0
} catch {
    "DFU index error: $($_.Exception.Message)"
    exit 2
}
