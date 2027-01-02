# Verify imported source, an independent copy of the UI, and the extracted Windows zip.
param(
    [string]$Godot = $env:GODOT_BIN,
    [string]$Archive = (Join-Path $PSScriptRoot '..\build\Voidfire-3.0.1-Windows-x64.zip'),
    [string]$OutputDir = (Join-Path $PSScriptRoot '..\output\smoke'),
    [ValidateSet('All','Combat','Presentation','Campaign','Input')]
    [string]$Group = 'All'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'
$logs = [IO.Directory]::CreateDirectory($OutputDir).FullName
$problems = '^(SCRIPT ERROR|ERROR|WARNING: [0-9]+ ObjectDB)'
function Invoke-VoidfireTest([string]$Test,[string[]]$Extra) {
    $script = (Resolve-Path -LiteralPath (Join-Path $root "$Test.gd")).Path
    $name = Split-Path -Leaf $Test
    $log = Join-Path $logs "$name.log"
    & $Godot --headless --path $game --script $script --audio-driver Dummy --fixed-fps 60 --log-file "$log.engine" @Extra *> $log
    $rc = $LASTEXITCODE
    if ($rc -ne 0 -or (Select-String -LiteralPath $log -Pattern $problems -Quiet)) {
        Get-Content -LiteralPath $log -Tail 60 -Encoding UTF8
        throw "Failure in $Test ($rc)"
    }
    if ($name -eq 'campaign_test' -and -not (Select-String -LiteralPath $log -Pattern '^SIMULATIONS 3/3' -Quiet)) {
        throw 'A starting weapon failed to clear seed 41037.'
    }
    Write-Output "$Test passed"
    Get-Content -LiteralPath $log -Tail 1 -Encoding UTF8
}
if ($Group -in 'All','Combat') {
    foreach ($suite in 'game/test/combat_test','game/test/arsenal_test','game/test/encounter_test',
        'game/test/upgrades_test','game/test/couplings_test','game/test/district_test','game/test/coast_test',
        'game/test/wardens_test','game/test/regents_test','game/test/timetable_test','game/test/eclipse_test',
        'tools/v3/combat_balance','tools/v3/combat_review') {
        Invoke-VoidfireTest $suite @()
    }
}
if ($Group -in 'All','Presentation') {
    foreach ($suite in 'tools/v21/regression','tools/v21/foe_review','tools/v21/soundcheck','tools/v21/soundentry',
        'tools/v2/telegraph','tools/d_fx_test','tools/d_fx_salvo','tools/v2/atlas','tools/v2/clockwork',
        'tools/v2/sockets','tools/v2/overheat','tools/v2/gait','tools/v3/actors') {
        Invoke-VoidfireTest $suite @()
    }
    Invoke-VoidfireTest 'tools/v2/impact' @('--','--all')
    Invoke-VoidfireTest 'tools/v2/book' @('--','--mix','--links')
    Invoke-VoidfireTest 'tools/ui_sounds' @('--','--verify')
    Invoke-VoidfireTest 'tools/d_audit' @('--','--replay')
}
if ($Group -in 'All','Campaign') {
    Invoke-VoidfireTest 'tools/campaign_test' @('--','3')
}
if ($Group -in 'All','Input') {
    Invoke-VoidfireTest 'tools/v3/ux' @('--','--campaign')
    Invoke-VoidfireTest 'tools/v3/ux_fonts' @()
    & "$PSScriptRoot/run_input_test.ps1" -Godot $Godot -Fps 20 -OutputDir "$logs/input"
}
if ($Group -notin 'All','Campaign') { return }
$folder = Join-Path $logs 'Windows x64'
[IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $Archive).Path,$folder)
$exe = Join-Path $folder 'Voidfire.exe'
$version = (Select-String -LiteralPath "$game/project.godot" -Pattern '^config/version="(.*)"').Matches[0].Groups[1].Value
if (!$version -or (Get-Item -LiteralPath $exe).VersionInfo.FileVersion -ne "$version.0") { throw 'Archive has a different Windows version.' }
if ((Get-FileHash -LiteralPath "$folder/游玩说明.txt").Hash -ne (Get-FileHash -LiteralPath "$root/docs/试玩说明.txt").Hash) { throw 'Archive guide is stale.' }
if ((Get-FileHash -LiteralPath "$folder/OFL.txt").Hash -ne (Get-FileHash -LiteralPath "$root/tools/web/OFL.txt").Hash) { throw 'Missing or stale font license.' }
$log = Join-Path $logs 'package.log'
& $Godot --headless --main-pack "$folder/Voidfire.pck" --script "$root/tools/v21/package.gd" --log-file "$log.engine" *> $log
if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern $problems -Quiet) -or
    !(Select-String -LiteralPath $log -Pattern '^PACK resources=86 icons=128 .*failed=false' -Quiet)) {
    Get-Content -LiteralPath $log -Tail 20 -Encoding UTF8
    throw 'Packaged geometry failed'
}
Get-Content -LiteralPath $log -Tail 1 -Encoding UTF8
$log = Join-Path $logs 'packaged-game.log'
$proc = Start-Process -FilePath $exe -WorkingDirectory $folder -WindowStyle Hidden -Wait -PassThru -ArgumentList ('--headless --audio-driver Dummy --fixed-fps 20 --quit-after 4200 --log-file "'+$log+'" -- --replay --fast')
$lines = Get-Content -LiteralPath $log -Encoding UTF8
$lines | Select-Object -Last 4
if ($proc.ExitCode -ne 0 -or $lines -match $problems -or -not ($lines -match '^REPLAY ')) { throw 'Windows launch failed' }
$stats = ($lines -match '^REPLAY ')[0].Substring(7) | ConvertFrom-Json
if ($stats.phase -ne 'CLEARED' -or $stats.wave -ne 15 -or $stats.shops -ne 14 -or $stats.guns -ne 6 -or ($stats.boss_phases -join ',') -ne '0,1,2') { throw 'Packaged replay incomplete' }
Write-Output 'Windows x64 archive passed'
