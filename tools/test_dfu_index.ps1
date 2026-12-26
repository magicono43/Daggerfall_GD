#Requires -Version 7.0
# In-memory only. Never change the local index or load a DFU assembly.
. "$PSScriptRoot/dfu_index.ps1"

function Assert-Equal($Actual,$Expected,[string]$Case) {
    if (($Actual -join "`n") -cne ($Expected -join "`n")) {
        throw "$Case expected [$Expected], got [$Actual]"
    }
}

function Assert-Rejected([scriptblock]$Action,[string]$Reason) {
    try { [void](& $Action) }
    catch {
        if ($_.Exception.Message.Contains($Reason)) { return }
        throw
    }
    throw "Expected rejection containing $Reason"
}

$path = 'Scripts/Example.cs'
$code = @'
namespace Example
{
    public class Menu
    {
        const string Texture = "MENU.IMG";
        int a, b;
        public event System.Action Closed;
        public bool Active { get; set; }
        public class Button
        {
            /// Click with a label.
            public void Click(
                string label)
            {
                string text = "void Hidden() { }";
                // Click("again");
            }
            public void Click() { Click("ok"); }
        }
#if UNITY_EDITOR
        public void Preview() {}
#else
        public void Show() {}
#endif
    }
}
'@
$code = $code.Replace("`r`n","`n")
$catalog = New-Catalog ([ordered]@{ $path=$code })
Assert-Equal ($catalog.TrimEnd().Replace("`t",' ')) @(
    '@Scripts/Example.cs', '3 25 class Menu', '5 5 const Menu.Texture',
    '6 6 field Menu.a', '6 6 field Menu.b', '7 7 event Menu.Closed',
    '8 8 property Menu.Active', '9 19 class Menu.Button',
    '12 17 method Menu.Button.Click', '18 18 method Menu.Button.Click', '23 23 method Menu.Show'
) 'Scopes, overloads, fields, strings, event, preprocessor and ranges'

$hash = Get-Digest $utf8.GetBytes($catalog)
$saved = "DFU1`tcurrent`t$hash`n$catalog"
Assert-Equal (Get-Catalog $saved 'current') $catalog 'Round trip'
Assert-Rejected { Get-Catalog $saved 'changed' } 'outdated'
Assert-Rejected { Get-Catalog ($saved+'more') 'current' } 'damaged'
Assert-Rejected { Get-Catalog '' 'current' } 'Missing'
Assert-Rejected { New-Catalog ([ordered]@{ $path='class Broken {' }) } 'Example.cs'

$entries = ($catalog -split "`n",2)[1]
$hits = @(Find-ReferenceLines $path $code $entries '\bClick\b')
Assert-Equal $hits.Detail @('11 Menu.Button','12 Menu.Button.Click','16 Menu.Button.Click','18 Menu.Button.Click') 'One hit per line, including comments'
Assert-Equal (Find-ReferenceLines $path $code $entries 'Preview').Detail '21 Menu' 'Inactive branch remains searchable'
$row = [pscustomobject]@{ Path=$path; Start=12; End=17; Detail='12-17 method Menu.Button.Click' }
$second = [pscustomobject]@{ Path=$path; Start=18; End=18; Detail='18 method Menu.Button.Click' }
$overloads = @(Write-Page @($row,$second) 'Choices' @{ $path=$code })
Assert-Equal $overloads[3,5] @('    public void Click(', '    public void Click() { Click("ok"); }') 'Overload previews'
$Limit = 2
Assert-Equal (Write-Excerpt $row $code) @(
    'Scripts/Example.cs:12-17 method Menu.Button.Click', '11             /// Click with a label.',
    '12             public void Click(', 'More through 17 | next -Skip 2 or -All'
) 'Doc comment and source paging'
$Skip = 2
Assert-Equal (Write-Page $hits 'Hits') @(
    'Hits | 3-4 of 4', $path, '  16 Menu.Button.Click', '  18 Menu.Button.Click'
) 'Grouped output'
Assert-Equal (Get-AssetPath '.\Assets\Scripts\Example.cs') $path 'Asset path'
Assert-Rejected { Get-AssetPath 'Scripts/../outside' } 'relative'

$shared = "  - m_Id: 15`n    m_Key: testXname`n  - m_Id: 275`n    m_Key: test.name`n"
$english = "  - m_Id: 275`n    m_Localized: Correct`n  - m_Id: 15`n    m_Localized: Other`n"
Assert-Equal (Get-StringLocations $shared $english 'test.name') 'id 275 | Shared Data:4 | en:2 | Correct' 'Join by ID and match literal key'
Assert-Equal (Get-StringLocations $shared '' 'test.name') 'id 275 | Shared Data:4 | English entry missing' 'Missing translation'
'PASS DFU index – declarations, ranges, paging, references, paths, stale data and localization'
