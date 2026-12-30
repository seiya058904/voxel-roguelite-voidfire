# Verify imported source, an independent copy of the UI, and the extracted Windows zip.
param(
    [string]$Godot = $env:GODOT_BIN,
    [string]$Archive = (Join-Path $PSScriptRoot '..\build\Voidfire-1.0.0-Windows-x64.zip'),
    [string]$OutputDir = (Join-Path $PSScriptRoot '..\output\smoke')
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
    & $Godot --headless --path $game --script $script --audio-driver Dummy --fixed-fps 60 @Extra *> $log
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
foreach ($suite in 'game/test/combat_test','game/test/arsenal_test','game/test/encounter_test','tools/d_fx_test','tools/d_fx_salvo') {
    Invoke-VoidfireTest $suite @()
}
Invoke-VoidfireTest 'tools/ui_sounds' @('--','--verify')
Invoke-VoidfireTest 'tools/d_audit' @('--','--replay')
Invoke-VoidfireTest 'tools/campaign_test' @('--','3')
& "$PSScriptRoot/run_input_test.ps1" -Godot $Godot -Fps 20
$folder = Join-Path $logs 'Windows x64'
[IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $Archive).Path,$folder)
$exe = Join-Path $folder 'Voidfire.exe'
$log = Join-Path $logs 'packaged-game.log'
$proc = Start-Process -FilePath $exe -WorkingDirectory $folder -WindowStyle Hidden -Wait -PassThru -ArgumentList ('--headless --audio-driver Dummy --fixed-fps 20 --quit-after 4200 --log-file "'+$log+'" -- --replay --fast')
$lines = Get-Content -LiteralPath $log -Encoding UTF8
$lines | Select-Object -Last 4
if ($proc.ExitCode -ne 0 -or $lines -match $problems -or -not ($lines -match '^REPLAY ')) { throw 'Windows launch failed' }
$stats = ($lines -match '^REPLAY ')[0].Substring(7) | ConvertFrom-Json
if ($stats.phase -ne 'CLEARED' -or $stats.wave -ne 15 -or $stats.shops -ne 14 -or $stats.guns -ne 6 -or ($stats.boss_phases -join ',') -ne '0,1,2') { throw 'Packaged replay incomplete' }
Write-Output 'Windows x64 archive passed'
