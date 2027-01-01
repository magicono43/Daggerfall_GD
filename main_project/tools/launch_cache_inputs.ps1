# Private helpers for requalify_launch_cache.ps1 and its isolated tests.
. "$PSScriptRoot/run_artifacts.ps1"
$cacheScript = 'scripts/data/shipped_cache.gd'
$cacheEncoding = [Text.UTF8Encoding]::new($false,$true)

function Get-LaunchTextHash([string]$Text) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($cacheEncoding.GetBytes($Text))).ToLowerInvariant()
}

function Open-LaunchCacheLock {
    # Ownership is the exclusive handle, not existence of the empty file.
    # A hard kill can leave its name behind. A redirected launch child
    # inherits the handle while it is still reading the project.
    $path = Assert-RunArtifactPath "$script:RunArtifactBase/launch-cache.lock"
    [void][IO.Directory]::CreateDirectory($script:RunArtifactBase)
    if ([IO.File]::Exists($path) -and [IO.FileInfo]::new($path).Length -ne 0) { throw "Unexpected lock contents: $path" }
    try {
        # Type the last argument explicitly to avoid the Boolean async overload.
        return [IO.FileStream]::new($path, 'OpenOrCreate', 'ReadWrite', 'Inheritable', 4096, [IO.FileOptions]::DeleteOnClose)
    } catch [IO.IOException] {
        throw "Cannot acquire $path. Check for an active qualification or surviving child. $($_.Exception.Message)"
    }
}

function Write-LaunchPending([string]$Run, [hashtable]$Fingerprint) {
    # Publish a complete recovery record before any source replacement.
    $pending = Assert-RunArtifactPath "$script:RunArtifactBase/launch-cache.pending"
    $temp = Assert-RunArtifactPath "$Run/pending.tmp"
    $record = [ordered]@{schema='launch-cache-v1'; run=$Run
        previous=$Fingerprint.previous; measured=$Fingerprint.digest
        original=Get-LaunchTextHash $Fingerprint.original
        candidate=Get-LaunchTextHash $Fingerprint.candidate}
    $json = $record | ConvertTo-Json -Compress
    $stream = [IO.File]::Open($temp,'CreateNew','Write','None')
    try {
        $stream.Write($cacheEncoding.GetBytes($json))
        $stream.Flush($true)
    } finally { $stream.Dispose() }
    [IO.File]::Move($temp,$pending)
    return $json
}

