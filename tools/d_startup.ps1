# Fresh process and first four frames through real Windows startup and shutdown.
# --replay shields player settings. Keep driver and OS caches intact.
param(
    [string]$Baseline = 'build/0.2.0',
    [string]$Candidate = 'build/1.0.0',
    [ValidateSet('default','d3d12','vulkan')][string] $RenderingDriver = 'default',
    [string]$OutputDir = 'output/startup'
)
$ErrorActionPreference = 'Stop'
$builds = @{ C=(Resolve-Path $Baseline).Path; D=(Resolve-Path $Candidate).Path }
$dir = [IO.Directory]::CreateDirectory($OutputDir).FullName
$records = foreach ($key in 'C','D','D','C','C','D') {
    $exe = Join-Path $builds[$key] 'Voidfire.exe'
    $log = Join-Path $dir "process-$key-$([DateTime]::Now.Ticks).log"
    $flags = '--windowed --resolution 1920x1080 --disable-vsync --audio-driver Dummy --quit-after 4 --log-file "'+$log+'" -- --replay'
    if ($RenderingDriver -ne 'default') { $flags = "--rendering-driver $RenderingDriver " + $flags }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $exe -WindowStyle Hidden -WorkingDirectory $builds[$key] -ArgumentList $flags -PassThru -Wait
    $timer.Stop()
    $lines = Get-Content -LiteralPath $log -Encoding UTF8
    if ($RenderingDriver -ne 'default' -and -not ($lines -match "^$RenderingDriver .*Forward\+")) { throw 'Graphics driver fallback' }
    if ($proc.ExitCode -ne 0 -or -not ($lines -match '^Evidence ') -or $lines -match '^(SCRIPT ERROR|ERROR|WARNING: [0-9]+ ObjectDB)') { throw "Check $log" }
    [pscustomobject]@{build=$key; milliseconds=$timer.ElapsedMilliseconds; exit=$proc.ExitCode; frames=4}
}
$records | Export-Csv -LiteralPath "$dir/startup.csv" -Encoding UTF8 -NoTypeInformation
$records
