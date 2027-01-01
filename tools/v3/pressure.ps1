# Isolated packaged Windows logic benchmark. No graphics or real-time FPS.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Binary,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9_-]+$')][string]$Label,
    [ValidateRange(1,20)][int]$Count=3
)
$ErrorActionPreference='Stop'
$exe=(Resolve-Path -LiteralPath $Binary).Path
$dest=[IO.Directory]::CreateDirectory("$PSScriptRoot/../../output/playwright/v3").FullName
$previous=$env:APPDATA
try {
    $results=foreach($i in 1..$Count) {
        $dir="$dest/$Label-$i"
        if(Test-Path -LiteralPath $dir){throw "Use a fresh label for $dir"}
        $env:APPDATA=[IO.Directory]::CreateDirectory($dir).FullName
        $arg='--headless --audio-driver Dummy --fixed-fps 60 --quit-after 4000 --log-file "'+$dir+'/game.log" -- --replay --crowd=120'
        $timer=[Diagnostics.Stopwatch]::StartNew()
        $process=Start-Process -FilePath $exe -WindowStyle Hidden -PassThru -ArgumentList $arg
        $peak=0
        while(!$process.WaitForExit(25)){
            $process.Refresh()
            if(!$process.HasExited){$peak=[math]::Max($peak,$process.PeakWorkingSet64)}
        }
        $elapsed=$timer.ElapsedMilliseconds
        $log=Get-Content -LiteralPath "$dir/game.log" -Encoding UTF8
        $row=($log -match '^REPLAY ' -replace '^REPLAY ','')|ConvertFrom-Json
        if($process.ExitCode -or $log -match '^(ERROR|SCRIPT ERROR)' -or $row.crowd_floor -ne 120 -or $row.peak_crowd -lt 120 -or $row.guns -ne 6 -or $row.elapsed -lt 36){
            throw "Pressure run failed. Check $dir/game.log"
        }
        [pscustomobject]@{n=$i;wall_ms=$elapsed;engine_ms=$row.wall_ms;peak_working_bytes=$peak;seed=$row.seed;steps=$row.steps;min=$row.min_crowd;max=$row.peak_crowd;orbs=$row.peak_orbs;batch=$row.peak_batch;kills=$row.kills}
    }
    $results|ConvertTo-Json|Set-Content -LiteralPath "$dest/$Label.json" -Encoding UTF8
    $results|Format-Table
} finally {
    $env:APPDATA=$previous
}
