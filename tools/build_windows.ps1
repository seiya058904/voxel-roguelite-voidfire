# Run from a clean checkout with Godot 4.8 stable and matching export templates.
param(
    [string] $Godot = $env:GODOT_BIN,
    [string] $OutputDir = (Join-Path $PSScriptRoot '..\build')
)
$ErrorActionPreference = 'Stop'
if (-not $Godot) { throw 'Set GODOT_BIN or pass -Godot with the Godot console executable.' }
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'
$versionLine = Select-String -LiteralPath (Join-Path $game 'project.godot') -Pattern '^config/version="(\d+\.\d+\.\d+)"$'
if (-not $versionLine) { throw 'Missing release version.' }
$version = $versionLine.Matches[0].Groups[1].Value
$destination = [IO.Directory]::CreateDirectory($OutputDir).FullName
$bin = Join-Path $destination $version
$archive = Join-Path $destination "Voidfire-$version-Windows-x64.zip"
if ((Test-Path -LiteralPath $bin) -or (Test-Path -LiteralPath $archive)) { throw 'Choose a fresh output directory with -OutputDir.' }
$engine = & $Godot --version
if ($LASTEXITCODE -ne 0 -or "$engine" -notmatch '^4\.8\.stable\.official\.') { throw "Expected official Godot 4.8 stable, got $engine." }
[void][IO.Directory]::CreateDirectory($bin)
function Invoke-VoidfireBuildStep([string]$Step,[string[]]$Options) {
    $log = Join-Path $destination "$Step-$version.log"
    & $Godot --headless --path $game @Options *> $log
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern '^(SCRIPT ERROR|ERROR|WARNING: [0-9]+ ObjectDB)' -Quiet)) {
        Get-Content -LiteralPath $log -Tail 50 -Encoding UTF8
        throw "$Step failed with exit code $exitCode. See $log."
    }
}
Invoke-VoidfireBuildStep 'import' @('--import')
Invoke-VoidfireBuildStep 'geometry' @('--script',(Join-Path $PSScriptRoot 'v21/bake.gd'))
$exe = Join-Path $bin 'Voidfire.exe'
Invoke-VoidfireBuildStep 'export' @('--export-release','Windows',$exe)
Invoke-VoidfireBuildStep 'notices' @('--script',(Join-Path $PSScriptRoot 'notices.gd'),'--',(Join-Path $bin 'GODOT-NOTICES.txt'))
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination $bin
Copy-Item -LiteralPath (Join-Path $root 'docs\试玩说明.txt') -Destination (Join-Path $bin '游玩说明.txt')
Copy-Item -LiteralPath (Join-Path $root 'tools/web/OFL.txt') -Destination $bin
$parts = 'Voidfire.exe','Voidfire.pck','GODOT-NOTICES.txt','LICENSE','OFL.txt','游玩说明.txt'
foreach ($part in $parts) {
    if ((Get-Item -LiteralPath (Join-Path $bin $part)).Length -le 0) { throw "Empty $part" }
}
if ((Get-Item -LiteralPath $exe).VersionInfo.FileVersion -ne "$version.0") { throw 'Windows version resource mismatch.' }
# Only ZIP entry timestamps are normalized. Keep the actual file and build log times.
if ((Get-ChildItem -LiteralPath $bin -Force).Count -ne $parts.Count) { throw 'Review additional runtime files before packaging.' }
$zip = [IO.Compression.ZipFile]::Open($archive,[IO.Compression.ZipArchiveMode]::Create,[Text.Encoding]::UTF8)
try {
    foreach ($part in $parts) {
        $entry = $zip.CreateEntry($part,[IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = [DateTimeOffset]::new(2026,12,30,0,0,0,[TimeSpan]::FromHours(9))
        $target = $entry.Open()
        try {
            $source = [IO.File]::OpenRead((Join-Path $bin $part))
            try { $source.CopyTo($target) } finally { $source.Dispose() }
        } finally {
            $target.Dispose()
        }
    }
} finally {
    $zip.Dispose()
}
Get-FileHash -LiteralPath $archive -Algorithm SHA256
