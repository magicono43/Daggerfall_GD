# Fast checks for the developer tool. All publication targets are fixtures.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../../tools/launch_cache_inputs.ps1"
$root = Assert-RunArtifactPath "$script:RunArtifactBase/lcq-tests-$([guid]::NewGuid().ToString('N'))"
"Launch cache helper checks: $root"
$checks = @()
function Assert-Case([string]$Name, [bool]$Passed) {
    if (!$Passed) { throw "Failed: $Name" }
    $script:checks += $Name
}
function Assert-Refusal([string]$Name, [string]$Pattern, [scriptblock]$Action) {
    $message = ''
    try { & $Action | Out-Null } catch { $message = $_.Exception.Message }
    Assert-Case "$Name ($message)" ($message -match $Pattern)
}

New-Item -ItemType Directory -Path "$root/scripts/data" | Out-Null
$file = "$root/$cacheScript"
$old = '0'*64
$source = "const GENERATORS := [`"one`",`"two`"]`r`nconst GENERATOR_HASH := `"$old`"`r`n# $old`r`n"
[IO.File]::WriteAllText($file,$source)
[IO.File]::WriteAllText("$root/scripts/data/one.gd","one`r`n")
[IO.File]::WriteAllText("$root/scripts/data/two.gd","two`n")
$fp = Get-LaunchFingerprint $root
$expected = Get-LaunchTextHash ((Get-LaunchTextHash "one`n")+(Get-LaunchTextHash "two`n"))
Assert-Case 'declared order, LF normalization' ($fp.digest -ceq $expected)
Assert-Case 'only replace the declaration' ($fp.candidate -ceq $source.Replace("`"$old`"","`"$expected`""))
[IO.File]::WriteAllText("$root/scripts/data/one.gd","one`n")
Assert-Case 'line endings alone do not invalidate' ((Get-LaunchFingerprint $root).digest -ceq $fp.digest)
[IO.File]::AppendAllText("$root/scripts/data/one.gd","# changed")
Assert-Case 'a comment invalidates' ((Get-LaunchFingerprint $root).digest -cne $fp.digest)
[IO.File]::WriteAllText("$root/scripts/data/one.gd","one`n")
[IO.File]::WriteAllText($file,$source.Replace('two','../two'))
Assert-Refusal 'reject path escape' 'invalid or repeated' { Get-LaunchFingerprint $root }
[IO.File]::WriteAllText($file,$source+$source)
Assert-Refusal 'ambiguous declarations' 'expected one' { Get-LaunchFingerprint $root }
[IO.File]::WriteAllText($file,$source)
$original = (Get-FileHash -LiteralPath $file).Hash
foreach ($case in 'fail','success','concurrent','conflict') {
    $run = Join-Path $root $case
    New-Item -ItemType Directory -Path $run | Out-Null
    $state = [ordered]@{pin='unchanged'}
    [IO.File]::WriteAllText($file,$source)
    switch ($case) {
        'fail' {
            Assert-Refusal 'failed confirmation' 'fixture failure' {
                Invoke-LaunchPinUpdate $fp $run $state { throw 'fixture failure' }
            }
            Assert-Case 'byte-exact rollback' ($state.pin -eq 'restored' -and (Get-FileHash -LiteralPath $file).Hash -ceq $original)
        }
        'success' {
            Invoke-LaunchPinUpdate $fp $run $state {
                Assert-Case 'confirmation sees candidate' ([IO.File]::ReadAllText($file) -ceq $fp.candidate)
            }
            Assert-Case 'confirmed pin now current' ($state.pin -eq 'confirmed' -and (Get-LaunchFingerprint $root).previous -ceq $fp.digest)
        }
        'concurrent' {
            [IO.File]::AppendAllText($file,'new work')
            Assert-Refusal 'reject intervening edit' 'concurrent edit' { Invoke-LaunchPinUpdate $fp $run $state {} }
            Assert-Case 'preserve intervening edit' ([IO.File]::ReadAllText($file) -ceq ($source+'new work'))
        }
        'conflict' {
            Assert-Refusal 'rollback conflict' 'concurrent edit' {
                Invoke-LaunchPinUpdate $fp $run $state { [IO.File]::AppendAllText($file,'new work'); throw 'fixture failure' }
            }
            Assert-Case 'preserve late edit and original' ($state.pin -eq 'rollback required' -and
                [IO.File]::ReadAllText($file) -ceq ($fp.candidate+'new work') -and (Get-FileHash "$run/publish.before").Hash -ceq $original)
        }
    }
}
Assert-Refusal 'cleanup restricted to launch copy' 'expected the disposable' { Remove-LaunchCopy $root }
@{checks=$checks; count=$checks.Count; ok=$true} | ConvertTo-Json | Set-Content -LiteralPath "$root/result.json"
"PASS launch cache helpers checks=$($checks.Count)"
