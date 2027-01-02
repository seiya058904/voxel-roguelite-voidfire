# From the repository root, use the same official 4.8 editor as Windows.
param(
    [string]$Godot = $env:GODOT_BIN,
    [string]$OutputDir = (Join-Path $PSScriptRoot '../build/web'),
    [switch]$ReuseWindowsBake
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'
if (!$Godot) { throw 'Set GODOT_BIN to the Godot 4.8 console executable.' }
$engine = & $Godot --version
if ("$engine" -ne '4.8.stable.official.6b1d9928d') { throw "Unexpected editor $engine" }
$revision = git -C $root rev-parse HEAD
if ($revision -notmatch '^[0-9a-f]{40}$') { throw 'Expected a Git checkout.' }
if (git -C $root status --porcelain --untracked-files=normal -- game tools .github LICENSE) {
    if ($env:GITHUB_ACTIONS) { throw 'Changed release inputs' }
    $revision += '-dirty'
}
$version = (Select-String -Path "$game/project.godot" -Pattern '^config/version\.web="([^"]+)"$').Matches[0].Groups[1].Value
$dest = [IO.Directory]::CreateDirectory($OutputDir).FullName
if (Get-ChildItem -LiteralPath $dest -Force) { throw 'Use an empty Web output directory.' }
$base = "voidfire-$($revision.Substring(0,12))"
function Invoke-VoidfireWebStep([string]$Step, [string[]]$Options) {
    $log = "$dest-$Step.log"
    & $Godot --headless --log-file "$log.engine" @Options *> $log
    if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern '^(SCRIPT ERROR|SHADER ERROR|ERROR|WARNING: [0-9]+ ObjectDB)' -Quiet)) {
        Get-Content -LiteralPath $log -Encoding UTF8 -Tail 40
        throw "$Step failed"
    }
    Get-Content -LiteralPath $log -Encoding UTF8 | Select-String '^(PACK |BAKED |WEB )'
}
if (!$ReuseWindowsBake) {
    Invoke-VoidfireWebStep import @('--path',$game,'--import')
    Invoke-VoidfireWebStep bake @('--path',$game,'--script',"$PSScriptRoot/v21/bake.gd")
}
Invoke-VoidfireWebStep export @('--path',$game,'--export-release','Web',"$dest/$base.html")
Invoke-VoidfireWebStep geometry @('--main-pack',"$dest/$base.pck",'--script',"$PSScriptRoot/v21/package.gd")
Invoke-VoidfireWebStep coverage @('--main-pack',"$dest/$base.pck",'--script',"$PSScriptRoot/web/verify.gd",'--',$game,"$dest/$base.brand.webp")
Invoke-VoidfireWebStep notices @('--path',$game,'--script',"$PSScriptRoot/notices.gd",'--',"$dest/GODOT-NOTICES.txt")
Copy-Item -LiteralPath "$root/LICENSE" -Destination "$dest/LICENSE.txt"
Copy-Item -LiteralPath "$PSScriptRoot/web/OFL.txt" -Destination $dest
$html = Get-Content -LiteralPath "$dest/$base.html" -Raw -Encoding UTF8
if (!$html.Contains('threads: false') -or !$html.Contains($base+'.pck') -or !$html.Contains('@REVISION@') -or !$html.Contains('@BRAND_URL@') -or !$html.Contains('@PROGRAMS_URL@') -or !$html.Contains('@ENCOUNTERS_URL@')) {
    throw 'Missing single-thread shell or wrong asset prefix'
}
# Patch only the pinned Godot 4.8 Emscripten WebGL calls so VoidfirePrograms
# applies DISABLE_LIGHT_AREA and optional KHR_parallel_shader_compile on the
# real WebGL 2 context. Fail the build if the template ever changes.
$loaderPath = "$dest/$base.js"
$loader = Get-Content -LiteralPath $loaderPath -Raw -Encoding UTF8
if ($loader.Contains('GLctx.bindAttribLocation') -or $loader.Contains('GLctx.detachShader')) {
    throw 'Unexpected WebGL shader binding hooks in Emscripten loader'
}
$hooks = [ordered]@{
    'var program=GLctx.createProgram();' = 'VoidfirePrograms.submit(GLctx);var program=GLctx.createProgram();'
    'GLctx.createShader(shaderType)' = 'VoidfirePrograms.createShader(GLctx,shaderType)'
    'GLctx.shaderSource(GL.shaders[shader],source)' = 'VoidfirePrograms.shaderSource(GLctx,GL.shaders[shader],source)'
    'GLctx.compileShader(GL.shaders[shader])' = 'VoidfirePrograms.compile(GLctx,GL.shaders[shader])'
    'GLctx.getShaderParameter(GL.shaders[shader],pname)' = 'VoidfirePrograms.shaderParam(GLctx,GL.shaders[shader],pname)'
    'GLctx.attachShader(GL.programs[program],GL.shaders[shader])' = 'VoidfirePrograms.attach(GL.programs[program],GL.shaders[shader]);GLctx.attachShader(GL.programs[program],GL.shaders[shader])'
    'GLctx.transformFeedbackVaryings(program,vars,bufferMode)' = 'VoidfirePrograms.tf(GLctx,program,vars,bufferMode);GLctx.transformFeedbackVaryings(program,vars,bufferMode)'
    'GLctx.linkProgram(program);' = 'program=VoidfirePrograms.link(GLctx,program,GL.programs);'
}
foreach ($entry in $hooks.GetEnumerator()) {
    $hits = ([regex]::Matches($loader, [regex]::Escape($entry.Key))).Count
    if ($hits -ne 1) { throw "Expected 1 match for $($entry.Key), found $hits" }
    $loader = $loader.Replace($entry.Key, $entry.Value)
}
$prelude = Get-Content -LiteralPath "$PSScriptRoot/web/programs.js" -Raw -Encoding UTF8
($prelude + "`n;`n" + $loader) | Set-Content -LiteralPath $loaderPath -Encoding UTF8 -NoNewline

