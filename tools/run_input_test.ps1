# From the repository root, run .\tools\run_input_test.ps1 -Godot <Godot console executable>
# Add -Rendered -Resolution 1024x768 to exercise a letterboxed window and capture frames.
# Import and test a private copy so preferences never touch the player's profile.
param(
    [switch] $Rendered,
    [string] $Resolution = '1280x720',
    [ValidateRange(10,60)]
    [int] $Fps = 10,
    [string] $OutputDir,
    [string] $Godot = $env:GODOT_BIN
)
$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $binary = Get-Command -Name 'godot4','godot' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $binary) { throw 'Supply the Godot 4.8 console executable with -Godot or set GODOT_BIN.' }
    $Godot = $binary.Source
}
$game = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\game')).Path
$mode = if ($Rendered) { "window-$Resolution" } else { 'headless' }
if ($Resolution -notmatch '^\d{3,5}x\d{3,5}$') { throw 'Use WIDTHxHEIGHT for the window size.' }
if (!$OutputDir) { $OutputDir = Join-Path (Split-Path -Parent $PSScriptRoot) "output/input-d/$mode-$Fps" }
$sandbox = Join-Path $outputDir 'input_sandbox'
$target = 'Voidfire-InputReview-D'
$project = Get-Content -LiteralPath (Join-Path $game 'project.godot') -Encoding UTF8 -Raw
$project = $project.Replace('config/custom_user_dir_name="Voidfire"', ('config/custom_user_dir_name="' + $target + '"'))
if (-not $project.Contains(('config/custom_user_dir_name="' + $target + '"'))) { throw 'Input test needs an isolated user:// directory' }
[void][System.IO.Directory]::CreateDirectory($sandbox)
[System.IO.File]::WriteAllText((Join-Path $sandbox 'project.godot'), $project)
foreach ($part in 'main.tscn', 'main.gd', 'replay.gd', 'art', 'audio', 'battle', 'ui', 'web/VoidfireSC.otf', 'web/VoidfireSC.otf.import') {
    $files = Get-ChildItem -LiteralPath (Join-Path $game $part) -File -Recurse
    foreach ($file in $files) {
        $relative = $file.FullName.Substring($game.Length + 1)
        $copy = Join-Path $sandbox $relative
        [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($copy))
        [System.IO.File]::Copy($file.FullName,$copy,$true)
    }
}
& $Godot --headless --path $sandbox --import --log-file (Join-Path $outputDir 'input_import.log') | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Isolated project import failed.' }
$scriptFile = Join-Path $PSScriptRoot 'input_test.gd'
$testLog = Join-Path $outputDir 'input_test.log'
$godotArgs = @('--path',$sandbox,'--script',$scriptFile,'--audio-driver','Dummy','--resolution',$Resolution,
    '--fixed-fps',$Fps,'--disable-vsync','--quit-after',($Fps * 990),'--log-file',$testLog)
if ($Rendered) { $godotArgs += '--windowed' } else { $godotArgs += '--headless' }
& $Godot @godotArgs
if ($LASTEXITCODE -ne 0) { throw "Godot exited with $LASTEXITCODE" }
if (-not (Select-String -LiteralPath $testLog -Pattern '^INPUT PASS' -Quiet)) { throw 'Godot exited before a successful test result.' }
if (Select-String -LiteralPath $testLog -Pattern '^(SCRIPT ERROR|ERROR|WARNING: [0-9]+ ObjectDB)' -Quiet) { throw 'Godot logged runtime errors or leaked objects.' }
