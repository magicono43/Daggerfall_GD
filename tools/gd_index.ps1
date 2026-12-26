#Requires -Version 7.0

<#
.SYNOPSIS
Look up GDScript in the current working tree without starting Godot or writing an index.
.DESCRIPTION
No arguments shows counts. Paths start at main_project/ and accept res:// or
main_project/ prefixes. -File and -Links also accept a unique path suffix.
Scans on-disk .gd, .tscn and .tres files under scripts, scenes, tools and tests,
including untracked files. Skips dot names, reparse points, node_modules and
__pycache__. Each run reads current sources. No saved cache or Git dependency.

Search names and paths by substring (exact results first). -Exact, -Read,
-Refs and paths are case-sensitive. -Under lists files or restricts a query.
-File alone outlines a script. -Kind filters the declaration type or selects files.
Ranges run from the declaration to its last code line. -Read also includes
adjacent doc comments and simple annotations. Use Class.member for nested members.
Pages show 20 results or 80 source lines. Use -Limit, -Skip or -All to see more.
An ambiguous or missing -Read exits 1. Invalid paths or read errors exit 2.

This is a lexical aid. Verify the source and callers. Unusual syntax, anonymous
enums, dynamic paths, aliases, split expressions and dispatch can need a wider
search. -Refs shows matching lines and enclosing symbols, including strings.
-Links shows quoted .gd/.tscn/.tres paths to and from a file, including scenes.
Neither query resolves types or proves runtime use.
.EXAMPLE
& ./tools/gd_index.ps1 -Find execute -Kind func -Exact -Under scripts
.EXAMPLE
& ./tools/gd_index.ps1 -File item/equipment.gd
.EXAMPLE
& ./tools/gd_index.ps1 -Read execute -File item/equipment.gd -All
.EXAMPLE
& ./tools/gd_index.ps1 -Refs equipment.execute -Under scripts
.EXAMPLE
& ./tools/gd_index.ps1 -Links res://scenes/startup.tscn
#>
[CmdletBinding(DefaultParameterSetName='Find')]
param(
    [Parameter(Position=0,ParameterSetName='Find')][string]$Find,
    [Parameter(ParameterSetName='Find')][ValidateSet('file','func','class','class_name','signal','enum','const','var')][string]$Kind,
    [Parameter(ParameterSetName='Find')][switch]$Exact,
    [Parameter(Mandatory,ParameterSetName='Read')][ValidateNotNullOrEmpty()][string]$Read,
    [Parameter(Mandatory,ParameterSetName='Refs')][ValidatePattern('^\w+(?:\.\w+)*$')][string]$Refs,
    [Parameter(Mandatory,ParameterSetName='Links')][ValidateNotNullOrEmpty()][string]$Links,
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
$project = [IO.Path]::GetFullPath("$PSScriptRoot/../main_project")
$utf8 = [Text.UTF8Encoding]::new($false,$true)
if ($Read -and !$PSBoundParameters.ContainsKey('Limit')) { $Limit = 80 }

# Build the manifest from the working tree. Never descend into disposable runs,
# import caches, toolchains, copies behind junctions, or non-project data.
function Get-SourceFiles([IO.DirectoryInfo]$Directory) {
    foreach ($item in $Directory.EnumerateFileSystemInfos()) {
        if ($item.Name.StartsWith('.') -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
        if ($item -is [IO.DirectoryInfo]) {
            if ($item.Name -notin @('node_modules','__pycache__')) { Get-SourceFiles $item }
        } elseif ($item.Extension -cin @('.gd','.tscn','.tres')) {
            [IO.Path]::GetRelativePath($project,$item.FullName).Replace('\','/')
        }
    }
}

function Get-ResourceName([string]$Name) {
    $path = $Name.Replace('\','/') -replace '^(?:\./)?(?:main_project/|res://)?',''
    if ($path -match '(^/|:|(?:^|/)\.\.(?:/|$))') { throw "Use a project-relative path: $Name" }
    return $path.TrimEnd('/')
}

function Read-SourceText([string]$Relative) {
    # Relative always comes from the manifest, never directly from a query.
    [IO.File]::ReadAllText([IO.Path]::Combine($project,$Relative),$utf8).Replace("`r`n","`n")
}

# Mask literals and comments before recognizing declarations. Keep the physical
# line count, including lines inside shader strings. The named capture retains
# quoted references when stripping comments for a text search.
$tokenPattern = @'
(?sx)
  (?<quoted>
  ("""|''') (?: \\. | (?! \1 ) [^\\] )* \1
| (["']) (?: \\. | (?! \2 ) [^\\\n] )* \2
  )
| \# [^\n]*
'@
$tokens = [regex]::new($tokenPattern,[Text.RegularExpressions.RegexOptions]::Compiled)
$resourceTokens = [regex]::new($tokenPattern.Replace('\#','[;#]'))
$declaration = [regex]::new('^(?:@\w+(?:\([^)]*\))?[ \t]+)*(?<static>static[ \t]+)?(?<kind>func|class_name|class|signal|enum|const|var)[ \t]+(?<name>\w+)')
$continuation = [char]1
function Get-Outline([string]$Path, [string]$Text) {
    if ($Text.Contains('"""') -or $Text.Contains("'''") -or $Text.Contains("\`n")) {
        $masked = $tokens.Replace($Text, [Text.RegularExpressions.MatchEvaluator]{
            param($m)
            if ($m.Value[0] -eq '#') { return '' }
            return 'x' + ("`n$continuation" * ($m.Value.Split("`n").Length-1))
        })
    } else {
        $masked = $tokens.Replace($Text,'$2')
    }
    $lines = $masked.Split("`n")
    $open = [Collections.Generic.Stack[object]]::new()
    $symbols = [Collections.Generic.List[object]]::new()
    $last = 0
    $balance = 0
    $continued = $false
    for ($i=0; $i -lt $lines.Length; $i++) {
        $line = $lines[$i]
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line[0] -eq $continuation) {
            $last = $i + 1
            $line = $line.Substring(1)
            if (!$line.Trim()) { continue }
            $continued = $true
        }
        $body = $line.TrimStart()
        $indent = $line.Length - $body.Length
        if ($balance -eq 0 -and !$continued) {
            while ($open.Count -and $open.Peek().Indent -ge $indent) {
                $open.Pop().End = $last
            }
            # Nested classes have their own members. Locals and lambda bodies
            # belong to the enclosing declaration, never to the file's API.
            if ($indent -eq 0 -or ($open.Count -and $open.Peek().Kind -eq 'class')) {
                $match = $declaration.Match($body)
                if ($match.Success) {
                    $name = $match.Groups['name'].Value
                    $qualified = if ($open.Count) { $open.Peek().Name + '.' + $name } else { $name }
                    $symbol = [pscustomobject]@{
                        Path=$Path; Name=$qualified; Short=$name; Kind=$match.Groups['kind'].Value
                        Static=$match.Groups['static'].Success; Indent=$indent; Start=$i+1; End=$i+1
                    }
                    $symbols.Add($symbol)
                    $open.Push($symbol)
                }
            }
        }
        $last = $i+1
        # A closing delimiter at column zero can still be part of a multiline
        # signature, constant, call or annotation.
        $balance += [regex]::Matches($body,'[({\[]').Count - [regex]::Matches($body,'[)}\]]').Count
        if ($balance -lt 0) { $balance = 0 }
        $continued = $body.TrimEnd().EndsWith('\')
    }
    while ($open.Count) { $open.Pop().End = $last }
    return $symbols
}

function Format-Symbol($Symbol) {
    $range = if ($Symbol.End -gt $Symbol.Start) { "$($Symbol.Start)-$($Symbol.End)" } else { $Symbol.Start }
    $prefix = if ($Symbol.Static) { 'static ' } else { '' }
    "$range $prefix$($Symbol.Kind) $($Symbol.Name)"
}

# Group repeated paths and page the display only after counting all matches.
function Write-Matches($Rows,[string]$Label) {
    $end = if ($All) { $Rows.Count } else { [Math]::Min([long]$Rows.Count, [long]$Skip+$Limit) }
    $shown = if ($Skip -ge $end) { '0' } else { "$($Skip+1)-$end" }
    $more = if ($end -lt $Rows.Count) { " | next -Skip $end or -All" } else { '' }
    "$Label | $shown of $($Rows.Count)$more"
    $previous = ''
    for ($i=$Skip; $i -lt $end; $i++) {
        $row = $Rows[$i]
        if ($previous -cne $row.Path) { $row.Path; $previous = $row.Path }
        if ($row.Kind -eq 'file') { continue }
        if ($row.Kind -eq 'reference') { "  $($row.Detail)" }
        else { "  $(Format-Symbol $row)" }
    }
}

function Get-ReferencePattern([string]$Name) {
    $parts = $Name.Split('.') | ForEach-Object { [regex]::Escape($_) }
    [regex]::new('(?<!\w)'+($parts -join '[ \t]*\.[ \t]*')+'(?!\w)')
}

function Find-References([string]$Path,[string]$Text,[regex]$Pattern,[string]$Name) {
    if (!$Pattern.IsMatch($Text)) { return }
    $scriptFile = $Path.EndsWith('.gd')
    $lexer = if ($scriptFile) { $tokens } else { $resourceTokens }
    $lines = $lexer.Replace($Text,'${quoted}').Split("`n")
    $members = @()
    if ($scriptFile) { $members = @(Get-Outline $Path $Text) }
    $cursor = 0
    $parents = [Collections.Generic.Stack[object]]::new()
    for ($i=0; $i -lt $lines.Length; $i++) {
        $line = $lines[$i]
        if (!$Pattern.IsMatch($line)) { continue }
        $number = $i+1
        while ($cursor -lt $members.Count -and $members[$cursor].Start -le $number) {
            if ($members[$cursor].End -ge $number) { $parents.Push($members[$cursor]) }
            $cursor++
        }
        while ($parents.Count -and $parents.Peek().End -lt $number) { [void]$parents.Pop() }
        $owner = '<file>'
        if ($parents.Count) {
            $member = $parents.Peek()
            if ($number -eq $member.Start -and $member.Short -ceq $Name -and $Pattern.Matches($line).Count -eq 1) { continue }
            $owner = $member.Name
        }
        [pscustomobject]@{ Kind='reference'; Path=$Path; Detail="$number $owner" }
    }
}

function Find-ResourceLinks([string]$Path,[string]$Text,[string]$Target) {
    # Treat quoted resource paths as leads only. Normalize relative references as
    # names in the project, never as filesystem paths to open.
    if ($Path -cne $Target -and !$Text.Contains([IO.Path]::GetFileName($Target))) { return }
    $offset = 0
    $number = 1
    $lexer = if ($Path.EndsWith('.gd')) { $tokens } else { $resourceTokens }
    foreach ($token in $lexer.Matches($Text)) {
        if ($token.Value -cnotmatch '^["'']((?:res://)?[^"''\n:]+\.(?:gd|tscn|tres))["'']$') { continue }
        $value = $Matches[1]
        if ($value.StartsWith('res://')) { $value = $value.Substring(6) }
        else { $value = $Path.Substring(0,$Path.LastIndexOf('/')+1) + $value }
        $parts = [Collections.Generic.List[string]]::new()
        foreach ($part in $value.Split('/')) {
            if ($part -eq '..' -and $parts.Count) { $parts.RemoveAt($parts.Count-1) }
            elseif ($part -notin @('','.')) { $parts.Add($part) }
        }
        $dest = $parts -join '/'
        if ($Path -cne $Target -and $dest -cne $Target) { continue }
        $number += $Text.Substring($offset,$token.Index-$offset).Split("`n").Length-1
        $offset = $token.Index
        $detail = if ($Path -ceq $Target) { "$number -> $dest" } else { "$number -> selected file" }
        [pscustomobject]@{ Kind='reference'; Path=$Path; Detail=$detail }
    }
}

function Write-SourceRange($Member,[string]$Text) {
    $lines = $Text.Split("`n")
    $start = $Member.Start
    while ($start -gt 1) {
        $prior = $lines[$start-2]
        if ($prior.Length - $prior.TrimStart().Length -ne $Member.Indent -or
            $prior.TrimStart() -notmatch '^(?:##.*|@\w+(?:\([^()]*\))?[ \t]*(?:#.*)?)$') { break }
        $start--
    }
    $first = [long]$start + $Skip
    $last = if ($All) { $Member.End } else { [Math]::Min([long]$Member.End,$first+$Limit-1) }
    if ($first -gt $last) { throw "Offset outside lines $start-$($Member.End)" }
    "$($Member.Path):$(Format-Symbol $Member)"
    for ($n=$first; $n -le $last; $n++) { "$n $($lines[$n-1])" }
    if ($last -lt $Member.End) { "More lines through $($Member.End) | next -Skip $($last-$start+1) or -All" }
}

# The focused parser tests dot-source just the helpers.
if ($MyInvocation.InvocationName -eq '.') { return }

try {
    if ([IO.File]::GetAttributes($project) -band [IO.FileAttributes]::ReparsePoint) { throw 'Project path is a reparse point' }
    $files = @(foreach ($folder in 'scripts','tests','tools','scenes') {
        $directory = [IO.DirectoryInfo]::new([IO.Path]::Combine($project,$folder))
        if ($directory.Exists -and !($directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Get-SourceFiles $directory
        }
    })
    [Array]::Sort($files,[StringComparer]::Ordinal)
    if ($Under) {
        $prefix = (Get-ResourceName $Under) + '/'
        $files = @($files | Where-Object { $_.StartsWith($prefix,[StringComparison]::Ordinal) })
    }
    if (!$files.Count) { throw 'No project sources in scope' }
    if ($File -or $Links) {
        $requested = Get-ResourceName ($File + $Links)
        if ($files -ccontains $requested) { $choices = @($requested) }
        else { $choices = @($files | Where-Object { $_.EndsWith("/$requested",[StringComparison]::Ordinal) }) }
        if (!$choices.Count) { throw "No indexed file matches $requested" }
        if ($choices.Count -gt 1) { throw "Ambiguous file. Use a longer path: $($choices -join ', ')" }
        $target = $choices[0]
        if ($File -and !$target.EndsWith('.gd') -and !$Refs -and !$Find -and $Kind -ne 'file') {
            throw "Only .gd files have declarations. Use -Links $target or -Refs name -File $target"
        }
        if ($File) { $files = $choices }
    }
    $rows = [Collections.Generic.List[object]]::new()
    if ($Refs -or $Links) {
        if ($Refs) {
            $pattern = Get-ReferencePattern $Refs
            $label = "Reference candidates for $Refs (includes strings)"
        } else { $label = "Literal resource links for $target" }
        foreach ($path in $files) {
            $text = Read-SourceText $path
            $hits = if ($Refs) { Find-References $path $text $pattern $Refs } else { Find-ResourceLinks $path $text $target }
            foreach ($hit in $hits) { $rows.Add($hit) }
        }
        Write-Matches $rows $label
        exit 0
    }

    $query = if ($Read) { $Read } else { $Find }
    if ($Exact -and !$query) { throw '-Exact requires a search term' }
    $summary = !$query -and !$Kind -and !$File -and !$Under
    $fileList = $Kind -eq 'file' -or ($Under -and !$query -and !$File -and !$Kind)
    $needle = $query.Split('.')[-1]
    $scriptCount = 0
    $symbolCount = 0
    $functionCount = 0
    $partial = [Collections.Generic.List[object]]::new()
    foreach ($path in $files) {
        if (!$Read -and ($fileList -or (!$Kind -and $query))) {
            $stem = [IO.Path]::GetFileNameWithoutExtension($path)
            $entry = [pscustomobject]@{Kind='file'; Path=$path}
            if (!$query -or $stem -ceq $query -or [IO.Path]::GetFileName($path) -ceq $query -or $path -ceq $query) { $rows.Add($entry) }
            elseif (!$Exact -and $path.Contains($query,[StringComparison]::OrdinalIgnoreCase)) { $partial.Add($entry) }
        }
        if ($fileList -or !$path.EndsWith('.gd')) { continue }
        $scriptCount++
        $text = Read-SourceText $path
        if ($needle -and !$text.Contains($needle,[StringComparison]::OrdinalIgnoreCase)) { continue }
        foreach ($symbol in Get-Outline $path $text) {
            if ($summary) {
                $symbolCount++
                if ($symbol.Kind -eq 'func') { $functionCount++ }
                continue
            }
            if ($Kind -and $Kind -ne $symbol.Kind) { continue }
            if (!$query -or $symbol.Short -ceq $query -or $symbol.Name -ceq $query) {
                if ($Read -and !$rows.Count) { $source = $text }
                $rows.Add($symbol)
            } elseif (!$Read -and !$Exact -and $symbol.Name.Contains($query,[StringComparison]::OrdinalIgnoreCase)) {
                $partial.Add($symbol)
            }
        }
    }
    if ($summary) {
        "$scriptCount GDScripts | $functionCount functions | $symbolCount declarations | $($files.Count-$scriptCount) scene/resource files"
        'Use -Find text, -File path, -Read name, -Refs name or -Links path. Paths start at main_project/.'
    } elseif ($Read) {
        if ($rows.Count -ne 1) {
            Write-Matches $rows "Expected one exact definition for $Read. Narrow with -File, -Under or Class.member"
            exit 1
        }
        Write-SourceRange $rows[0] $source
    } else {
        $rows.AddRange($partial)
        Write-Matches $rows 'Index matches'
    }
    exit 0
} catch {
    "Index error: $($_.Exception.Message)"
    exit 2
}