function Copy-VoidfirePrograms([string]$Source,[string]$Suffix) {
    $programsSource = Join-Path $PSScriptRoot "web/$Source.json.gz"
    if (!(Test-Path -LiteralPath $programsSource)) { return '' }
    $fs = [IO.File]::OpenRead($programsSource)
    try {
        $gz = [IO.Compression.GZipStream]::new($fs, [IO.Compression.CompressionMode]::Decompress)
        $sr = [IO.StreamReader]::new($gz, [Text.Encoding]::UTF8)
        $parsed = $sr.ReadToEnd() | ConvertFrom-Json
        if ($parsed.Count -ne 3 -or $parsed[0].Count -le 0 -or $parsed[0].Count -ge 20000 -or $parsed[1].Count -le 0 -or $parsed[1].Count -gt 800 -or $parsed[2].Count -le 0 -or $parsed[2].Count -gt 400) {
            throw "Invalid shader catalogue schema in $Source"
        }
        foreach ($entry in $parsed[2]) {
            if ($entry.Count -ne 2 -and $entry.Count -ne 4) {
                throw "Invalid program entry in $Source"
            }
        }
    } finally {
        $fs.Dispose()
    }
    $programsUrl = "$base.$Suffix.gz"
    Copy-Item -LiteralPath $programsSource -Destination "$dest/$programsUrl"
    return $programsUrl
}
$programsUrl = Copy-VoidfirePrograms first_battle_programs programs
$encountersUrl = Copy-VoidfirePrograms encounter_programs encounters
# The HTML entry is stable. Every referenced runtime file has a revision
# prefix, so a cached page can never mix two releases.
Move-Item -LiteralPath "$dest/$base.html" -Destination "$dest/index.html"
$html.Replace('@REVISION@',$revision).Replace('@VERSION@',$version).Replace('@PROGRAMS_URL@',$programsUrl).Replace('@ENCOUNTERS_URL@',$encountersUrl).Replace('@BRAND_URL@',"$base.brand.webp") | Set-Content -LiteralPath "$dest/index.html" -Encoding UTF8
foreach ($suffix in 'js','wasm','pck','brand.webp','audio.worklet.js','audio.position.worklet.js') {
    if ((Get-Item -LiteralPath "$dest/$base.$suffix").Length -le 0) { throw "Missing $suffix" }
}
$files = foreach ($item in Get-ChildItem -LiteralPath $dest -File | Sort-Object Name) {
    if ($item.Length -ge 100MB) { throw "Oversize Pages asset $item" }
    [ordered]@{name=$item.Name; bytes=$item.Length; sha256=(Get-FileHash -LiteralPath $item.FullName).Hash.ToLowerInvariant()}
}
[ordered]@{version=$version; revision=$revision; godot="$engine"; threads=$false; files=$files} |
    ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$dest/revision.json" -Encoding UTF8
Write-Output "Web $version at $revision in $dest"
