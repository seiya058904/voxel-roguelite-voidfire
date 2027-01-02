# Private portable profile. Accelerated logic checks only, no display timings.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Label,
    [ValidateRange(2,50)][int]$Rounds=16,
    [string]$Binary='build/3.0.1/Voidfire.exe'
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path "$PSScriptRoot/../..").Path
$dir="$root/output/v21/$Label"
if(Test-Path -LiteralPath $dir){throw 'Choose a fresh label'}
$before=$env:APPDATA
try {
    $env:APPDATA=[IO.Directory]::CreateDirectory($dir).FullName
    $argsList='--headless --audio-driver Dummy --fixed-fps 20 --quit-after '+(4200*$Rounds)+' --log-file "'+$dir+'/rounds.log" -- --replay --fast --cycles='+$Rounds
    $game=Start-Process -FilePath (Resolve-Path -LiteralPath $Binary).Path -WindowStyle Hidden -PassThru -ArgumentList $argsList
} finally {
    $env:APPDATA=$before
}
$clock=[Diagnostics.Stopwatch]::StartNew()
$samples=while(!$game.WaitForExit(250)){
    $game.Refresh()
    if(!$game.HasExited){
        [pscustomobject]@{ms=$clock.ElapsedMilliseconds;working=$game.WorkingSet64;private=$game.PrivateMemorySize64}
    }
}
$samples|Export-Csv -LiteralPath "$dir/process.csv" -Encoding utf8
$lines=Get-Content -LiteralPath "$dir/rounds.log" -Encoding UTF8
$lines|Select-Object -Last 2
if($game.ExitCode -or $lines -match '^(ERROR|SCRIPT ERROR|WARNING: [0-9]+ ObjectDB)'){throw 'Endurance failed'}
$run=Get-ChildItem -LiteralPath $dir -Recurse -File -Filter run.json
$data=Get-Content -LiteralPath $run.FullName -Encoding utf8 -Raw|ConvertFrom-Json
if($data.cycles -ne $Rounds -or $data.phase -ne 'CLEARED' -or $data.shops -ne 14*$Rounds -or
    $data.trace.Count -ne $Rounds -or @($data.trace | Where-Object {($_[5] -join ',') -ne '0,1,2'}).Count){
    throw 'Partial or inconsistent replay'
}
Write-Output "Completed $Rounds campaigns"
