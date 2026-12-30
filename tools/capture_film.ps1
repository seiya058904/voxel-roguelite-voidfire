# Render overlapping chapters. Each later chapter simulates preceding waves before drawing.
# The overlap lets the editor keep all purchases at each cut. Use the Godot console binary.
param(
    [string] $Godot = $env:GODOT_BIN,
    [string] $Pack = 'build/1.0.0/Voidfire.pck',
    [string] $Output = 'output/movie-d',
    [ValidateRange(-1,64)][int] $SoftwareAdapter = -1,
    [int[]] $Starts = @(13,1,4,7,10)
)
$ErrorActionPreference = "Stop"
$base = (Resolve-Path -LiteralPath $Pack).Path
$dir = [IO.Directory]::CreateDirectory((Join-Path $PWD $Output)).FullName
foreach ($first in $Starts) {
    if ($first -notin 1,4,7,10,13) {throw "Expected a chapter start"}
    $last = [math]::Min(15,$first+3)
    $avi = Join-Path $dir "wave$first.avi"
    $log = Join-Path $dir "wave$first.log"
    if (Test-Path -LiteralPath $avi) { throw "Use a fresh output folder for $first" }
    $opt = '--main-pack "' + $base + '" --windowed --resolution 1920x1080 --write-movie "' + $avi +
        '" --fixed-fps 60 --disable-vsync --quit-after 10800 -- --replay --film --from-wave=' + $first + ' --to-wave=' + $last
    if ($SoftwareAdapter -ge 0) {
        $opt = "--rendering-driver d3d12 --gpu-index $SoftwareAdapter " + $opt
    }
    $proc = Start-Process -FilePath $Godot -WindowStyle Hidden -ArgumentList $opt -PassThru -RedirectStandardOutput $log -RedirectStandardError (Join-Path $dir "wave$first.err")
    if ($SoftwareAdapter -ge 0 -and -not $proc.HasExited) { $proc.PriorityClass = 'BelowNormal' }
    $proc.WaitForExit()
    $lines = Get-Content -LiteralPath $log -Encoding UTF8
    $lines | Select-Object -Last 8
    if ($SoftwareAdapter -ge 0 -and -not ($lines -match "^D3D12 .*Forward\+ .*Microsoft Basic Render Driver")) { throw "Software renderer expected" }
    if ($proc.ExitCode -ne 0 -or -not ($lines -match '^REPLAY ')) {throw "Capture failed at wave $first"}
    $run = ($lines -match '^REPLAY ')[0].Substring(7) | ConvertFrom-Json
    if ($run.wave -ne $last -or $run.phase -ne $(if ($last -eq 15) { 'CLEARED' } else { 'SHOP' })) {throw "Incomplete capture"}
    if ((Get-Item -LiteralPath $avi).Length -ge 4GB) {throw "Check AVI limit"}
    ffprobe -v error -show_entries stream=codec_name,width,height,sample_rate,r_frame_rate,duration,nb_frames -of compact $avi
    if ($LASTEXITCODE -ne 0) {throw "AVI failed to open"}
}
