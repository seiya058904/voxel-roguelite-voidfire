# Replays do not read or update the user's preferences.
param(
    [string] $Executable = (Join-Path $PSScriptRoot '..\build\3.0.1\Voidfire.exe'),
    [switch] $Pressure,
    [switch] $Headless,
    [ValidateRange(0,419)][int] $Crowd = 0,
    [ValidateRange(1,100)][int] $Cycles = 1,
    [ValidateSet('default','d3d12','vulkan')][string] $RenderingDriver = 'default',
    [string] $Name = 'review'
)
$ErrorActionPreference = 'Stop'
if ($Name -notmatch '^[a-zA-Z0-9_-]+$') { throw "Provide a simple run name" }
$root = Split-Path -Parent $PSScriptRoot
$dir = Join-Path $root 'output'
[void][System.IO.Directory]::CreateDirectory($dir)
$log = Join-Path $dir "$Name.log"
$exe = (Resolve-Path -LiteralPath $Executable).Path
$options = '--windowed --resolution 1920x1080 --audio-driver Dummy --log-file "' + $log + '" '
if ($RenderingDriver -ne 'default') { $options += "--rendering-driver $RenderingDriver " }
if ($Crowd -gt 0) { $Pressure = $true }
if ($Headless) {
    if ($Pressure -or $RenderingDriver -ne 'default') { throw 'Headless endurance cannot measure a rendering driver or graphics pressure.' }
    $options = '--headless --audio-driver Dummy --log-file "' + $log + '" '
}
if ($Pressure) { $options += '--disable-vsync --max-fps 0 -- --replay --pressure' }
else { $options += "--max-fps 120 -- --replay --cycles=$Cycles" }
if ($Crowd -gt 0) { $options += " --crowd=$Crowd" }
$timer = [Diagnostics.Stopwatch]::StartNew()
$proc = Start-Process -FilePath $exe -ArgumentList $options -WindowStyle Hidden -PassThru -WorkingDirectory (Split-Path -Parent $exe)
$samples = [System.Collections.Generic.List[object]]::new()
while (-not $proc.HasExited) {
    $proc.Refresh()
    if ($proc.HasExited) { break }
    $samples.Add([PSCustomObject]@{ms=$timer.ElapsedMilliseconds; working_bytes=$proc.WorkingSet64; private_bytes=$proc.PrivateMemorySize64; peak_working_bytes=$proc.PeakWorkingSet64})
    Start-Sleep -Milliseconds 250
}
$proc.WaitForExit()
$samples | Export-Csv -LiteralPath (Join-Path $dir "$Name.csv") -Encoding UTF8
$lines = Get-Content -LiteralPath $log -Encoding UTF8
$lines | Select-Object -Last 23
if ($RenderingDriver -ne 'default' -and -not ($lines -match "^$RenderingDriver .*Forward\+")) { throw 'Graphics driver fallback' }
if ($proc.ExitCode -ne 0 -or $lines -match '^(SCRIPT ERROR|ERROR|WARNING: [0-9]+ ObjectDB)' -or -not ($lines -match '^REPLAY ')) { throw 'Replay failed' }
$where = ($lines -match '^Evidence ')[0].Substring(9)
$report = Get-Content -LiteralPath (Join-Path $where 'run.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Copy-Item -LiteralPath (Join-Path $where 'run.json') -Destination (Join-Path $dir "$Name.json")
$stats = ($lines -match '^REPLAY ')[0].Substring(7) | ConvertFrom-Json
if ($Pressure) {
    if ($stats.peak_crowd -lt 50 -or $stats.guns -ne 6 -or $stats.elapsed -lt 36) { throw 'Stress workload incomplete' }
} elseif ($stats.phase -ne 'CLEARED' -or ($stats.shops -ne 14*$Cycles) -or $stats.wave -ne 15 -or $stats.cycles -ne $Cycles -or ($stats.boss_phases -join ",") -ne "0,1,2" -or $stats.guns -ne 6 -or -not $stats.charge_seen -or -not $stats.stomp_seen) { throw 'Run incomplete' }
if ($Crowd -gt 0 -and $stats.peak_crowd -lt $Crowd-15) { throw 'Crowd missing' }
if (-not $Pressure) {
    foreach ($run in $report.trace) {
        if (($run[5] -join ',') -ne '0,1,2' -or $run[1] -le 0) { throw 'Unfinished boss' }
    }
}
Write-Output ("peak process working set {0:N1} MiB" -f (($samples | Measure-Object -Property peak_working_bytes -Maximum).Maximum/1MB))
