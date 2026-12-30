# Feed the same script and flags to the two stock Windows builds, in series.
param(
    [string]$Godot = $env:GODOT_BIN,
    [string]$Baseline = 'build/0.2.0',
    [string]$Candidate = 'build/1.0.0',
    [string]$OutputDir = 'output/comparison',
    [ValidateSet('default','d3d12','vulkan')][string] $RenderingDriver = 'default',
    [switch]$ContinueSeries,
    [switch]$SkipFirstUse
)
$ErrorActionPreference = 'Stop'
$raw = [IO.Directory]::CreateDirectory($OutputDir).FullName
$root = Split-Path -Parent $PSScriptRoot
$builds = @{ C=(Resolve-Path $Baseline).Path; D=(Resolve-Path $Candidate).Path }
$logs = [IO.Directory]::CreateDirectory((Join-Path $root "output/measure-$RenderingDriver")).FullName
function Invoke-VoidfireProbe([string]$Key,[string]$Kind,[int]$Run) {
    $code = "$Kind-$Key-$Run"
    $pck = Join-Path $builds[$Key] 'Voidfire.pck'
    $test = @{ matched='matched'; shop='d_perf_shop'; clock='d_perf_fx'; resources='first_use'; cpu='d_perf_matched' }[$Kind]
    $script = Join-Path $PSScriptRoot "$test.gd"
    $file = Join-Path $raw "$code.json"
    if ($Kind -in 'shop','resources') { $file = Join-Path $raw "$code.csv" }
    if (Test-Path -LiteralPath $file) {
        if ($ContinueSeries) { Write-Output "Kept $code"; return }
        throw "Provide a fresh folder or -ContinueSeries for verified previous observations."
    }
    $opt = '--max-fps 0 --quit-after 30000 -- "'+$file+'" --replay'
    if ($Kind -eq 'clock') { $opt += ' --tick-stops' }
    if ($Kind -in 'shop','resources') { $opt = '--max-fps 120 --quit-after 72000 -- --replay --cycles=2 "'+$file+'"' }
    $flags = '--main-pack "'+$pck+'" --script "'+$script+'" --audio-driver Dummy --windowed --resolution 1920x1080 --disable-vsync '+$opt
    if ($RenderingDriver -ne 'default') { $flags = "--rendering-driver $RenderingDriver " + $flags }
    $proc = Start-Process -FilePath $Godot -WindowStyle Hidden -ArgumentList $flags -PassThru -Wait -RedirectStandardOutput "$logs/$code.log" -RedirectStandardError "$logs/$code.err"
    if ($proc.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $file) -or (Select-String -LiteralPath "$logs/$code.err" -Pattern '^(SCRIPT ERROR|ERROR|WARNING: [0-9]+ ObjectDB)' -Quiet)) { throw "Check $code in $logs" }
    if ($RenderingDriver -ne 'default' -and -not (Select-String -LiteralPath "$logs/$code.log" -Pattern "^$RenderingDriver .*Forward\+" -Quiet)) { throw "Driver fallback, check $code" }
    if ($Kind -in 'shop','resources') {
        if (-not (Select-String -LiteralPath "$logs/$code.log" -Pattern '^OBSERVED' -Quiet)) { throw "$code incomplete" }
    } elseif ((Get-Content -Raw -LiteralPath $file | ConvertFrom-Json).steps -ne 1560) { throw "$code incomplete" }
    Write-Output "$code complete"
}
foreach ($n in 1,2,3) {
    $order = if ($n -eq 2) { 'D','C' } else { 'C','D' }
    foreach ($key in $order) {
        Invoke-VoidfireProbe $key 'matched' $n
        if ($n -lt 3) { Invoke-VoidfireProbe $key 'shop' $n }
    }
}
foreach ($n in 0,120,240,360) {
    $order = if ($n -in 120,360) { 'D','C' } else { 'C','D' }
    foreach ($key in $order) {
        $name = "pressure-$key-$n"
        if ($ContinueSeries -and (Test-Path -LiteralPath "$raw/$name.json")) { continue }
        $exe = Join-Path $builds[$key] 'Voidfire.exe'
        $label = "$name-$RenderingDriver"
        & "$PSScriptRoot/review_build.ps1" -Executable $exe -Name $label -Pressure -Crowd $n -RenderingDriver $RenderingDriver
        foreach ($ext in 'csv','json') {
            Copy-Item -LiteralPath "$root/output/$label.$ext" -Destination "$raw/$name.$ext"
        }
    }
}
foreach ($kind in 'clock','cpu') {
    foreach ($key in 'C','D') { Invoke-VoidfireProbe $key $kind 1 }
}
if (-not $SkipFirstUse) {
    foreach ($key in 'C','D') { Invoke-VoidfireProbe $key 'resources' 1 }
}
