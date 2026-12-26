#Requires -Version 7.0
# Read the working tree, including untracked documents. Never run Markdown or use Git.
[CmdletBinding()]
param([switch]$All)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3
$root = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$docs = Join-Path $root 'design_docs'
$issues = [Collections.Generic.List[string]]::new()
$linkPattern = '\[([^\]\r\n]*)\]\(([^()\r\n]*)\)'
$specHeading = 'Approved specifications and expected functionality'
$logPath = '../design/GAMEPLAY_DECISIONS.md'
$gadPath = '../analysis/architecture/ARCHITECTURAL_DECISIONS.md'

function Add-Problem([string]$Where, [string]$Message) {
    $issues.Add("$Where – $Message")
}

# Check exact casing even on Windows. Cache only paths we have actually visited.
$paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
function Test-LocalPath([string]$Path) {
    if ($paths.Contains($Path)) { return $true }
    $relative = [IO.Path]::GetRelativePath($root, $Path).Replace('\','/')
    if ($relative -notmatch '^(design_docs/|main_project/tests/README\.md$|AGENTS\.md$|tools/validate_documentation_indexes\.ps1$)') {
        return $false
    }
    $parent = $root
    foreach ($name in $relative.Split('/')) {
        $next = [IO.Path]::Combine($parent, $name)
        if (!$paths.Contains($next)) {
            if (!$name -or $name -match '[*?:]' -or
                [IO.Directory]::GetFileSystemEntries($parent, $name) -cnotcontains $next -or
                ([IO.File]::GetAttributes($next) -band [IO.FileAttributes]::ReparsePoint)) { return $false }
            [void]$paths.Add($next)
        }
        $parent = $next
    }
    return $true
}

function Read-Markdown([string]$Path) {
    if (!(Test-LocalPath $Path)) { throw "Missing, mis-cased or unsupported source $Path" }
    $text = [IO.File]::ReadAllText($Path).Replace("`r`n","`n")
    # Exclude fenced examples from heading, table and link discovery.
    return $text -creplace '(?ms)^ {0,3}(`{3,}|~{3,})[^\n]*\n.*?^ {0,3}\1[ \t]*$', ''
}

function Get-Section([string]$Text, [string]$Heading, [string]$Source) {
    $sections = [regex]::Matches($Text, "(?ms)^## $([regex]::Escape($Heading))[ \t]*\n(.*?)(?=^#{1,2} |\z)")
    if ($sections.Count -ne 1) { throw "$Source requires one '$Heading' section" }
    return $sections[0].Groups[1].Value
}

function Get-Anchor([string]$Heading) {
    return $Heading.Trim().ToLowerInvariant() -creplace '[^\p{L}\p{Nd}_ -]', '' -replace ' ', '-'
}

$anchors = @{}
function Test-DocumentLinks([string]$File, [string]$Text, [switch]$EntryPoint) {
    $base = [IO.Path]::GetDirectoryName($File)
    $label = [IO.Path]::GetRelativePath($root, $File)
    $prose = $Text -creplace '`[^`\n]+`',''
    $links = [regex]::Matches($prose, $linkPattern)
    if (!$EntryPoint -and $links.Count -ne [regex]::Matches($prose, '\]\(').Count) { Add-Problem $label 'Malformed inline link' }
    foreach ($link in $links) {
        $target = $link.Groups[2].Value
        if ($EntryPoint -and $target -notmatch '^(design_docs/)?indexes/') { continue }
        $parts = $target.Split('#',2)
        if (!$target -or $target -match '[:\\]' -or $target.StartsWith('/')) {
            Add-Problem $label "Expected a relative link, found '$target'"
            continue
        }
        $path = if ($parts[0]) {
            [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($parts[0],$base))
        } else { $File }
        if (!(Test-LocalPath $path)) {
            Add-Problem $label "Missing, mis-cased or unsupported target $target"
            continue
        }
        if ($parts.Count -eq 1) { continue }
        if ([IO.Path]::GetExtension($path) -cne '.md') { Add-Problem $label "Invalid section link $target"; continue }
        if (!$anchors.ContainsKey($path)) {
            $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
            foreach ($h in [regex]::Matches((Read-Markdown $path), '(?m)^#{1,6} +(.+)$')) {
                $id = Get-Anchor $h.Groups[1].Value
                $suffix = 0
                $candidate = $id
                while (!$ids.Add($candidate)) { $suffix++; $candidate = "$id-$suffix" }
            }
            $anchors[$path] = $ids
        }
        if (!$anchors[$path].Contains($parts[1])) { Add-Problem $label "Missing section $target" }
    }
}

# The first cell of an index row is a linked stable ID. Preserve its section for milestone checks.
function Get-IndexRows([string]$Page, [int]$Columns) {
    $rows = [hashtable]::new([StringComparer]::Ordinal)
    $group = ''
    foreach ($line in $pages[$Page] -split '\n') {
        if ($line -cmatch '^## (.+)$') { $group = $Matches[1]; continue }
        if ($line -notmatch '^\s*\|\s*\[') { continue }
        $cells = $line.Trim().Trim('|').Trim() -split '\s*\|\s*'
        if ($cells.Count -ne $Columns -or $cells[0] -cnotmatch '^\[([A-Z]+(?:-\d+)?)\]\([^)]+\)$') {
            Add-Problem "$Page.md" "Malformed row beginning $($cells[0])"
            continue
        }
        $key = $Matches[1]
        if ($rows.ContainsKey($key)) { Add-Problem "$Page.md" "Duplicate row $key"; continue }
        $rows[$key] = @{ Cells=$cells; Section=$group }
    }
    return $rows
}

function Compare-Keys([string]$Source, $Actual, $Expected) {
    $known = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($key in $Expected) {
        if (!$known.Add($key)) { Add-Problem $Source "Duplicate source ID $key" }
        if (!$Actual.ContainsKey($key)) { Add-Problem $Source "Missing entry $key" }
    }
    foreach ($key in $Actual.Keys) {
        if (!$known.Contains($key)) { Add-Problem $Source "Unexpected entry $key" }
    }
}

function Test-Title([string]$Source, [string]$Text, [string]$Id, [string]$IndexedTitle) {
    if ($Text -cnotmatch '(?m)^# ([A-Z]+-\d+) — (.+)$' -or $Matches[1] -cne $Id) {
        Add-Problem $Source "Expected title beginning '# $Id — '"
    } elseif ($IndexedTitle -cne $Matches[2]) {
        Add-Problem $Source "Index title for $Id should be '$($Matches[2])'"
    }
}

function Test-Targets([string]$Source, [string]$Cell, [string[]]$Expected) {
    $actual = [regex]::Matches($Cell,$linkPattern)
    $unique = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($link in $actual) { [void]$unique.Add($link.Groups[2].Value) }
    if ($actual.Count -ne $Expected.Count -or !$unique.SetEquals($Expected)) {
        Add-Problem $Source "Expected links to $($Expected -join ', ')"
    }
}

function Get-Documents([string]$Directory, [string]$Filter='*.md') {
    $path = Join-Path $docs $Directory
    if (!(Test-LocalPath $path)) { throw "Missing or unsupported documentation directory $Directory" }
    Get-ChildItem -LiteralPath $path -File -Filter $Filter | Sort-Object Name
}

# The backlog supplies milestones and exclusions. Only the approved specification
# section of a task assigns features. Evidence and prerequisite links do not.
function Get-Assignments($Tasks) {
    $backlog = Read-Markdown (Join-Path $docs 'development/TASK_BACKLOG.md')
    $milestones = @{}
    $assignments = @{}
    foreach ($row in [regex]::Matches($backlog,'(?m)^\| \[(IMP-\d+)\]\(tasks/\1\.md\) \| [^|\n]+ \| \[(M\d+)\]')) {
        $id = $row.Groups[1].Value
        if ($milestones.ContainsKey($id)) { Add-Problem 'TASK_BACKLOG.md' "Duplicate task $id" }
        $milestones[$id] = $row.Groups[2].Value
    }
    $excluded = Get-Section $backlog 'Recorded exclusions' 'TASK_BACKLOG.md'
    foreach ($line in $excluded -split '\n') {
        if ($line -notmatch '^- ') { continue }
        if ($line -cnotmatch '^- \[(([A-Z]+)-\d+)\]\(\.\./design/systems/\2/\1\.md\).+\. (Deferred|Outside current scope)\.$') {
            Add-Problem 'TASK_BACKLOG.md' "Unrecognized exclusion $line"
            continue
        }
        $id = $Matches[1]
        if ($assignments.ContainsKey($id)) { Add-Problem 'TASK_BACKLOG.md' "Duplicate exclusion $id" }
        $assignments[$id] = "[$($Matches[3])](../development/TASK_BACKLOG.md#recorded-exclusions)"
    }

    $files = @(Get-Documents 'development/tasks' 'IMP-*.md')
    if (!$files.Count) { throw 'No task cards found' }
    Compare-Keys 'TASK_BACKLOG.md' $milestones $files.BaseName
    Compare-Keys 'TASKS.md' $Tasks $files.BaseName
    foreach ($file in $files) {
        $id = $file.BaseName
        $text = Read-Markdown $file.FullName
        $section = Get-Section $text $specHeading $file.Name
        $systems = [Collections.Generic.HashSet[string]]::new()
        $owner = "[$id](../development/tasks/$id.md)"
        foreach ($link in [regex]::Matches($section,$linkPattern)) {
            $feature = $link.Groups[1].Value
            $url = $link.Groups[2].Value
            if ($feature -cnotmatch '^([A-Z]+)-\d+$') {
                if ($url -like '*design/systems/*') { Add-Problem $id "Expected a feature ID for $url" }
                continue
            }
            $code = $Matches[1]
            if ($url -cne "../../design/systems/$code/$feature.md") { Add-Problem $id "Wrong specification link for $feature" }
            if ($assignments.ContainsKey($feature)) {
                Add-Problem $id "$feature already assigned to $($assignments[$feature])"
            } else { $assignments[$feature] = $owner }
            [void]$systems.Add($code)
        }
        if (!$systems.Count) { Add-Problem $id 'No approved specification links' }
        if (!$Tasks.ContainsKey($id)) { continue }
        $row = $Tasks[$id]
        if ($row.Section -cne $milestones[$id]) { Add-Problem "TASKS.md $id" "Expected milestone $($milestones[$id])" }
        if ($row.Cells[0] -cne $owner) { Add-Problem "TASKS.md $id" "Expected $owner" }
        $title = [regex]::Match($row.Cells[1],$linkPattern).Groups[1].Value
        Test-Title $file.Name $text $id $title
        Test-Targets "TASKS.md $id" $row.Cells[1] "../development/tasks/$id.md#$(Get-Anchor $specHeading)"
        if ([regex]::Matches($row.Cells[2],$linkPattern).Count -ne $systems.Count) {
            Add-Problem "TASKS.md $id" "Expected systems $($systems -join ', ')"
        }
        foreach ($system in $systems) {
            if (!$row.Cells[2].Contains("[$system]($system.md)")) {
                Add-Problem "TASKS.md $id" "Expected system link for $system"
            }
        }
    }
    return $assignments
}

function Get-DecisionLinks {
    $log = Read-Markdown (Join-Path $docs 'design/GAMEPLAY_DECISIONS.md')
    $targets = @{}
    foreach ($h in [regex]::Matches($log,'(?m)^## (([A-Z]+-\d+)\b.*)$')) {
        $targets[$h.Groups[2].Value] += @("$logPath#$(Get-Anchor $h.Groups[1].Value)")
    }
    # Some decisions have a shared heading or a clarification in the opening notes.
    foreach ($heading in 'Deferred features','Scope exclusions') {
        $section = Get-Section $log $heading 'GAMEPLAY_DECISIONS.md'
        foreach ($item in [regex]::Matches($section,'(?m)^- \*\*([A-Z]+-\d+)-')) {
            $targets[$item.Groups[1].Value] += @("$logPath#$(Get-Anchor $heading)")
        }
    }
    $intro = ($log -split '(?m)^## ',2)[0]
    foreach ($id in [regex]::Matches($intro,'\b(?!IMP-)[A-Z]+-\d{3}\b') | ForEach-Object Value | Sort-Object -Unique) {
        $targets[$id] += @($logPath)
    }
    # SAVE-018 explicitly inherits the native-only decision from CORE-013.
    $saveScope = Join-Path $docs 'design/systems/SAVE/SAVE-018.md'
    if (!$targets.ContainsKey('SAVE-018') -and (Test-LocalPath $saveScope) -and
        (Read-Markdown $saveScope).Contains('](../CORE/CORE-013.md)') -and $targets.ContainsKey('CORE-013')) {
        $targets['SAVE-018'] = $targets['CORE-013'][0]
    }
    return $targets
}

function Test-Features($Assignments, $Decisions) {
    $catalog = Read-Markdown (Join-Path $docs 'analysis/01_MASTER_SYSTEMS_CATALOG.md')
    $systems = Get-IndexRows README 3
    $areas = @{}
    foreach ($h in [regex]::Matches($catalog,'(?m)^## ([A-Z]+) — (.+)$')) {
        $areas.Add($h.Groups[1].Value,$h.Groups[2].Value)
    }
    $source = Join-Path $docs 'design/systems'
    if (!(Test-LocalPath $source)) { throw 'Missing design/systems' }
    $directories = @(Get-ChildItem -LiteralPath $source -Directory | Sort-Object Name)
    if (!$directories.Count) { throw 'No system directories found' }
    Compare-Keys '01_MASTER_SYSTEMS_CATALOG.md' $areas $directories.Name
    Compare-Keys 'indexes/README.md' $systems $directories.Name
    Compare-Keys 'indexes/' $pages (@('README','CONTRACTS','TASKS','DELIVERY') + $directories.Name)
    $features = [Collections.Generic.List[string]]::new()
    foreach ($dir in $directories) {
        $code = $dir.Name
        $files = @(Get-Documents "design/systems/$code")
        if (!$files.Count) { Add-Problem $code 'No feature records'; continue }
        $features.AddRange([string[]]$files.BaseName)
        if ($systems.ContainsKey($code)) {
            $cells = $systems[$code].Cells
            if ($cells[0] -cne "[$code]($code.md)" -or $cells[1] -cne $areas[$code]) {
                Add-Problem 'indexes/README.md' "Expected [$code]($code.md) and '$($areas[$code])'"
            }
        }
        if (!$pages.ContainsKey($code)) { continue }
        $page = $pages[$code]
        if (!$page.StartsWith("# $code — $($areas[$code])`n",[StringComparison]::Ordinal)) {
            Add-Problem "$code.md" "Expected heading '$code — $($areas[$code])'"
        }
        foreach ($path in "../analysis/systems/$($code)_FEATURE_CATALOG.md","../analysis/architecture/$($code)_ARCHITECTURE_REVIEW.md") {
            if (!$page.Contains("]($path)")) { Add-Problem "$code.md" "Missing reference to $path" }
        }
        $rows = Get-IndexRows $code 4
        Compare-Keys "$code.md" $rows $files.BaseName
        foreach ($file in $files) {
            $id = $file.BaseName
            if ($id -cnotmatch "^$code-\d+$") { Add-Problem "$code/" "Invalid feature ID $id" }
            if (!$rows.ContainsKey($id)) { continue }
            $cells = $rows[$id].Cells
            $where = "$code.md $id"
            Test-Title $file.Name (Read-Markdown $file.FullName) $id $cells[1]
            if ($cells[0] -cne "[$id](../design/systems/$code/$id.md)") { Add-Problem $where 'Wrong specification link' }
            if ($Assignments.ContainsKey($id) -and $cells[3] -cne $Assignments[$id]) {
                Add-Problem $where "Expected $($Assignments[$id])"
            }
            if ($Decisions.ContainsKey($id)) { Test-Targets $where $cells[2] $Decisions[$id] }
        }
    }
    Compare-Keys 'Task assignments or exclusions' $Assignments $features
    Compare-Keys 'GAMEPLAY_DECISIONS.md' $Decisions $features
    return $features.Count
}

function Test-Contracts {
    $architecture = Read-Markdown (Join-Path $docs 'analysis/architecture/ARCHITECTURAL_DECISIONS.md')
    $approved = Get-Section $architecture 'Approved decisions' 'ARCHITECTURAL_DECISIONS.md'
    $rows = Get-IndexRows CONTRACTS 2
    $gads = [regex]::Matches($approved,'(?m)^### ((GAD-\d+) — (.+))$')
    if (!$gads.Count) { throw 'No approved architecture decisions found' }
    if ($gads.Count -ne [regex]::Matches($approved,'(?m)^### GAD-').Count) {
        Add-Problem 'ARCHITECTURAL_DECISIONS.md' 'Expected approved headings in the form ### GAD-NN — Subject'
    }
    $expected = foreach ($gad in $gads) {
        $id = $gad.Groups[2].Value
        $id
        if (!$rows.ContainsKey($id)) { continue }
        $cells = $rows[$id].Cells
        Test-Targets "CONTRACTS.md $id" $cells[0] "$gadPath#$(Get-Anchor $gad.Groups[1].Value)"
        if ($cells[1] -cne $gad.Groups[3].Value) { Add-Problem "CONTRACTS.md $id" "Expected '$($gad.Groups[3].Value)'" }
    }
    Compare-Keys 'CONTRACTS.md' $rows $expected

    $contracts = 0
    foreach ($file in Get-Documents 'development') {
        $path = "../development/$($file.Name)"
        $isContract = $file.Name.EndsWith('_CONTRACT.md')
        if ($isContract) { $contracts++ }
        $pattern = '\]\(' + [regex]::Escape($path) + '(?:#|\))'
        if ($pages['CONTRACTS'] -cmatch $pattern) { continue }
        if ($isContract) { Add-Problem 'CONTRACTS.md' "Missing contract $($file.Name)" }
        elseif ($pages['DELIVERY'] -cnotmatch $pattern) { Add-Problem 'DELIVERY.md or CONTRACTS.md' "Missing guide $($file.Name)" }
    }
    return $contracts
}

try {
    $pages = [hashtable]::new([StringComparer]::Ordinal)
    foreach ($file in Get-Documents 'indexes') {
        $text = Read-Markdown $file.FullName
        $pages.Add($file.BaseName,$text)
        Test-DocumentLinks $file.FullName $text
    }
    foreach ($name in 'README','TASKS','CONTRACTS','DELIVERY') {
        if (!$pages.ContainsKey($name)) { throw "Missing design_docs/indexes/$name.md" }
    }
    foreach ($file in 'AGENTS.md','design_docs/README.md') {
        $path = Join-Path $root $file
        $entry = Read-Markdown $path
        Test-DocumentLinks $path $entry -EntryPoint
        $required = if ($file -eq 'AGENTS.md') { 'design_docs/indexes/README.md' }
            else { 'indexes/README.md','indexes/TASKS.md','indexes/CONTRACTS.md','indexes/DELIVERY.md' }
        foreach ($target in $required) {
            if ($entry -cnotmatch ('\]\(' + [regex]::Escape($target) + '(?:#|\))')) { Add-Problem $file "Missing link to $target" }
        }
    }
    $tasks = Get-IndexRows TASKS 3
    $assignments = Get-Assignments $tasks
    $features = Test-Features $assignments (Get-DecisionLinks)
    $contracts = Test-Contracts
} catch {
    "INCOMPLETE documentation index check at line $($_.InvocationInfo.ScriptLineNumber) – $($_.Exception.Message)"
    exit 2
}

if ($issues.Count) {
    "FAIL documentation indexes – $($issues.Count) issues"
    $limit = if ($All) { $issues.Count } else { [Math]::Min(10,$issues.Count) }
    for ($i=0; $i -lt $limit; $i++) { $issues[$i] }
    if ($limit -lt $issues.Count) { "$($issues.Count-$limit) more. Run with -All for the complete list." }
    exit 1
}
"PASS documentation indexes – $features features, $($tasks.Count) tasks, $contracts contracts, 0 issues"
exit 0