function Repair-LaunchInterruption {
    # Called only under the project lock. The previous process cannot have
    # committed while its pending record is present. Never resume its checks.
    $pending = Assert-RunArtifactPath "$script:RunArtifactBase/launch-cache.pending"
    if (!(Test-Path -LiteralPath $pending)) { return }
    $json = [IO.File]::ReadAllText($pending)
    try { $record = $json | ConvertFrom-Json -AsHashtable -NoEnumerate -ErrorAction Stop }
    catch { throw "Unrecognized or legacy marker. Inspect $pending and the original run before retrying." }
    if ($record -isnot [Collections.IDictionary] -or $record.schema -cne 'launch-cache-v1' -or $record.run -isnot [string] -or
        [IO.Path]::GetFileName($record.run) -cnotmatch '^lcq-[0-9a-f]{32}$' -or
        [IO.Path]::GetDirectoryName($record.run) -cne $script:RunArtifactBase) {
        throw "Invalid run binding in $pending"
    }
    foreach ($field in 'original','candidate','previous','measured') {
        if ($record[$field] -isnot [string] -or $record[$field] -cnotmatch '^[0-9a-f]{64}$') {
            throw "Invalid $field in $pending"
        }
    }
    $run = Assert-RunArtifactPath $record.run
    $interrupted = Assert-RunArtifactPath "$run/interrupted.json"
    if (!(Test-Path -LiteralPath $run -PathType Container) -or (Test-Path -LiteralPath $interrupted) -or
        (Test-Path -LiteralPath "$run/closed.json")) {
        throw "Missing or already closed launch run: $run"
    }
    $path = Join-Path $script:RunArtifactProject $cacheScript
    foreach ($inputPath in 'scripts','scripts/data',$cacheScript) {
        if ((Get-Item -LiteralPath "$script:RunArtifactProject/$inputPath" -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Linked recovery target: $inputPath"
        }
    }
    $source = $cacheEncoding.GetString([IO.File]::ReadAllBytes($path))
    $hash = Get-LaunchTextHash $source
    if ($hash -cne $record.original -and $hash -cne $record.candidate) {
        throw "Pin source changed since interruption. Preserve edits and inspect $run before recovery."
    }
    $pins = [regex]::Matches($source,'(?m)^const GENERATOR_HASH := "([a-f0-9]{64})"\r?$')
    if ($pins.Count -ne 1 -or $record.previous -ceq $record.measured) { throw "Ambiguous pin in $path or $pending" }
    $pin = $pins[0].Groups[1]
    $withoutPin = $source.Remove($pin.Index,$pin.Length)
    if ($hash -ceq $record.original) {
        # Includes a second interruption after rollback but before marker removal.
        if ($pin.Value -cne $record.previous -or
            (Get-LaunchTextHash $withoutPin.Insert($pin.Index,$record.measured)) -cne $record.candidate) {
            throw "Invalid pin pair in $pending"
        }
        $action = 'original already present'
    } else {
        $backup = Assert-RunArtifactPath "$run/publish.before"
        $original = $cacheEncoding.GetString([IO.File]::ReadAllBytes($backup))
        # Never copy arbitrary recovery data into the project. Prove that
        # reversing this single declaration exactly reconstructs the backup.
        if ($pin.Value -cne $record.measured -or
            (Get-LaunchTextHash $original) -cne $record.original -or
            !$withoutPin.Insert($pin.Index,$record.previous).Equals($original,[StringComparison]::Ordinal)) {
            throw "Unverified pin backup. Preserve $pending and inspect $run"
        }
        Set-LaunchPin $path $source $original $run ('recover-'+[guid]::NewGuid().ToString('N'))
        $action = 'restored original pin'
    }
    # Archive the outstanding record atomically. Do not delete old run trees.
    if (![IO.File]::ReadAllText($pending).Equals($json,[StringComparison]::Ordinal)) { throw "Changed marker: $pending" }
    [IO.File]::Move($pending,$interrupted)
    "RECOVERED interrupted qualification ($action). No checks credited: $run"
}

function Get-LaunchFingerprint([string]$Project) {
    # Read declarations as data. Never execute a generator to decide whether to skip.
    $path = Join-Path $Project $cacheScript
    $source = $cacheEncoding.GetString([IO.File]::ReadAllBytes($path))
    $lists = [regex]::Matches($source,'(?m)^const GENERATORS := (\[.*\])\r?$')
    $pins = [regex]::Matches($source,'(?m)^const GENERATOR_HASH := "([a-f0-9]{64})"\r?$')
    if ($lists.Count -ne 1 -or $pins.Count -ne 1) { throw 'Expected one generator list and one generator pin.' }
    $names = ConvertFrom-Json -InputObject $lists[0].Groups[1].Value -NoEnumerate
    if ($names -isnot [array] -or !$names.Count) { throw 'Empty generator list.' }
    $seen = @{}
    $hashes = foreach ($name in $names) {
        if ($name -isnot [string] -or $name -cnotmatch '^[a-z0-9_]+$' -or $seen.ContainsKey($name)) {
            throw "Invalid or repeated generator: $name"
        }
        $seen[$name] = $true
        $text = [IO.File]::ReadAllText("$Project/scripts/data/$name.gd",$cacheEncoding)
        Get-LaunchTextHash ($text.Replace("`r`n","`n"))
    }
    $digest = Get-LaunchTextHash ($hashes -join '')
    $pin = $pins[0].Groups[1]
    # Replace only the declaration's digest, preserving all other bytes including line endings.
    $candidate = $source.Remove($pin.Index,$pin.Length).Insert($pin.Index,$digest)
    return @{path=$path; original=$source; candidate=$candidate; digest=$digest; previous=$pin.Value; count=$names.Count}
}

function Get-LaunchInputs([string]$Project) {
    # Include uncommitted resources, imported dependencies and the launcher itself.
    # Never descend into other test runs, editor state or build toolchains.
    $files = @{}
    $folders = @('config','content','scripts','scenes','tests/fixtures','.godot/imported',
        'native/media/bin','native/storage/bin','tests','.godot')
    foreach ($folder in $folders) {
        $root = Join-Path $Project $folder
        for ($dir=$root; $dir -ne $Project; $dir=[IO.Path]::GetDirectoryName($dir)) {
            if ((Get-Item -LiteralPath $dir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked input: $dir" }
        }
        $recursive = $folder -notin 'tests','.godot'
        foreach ($entry in Get-ChildItem -LiteralPath $root -Recurse:$recursive -Force) {
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked input: $entry" }
            if ($entry.PSIsContainer) { continue }
            if ($folder -like 'native/*' -and $entry.Extension -notin '.dll','.sha256') { continue }
            if ($folder -eq 'tests' -and $entry.Extension -notin '.gd','.uid','.json') { continue }
            $relative = [IO.Path]::GetRelativePath($Project,$entry.FullName).Replace('\','/')
            $files[$relative] = (Get-FileHash -LiteralPath $entry.FullName).Hash
        }
    }
    foreach ($file in 'project.godot','icon.svg','icon.svg.import','native/media/media.gdextension',
        'native/storage/storage.gdextension','tools/profile_launch.ps1','tools/run_artifacts.ps1',
        'tools/launch_cache_inputs.ps1','tools/requalify_launch_cache.ps1') {
        $entry = Get-Item -LiteralPath "$Project/$file"
        if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked input: $entry" }
        $files[$file] = (Get-FileHash -LiteralPath $entry.FullName).Hash
    }
    return $files
}

function Assert-LaunchInputs([string]$Project, [hashtable]$Expected) {
    $current = Get-LaunchInputs $Project
    if ($current.Count -ne $Expected.Count) { throw "Launch input set changed in $Project" }
    foreach ($key in $Expected.Keys) {
        if ($Expected[$key] -cne $current[$key]) { throw "Launch input changed: $key" }
    }
}

function New-LaunchCopy([string]$Project, [string]$Destination, [hashtable]$Files) {
    $target = Assert-RunArtifactPath $Destination
    if (Test-Path -LiteralPath $target) { throw "Copy already exists: $target" }
    foreach ($key in $Files.Keys) {
        $path = Join-Path $target $key
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
        [IO.File]::Copy((Join-Path $Project $key),$path)
    }
}

function Remove-LaunchCopy([string]$Destination) {
    $target = Assert-RunArtifactPath $Destination
    if ([IO.Path]::GetRelativePath($script:RunArtifactBase,$target).Replace('\','/') -cnotmatch '^lcq-[0-9a-f]{32}/project$') {
        throw 'Expected the disposable launch project.'
    }
    if (!(Test-Path -LiteralPath $target)) { return }
    # Keep the launcher's original evidence paths beneath tests/.runs.
    [void]@(Get-RunArtifactFiles $target)
    $payloads = @(Get-ChildItem -LiteralPath $target -Force | Where-Object Name -ne 'tests')
    if (Test-Path -LiteralPath "$target/tests") {
        $payloads += @(Get-ChildItem -LiteralPath "$target/tests" -Force | Where-Object Name -ne '.runs')
    }
    foreach ($item in $payloads) {
        $checked = Assert-RunArtifactPath $item.FullName
        Remove-Item -LiteralPath $checked -Force -Recurse
    }
}

function Set-LaunchPin([string]$Path, [string]$Expected, [string]$Replacement, [string]$Run, [string]$Step) {
    # The temporary file and backup live on the project volume. No partial source writes.
    $temp = Assert-RunArtifactPath "$Run/$Step.tmp"
    $backup = Assert-RunArtifactPath "$Run/$Step.before"
    [IO.File]::WriteAllText($temp,$Replacement,$cacheEncoding)
    if ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked pin: $Path" }
    $guard = [IO.File]::Open($Path,'Open','Read',([IO.FileShare]::Read -bor [IO.FileShare]::Delete))
    try {
        if (!$cacheEncoding.GetString([IO.File]::ReadAllBytes($Path)).Equals($Expected,[StringComparison]::Ordinal)) {
            throw "Refusing to overwrite a concurrent edit to $Path"
        }
        [IO.File]::Replace($temp,$Path,$backup)
    } finally {
        $guard.Dispose()
    }
}

function Invoke-LaunchPinUpdate([hashtable]$Fingerprint, [string]$Run, [Collections.IDictionary]$Report, [scriptblock]$Confirm) {
    $accepted = $false
    Set-LaunchPin $Fingerprint.path $Fingerprint.original $Fingerprint.candidate $Run 'publish'
    try {
        $Report.pin = 'pending'
        & $Confirm
        $Report.pin = 'confirmed'
        $accepted = $true
    } finally {
        if (!$accepted) {
            $Report.pin = 'rollback required'
            Set-LaunchPin $Fingerprint.path $Fingerprint.candidate $Fingerprint.original $Run 'rollback'
            $Report.pin = 'restored'
        }
    }
}
