param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$SmokeTest,
    [int]$TimeoutSeconds=300
)
# A focused seeded normal picker, not the full slot assertion inventory.
& "$PSScriptRoot/verify_save_slots.ps1" -Mode rendered -Review -SmokeTest:$SmokeTest -ClassicSource $ClassicSource -Godot $Godot -TimeoutSeconds $TimeoutSeconds
exit $LASTEXITCODE
