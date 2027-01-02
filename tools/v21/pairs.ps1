# Execute serially with a new, isolated profile per launch. Only the full campaign includes the built-in screenshots.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Series,
    [ValidateSet('switch','wide','scene','pressure','campaign')][string[]]$Cases = @('switch','wide','scene','pressure'),
    [string]$Baseline = 'build/2.1.1',
    [string]$Candidate = 'build/3.0.1'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/../..").Path
foreach ($case in $Cases) {
    $rates = if ($case -eq 'wide') { 144,60 } elseif ($case -eq 'campaign') { 60 } else { 144 }
    foreach ($rate in $rates) {
        $sequence = if ($case -eq 'campaign') { 'A','B' } else { 'A','B','B','A' }
        $n = 0
        foreach ($version in $sequence) {
            $n++
            $dir = if ($version -eq 'A') { $Baseline } else { $Candidate }
            $label = "$Series-$case-$rate-$n$version"
            $test = @{Label=$label; Cap=$rate; Fresh=$true; Timeout=135}
            switch ($case) {
                'pressure' {
                    $test.Executable = "$dir/Voidfire.exe"
                    $test.Script = ''
                    $test.Options = '--replay','--crowd=120'
                }
                'campaign' {
                    $test.Executable = "$dir/Voidfire.exe"
                    $test.Timeout = 810
                    $test.Script = ''
                    $test.Options = @('--replay')
                }
                'wide' {
                    $test.Package = "$dir/Voidfire.pck"
                    $test.Script = 'tools/v2/tour.gd'
                    $test.Options = '0','2','--wide','--duration=18','--rack=2,8,14,15,28,3','--parts=5,10,19,26,36,37'
                }
                'scene' {
                    $test.Package = "$dir/Voidfire.pck"
                    $test.Script = 'tools/v2/tour.gd'
                    $test.Options = '2','--market-roster','--wide','--duration=18','--rack=2,8,14,15,28,3','--parts=5,10,19,26,36,37'
                }
                'switch' {
                    $test.Package = "$dir/Voidfire.pck"
                    $test.Script = 'tools/v21/switch.gd'
                }
            }
            $deadline = (Get-Date).AddMinutes(20)
            while (Get-CimInstance -ClassName Win32_Process -Filter "Name like 'Voidfire%' OR Name like 'Godot%'" |
                   Where-Object { $_.CommandLine -notmatch '(^|\s)--headless(\s|$)' }) {
                if ((Get-Date) -gt $deadline) { throw 'Graphics still in use' }
                Start-Sleep -Seconds 10
            }
            & "$root/tools/v2/run.ps1" @test
            if (Test-Path -LiteralPath "$root/output/v2/runs/$label/overlap-ms.txt") {
                throw "Concurrent renderer. Keep the trace, repeat the comparison with a fresh label."
            }
        }
    }
}
