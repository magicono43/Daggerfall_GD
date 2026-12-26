#Requires -Version 7.0
# Read-only parser checks. The sources below are strings, never evaluated.
. "$PSScriptRoot/gd_index.ps1"

function Assert-Equal($Actual, $Expected, [string]$Case) {
    if (($Actual -join "`n") -cne ($Expected -join "`n")) {
        throw "$Case expected [$Expected], got [$Actual]"
    }
}

$path = 'scripts/nested/example.gd'
$code = @'
class_name Example
extends Node
@export var title = "a # ( ] \" quote"
## Limit for this node.
@export_range(0, 5)
var count = 3
const TEXT = """
func hidden(): pass
class Hidden:
"""
class Inner:
    signal done(value)
    static func call_me(
        value: String
    ) -> void:
        var local = "#call_me"
        print(value) # call_me()
enum Mode { ONE, TWO }
func call_me():
    Inner.call_me("hello")
    var cb = func():
        var nested = 1
    call("call_me")
    call_me_later()
const Other = preload("../other.gd")
# preload("res://scripts/missing.gd")
'@
$code = $code.Replace("`r`n","`n")
$outline = @(Get-Outline $path $code)
Assert-Equal ($outline | ForEach-Object { Format-Symbol $_ }) @(
    '1 class_name Example', '3 var title', '6 var count', '7-10 const TEXT',
    '11-17 class Inner', '12 signal Inner.done', '13-17 static func Inner.call_me',
    '18 enum Mode', '19-24 func call_me', '25 const Other'
) 'Names, scopes and source ranges'

$Limit = 2
Assert-Equal (Write-SourceRange $outline[2] $code) @(
    "$($path):6 var count", '4 ## Limit for this node.', '5 @export_range(0, 5)',
    'More lines through 6 | next -Skip 2 or -All'
) 'Only adjacent documentation and annotations'
$Skip = 2
Assert-Equal (Write-SourceRange $outline[2] $code) @(
    "$($path):6 var count", '6 var count = 3'
) 'Resume source'
Assert-Equal (Write-Matches $outline 'Results') @(
    'Results | 3-4 of 10 | next -Skip 4 or -All', $path, '  6 var count', '  7-10 const TEXT'
) 'Grouped outline and full count'

$hits = @(Find-References $path $code (Get-ReferencePattern 'call_me') 'call_me')
Assert-Equal $hits.Detail @('16 Inner.call_me','20 call_me','23 call_me') 'Strings, comments and callers'
$qualified = Get-ReferencePattern 'Inner.call_me'
Assert-Equal (Find-References $path $code $qualified 'Inner.call_me').Detail '20 call_me' 'Qualified caller'
Assert-Equal $qualified.IsMatch('Inner . call_me()') $true 'Whitespace around a dot'
Assert-Equal $qualified.IsMatch('OuterInner.call_me()') $false 'Whole identifier'
$scene = '[ext_resource path="res://scripts/other.gd"] ; "res://scripts/missing.gd"'
Assert-Equal (Find-ResourceLinks $path $code $path).Detail '25 -> scripts/other.gd' 'Relative preload'
Assert-Equal (Find-ResourceLinks 'scenes/a.tscn' $scene 'scripts/other.gd').Detail '1 -> selected file' 'Scene dependency'
Assert-Equal @(Find-ResourceLinks 'scenes/a.tscn' $scene 'scripts/missing.gd').Count 0 'Ignore scene comment'
Assert-Equal (Get-ResourceName 'res://scripts/other.gd') 'scripts/other.gd' 'Godot path'
Assert-Equal (Get-ResourceName '.\main_project\scripts\other.gd') 'scripts/other.gd' 'Windows path'
$rejected = $false
try { Get-ResourceName 'scripts/../outside.gd' } catch { $rejected = $true }
Assert-Equal $rejected $true 'Reject parent traversal'
'PASS GDScript index – declarations, ranges, paging, references, resource links and paths'
