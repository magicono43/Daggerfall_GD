param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [switch]$SmokeTest,
    [switch]$Headless,
    [int]$TimeoutSeconds=300
)
# Direct room entry; no preceding verification course or export.
$ErrorActionPreference='Stop'
$manifest=Get-Content -LiteralPath "$PSScriptRoot/../tests/room_review_resources.json" -Raw|ConvertFrom-Json
$sourceRoot=[IO.Path]::GetFullPath($ClassicSource)
$guards=@();$reviewExit=1
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $path=[IO.Path]::GetFullPath((Join-Path $sourceRoot $entry.Name))
        if([IO.Path]::GetDirectoryName($path) -ine $sourceRoot){throw 'Review source escaped selected classic directory.'}
        $guard=[IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        $guards+=,$guard
        if((Get-FileHash -LiteralPath $path).Hash -ine $entry.Value){throw "Review source differs from observed input: $($entry.Name)"}
    }
    Write-Output "Preparing Privateer's Hold with classic textures and walking. The first content preparation may take about a minute."
    & "$PSScriptRoot/review_physical_settlement.ps1" -WalkingRoom -ClassicSource $ClassicSource -SmokeTest:$SmokeTest -Headless:$Headless -TimeoutSeconds $TimeoutSeconds
    $reviewExit=$LASTEXITCODE
} finally {foreach($guard in $guards){$guard.Dispose()}}
exit $reviewExit
