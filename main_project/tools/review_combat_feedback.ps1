param(
    [string]$ClassicSource = 'C:/Games/Daggerfall/arena2',
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$Check,
    [switch]$ModSupport,
    [switch]$Headless,
    [switch]$SmokeTest,
    [switch]$DefeatSmokeTest,
    [int]$TimeoutSeconds = 300
)
# Direct first-person/feedback encounter; no preceding verification suite.
if($ModSupport){$Check=$true}
& "$PSScriptRoot/review_physical_settlement.ps1" -ClassicSource $ClassicSource -Godot $Godot -Check:$Check -Headless:$Headless -SmokeTest:$SmokeTest -DefeatSmokeTest:$DefeatSmokeTest -Feedback:$Check -ModSupport:$ModSupport -TimeoutSeconds $TimeoutSeconds
exit $LASTEXITCODE
