# Local rendered test. The test owns only its child process and an isolated profile.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Label,
    [string]$Script = 'tools/v2/review.gd',
    [string[]]$Options = @(),
    [string]$Executable = $env:GODOT_BIN,
    [string]$Package,
    [string]$Checkout,
    [ValidateRange(10, 320)][int]$Cap = 60,
    [int]$Timeout = 180,
    [switch]$Fresh,
    [ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$CacheGroup,
    [switch]$Software
)
$ErrorActionPreference = 'Stop'
$base = (Resolve-Path -LiteralPath "$PSScriptRoot/../..").Path
$source = if ($Checkout) { (Resolve-Path -LiteralPath "$base/$Checkout").Path } else { $base }
if ($Checkout -and (!$source.StartsWith("$base\",[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath "$source/game/project.godot"))) {
    throw 'A comparison checkout must contain game/project.godot inside this workspace.'
}
$work = [IO.Directory]::CreateDirectory("$base/output/v2").FullName
$stopFile = "$work/hardware-halted.txt"
if (!$Software -and (Test-Path -LiteralPath $stopFile)) { throw "Hardware suspended. See $stopFile" }
if (!$Executable) { throw 'Set GODOT_BIN to the Godot executable' }
if ($Executable.EndsWith('_console.exe')) { $Executable = $Executable.Replace('_console.exe','.exe') }
$exe = Get-Item -LiteralPath $Executable
if (@(Get-CimInstance -ClassName Win32_Process -Filter "Name like 'Voidfire%' OR Name like 'Godot%'" | Where-Object { $_.CommandLine -notmatch '(^|\s)--headless(\s|$)' }).Count -gt 0) {
    throw 'Existing game or engine instance. Only one is permitted.'
}
$dir = "$work/runs/$Label"
if (Test-Path -LiteralPath $dir) { throw "Select a new label to retain evidence. $Label already exists." }
$log = "$dir/game.log"
$parameters = @('--windowed','--resolution','1920x1080','--audio-driver','Dummy',
    '--max-fps',"$Cap",'--rendering-driver','d3d12','--log-file',$log)
if ($Software) { $parameters += @('--gpu-index','1') }
if ($Package) { $parameters += @('--main-pack',(Resolve-Path -LiteralPath $Package).Path) }
elseif ($exe.Name -like 'Godot*') { $parameters += @('--path',"$source/game") }
if ($Script) { $parameters += @('--script',(Resolve-Path -LiteralPath "$source/$Script").Path) }
$parameters += '--'
$parameters += $Options
$arguments = ($parameters | ForEach-Object {
    if ($_ -match '["\r\n]') { throw 'Unexpected argument' }
    '"' + $_ + '"'
}) -join ' '
$before = Get-Date
$oldProfile = $env:APPDATA
$oldTarget = $env:VOIDFIRE_REVIEW
# Scene photographs can share the isolated development shader cache. Profiling
# and release executables always start with an independent profile.
$shared = (!$Fresh -and !$Package -and ($Script -like 'tools/v2/*.gd' -or $Script -in @('tools/portraits.gd','tools/mod_icons.gd','tools/foe_portraits.gd')) -and $Script -notmatch 'tour|perf|burn|bench')
$profile = if ($CacheGroup) { "$work/paired-$CacheGroup" } elseif ($shared) { "$work/review-cache" } else { "$dir/profile" }
$timer = [Diagnostics.Stopwatch]::StartNew()
try {
    $env:APPDATA = [IO.Directory]::CreateDirectory($profile).FullName
    $env:VOIDFIRE_REVIEW = [IO.Directory]::CreateDirectory("$dir/profile/Voidfire").FullName
    $proc = Start-Process -FilePath $exe.FullName -ArgumentList $arguments -WorkingDirectory $exe.DirectoryName -WindowStyle Hidden -PassThru
} finally {
    $env:APPDATA = $oldProfile
    $env:VOIDFIRE_REVIEW = $oldTarget
}
Write-Host "$Label  PID $($proc.Id)  $($exe.Name)  D3D12  $Cap FPS"
$data = [System.Collections.Generic.List[object]]::new()
$reason = ''
$overlaps = [System.Collections.Generic.List[int]]::new()
function Get-GraphicsIncident {
    $alerts = @(Get-WinEvent -FilterHashtable @{LogName='System';Id=4101;StartTime=$before} -ErrorAction SilentlyContinue)
    $alerts += @(Get-WinEvent -FilterHashtable @{LogName='Application';Id=1001;StartTime=$before} -ErrorAction SilentlyContinue |
        Where-Object { $_.Message -match 'LiveKernelEvent|amdkmdag|Godot_v4|Voidfire\.exe' })
    if ($alerts.Count) { return "Detected an OS exception at $($alerts[0].TimeCreated)" }
    if ((Test-Path -LiteralPath $log) -and (Select-String -LiteralPath $log -Pattern 'DEVICE_LOST|DEVICE_REMOVED|DEVICE_HUNG|0x887A000[567]|Device .*lost|GPU .*timeout|GPU crash|Fatal error' -Quiet)) {
        return 'Graphics error in log'
    }
    return ''
}
while (!$proc.WaitForExit(100)) {
    $proc.Refresh()
    if ($proc.HasExited) { break }
    $data.Add([pscustomobject]@{ ms=$timer.ElapsedMilliseconds; cpu_ms=$proc.TotalProcessorTime.TotalMilliseconds
        working_bytes=$proc.WorkingSet64; private_bytes=$proc.PrivateMemorySize64; peak_working_bytes=$proc.PeakWorkingSet64 })
    if ($data.Count % 30 -eq 0) {
        $reason = Get-GraphicsIncident
        $other = Get-CimInstance -ClassName Win32_Process -Filter "Name like 'Voidfire%' OR Name like 'Godot%'" |
            Where-Object { $_.ProcessId -ne $proc.Id -and $_.CommandLine -notmatch '(^|\s)--headless(\s|$)' }
        if ($other) { $overlaps.Add($timer.ElapsedMilliseconds) }
    }
    if ($timer.Elapsed.TotalSeconds -gt $Timeout) { $reason = 'Test exceeded its time limit' }
    if ($reason) {
        if (!$proc.HasExited) { $proc.Kill() }
        break
    }
}
$proc.WaitForExit()
$data | Export-Csv -LiteralPath "$dir/process.csv" -Encoding utf8
if ($overlaps.Count) {
    $overlaps | Set-Content -LiteralPath "$dir/overlap-ms.txt" -Encoding ascii
    Write-Warning "Concurrent rendered process detected. Keep $Label out of performance results."
}
if (!$reason) { $reason = Get-GraphicsIncident }
if ($proc.ExitCode -lt 0 -and !$reason) { $reason = "Process exception $($proc.ExitCode)" }
if ($reason) {
    $report = "$before  $Label  $reason  $log"
    if (!$Software) { $report | Add-Content -LiteralPath $stopFile -Encoding UTF8 }
    throw $report
}
# Record content identities after timing, so hashing cannot warm the files.
$inputs = @($exe.FullName)
if ($Package) {
    $inputs += (Resolve-Path -LiteralPath $Package).Path
} elseif ($exe.Name -like 'Voidfire*.exe') {
    $inputs += [IO.Path]::ChangeExtension($exe.FullName,'.pck')
}
if ($Script) { $inputs += (Resolve-Path -LiteralPath "$source/$Script").Path }
$hashes = foreach ($path in $inputs) {
    "$((Get-FileHash -LiteralPath $path).Hash)  $([IO.Path]::GetFileName($path))"
}
@("cap=$Cap driver=d3d12 audio=Dummy options=$($Options -join ' ')") + $hashes |
    Set-Content -LiteralPath "$dir/launch.txt" -Encoding utf8
Get-Content -LiteralPath $log -Encoding UTF8 -Tail 22
if ($proc.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|SCRIPT ERROR:|SHADER ERROR:' -Quiet)) {
    throw "Inspect $log  exit $($proc.ExitCode)"
}
