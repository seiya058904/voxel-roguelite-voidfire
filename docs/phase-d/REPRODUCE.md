# Replaying the release

Use PowerShell 7 at the repository root. Set `GODOT_BIN` to the Godot 4.7.2 stable **console** binary, install the matching Windows export template, then use a clean checkout. The [Windows workflow](../../.github/workflows/windows.yml) pins both upstream archive digests. The game itself needs no Python or network service.

```powershell
$g = $env:GODOT_BIN
./tools/build_windows.ps1 -Godot $g
./tools/test_windows.ps1 -Godot $g
```

The first script imports the assets, exports the Windows release and writes the license information from the same editor. The second runs the game checks, starts a separate input-test project with isolated preferences, extracts the ZIP and plays the packaged campaign headlessly. A fast replay advances the game clock fivefold. A successful run reaches the ending with six weapons, fourteen shops and all three boss phases. It provides no measurement of rendering throughput.

## Real time

```powershell
$zip = (Resolve-Path build/Voidfire-1.0.0-Windows-x64.zip).Path
$dir = [IO.Directory]::CreateDirectory("$PWD/output/replay").FullName
[IO.Compression.ZipFile]::ExtractToDirectory($zip,$dir)
$exe = Join-Path $dir 'Voidfire.exe'
./tools/review_build.ps1 -Executable $exe -Cycles 1 -Name single-D
./tools/review_build.ps1 -Executable $exe -Cycles 16 -Name endurance-D
./tools/review_build.ps1 -Executable $exe -Cycles 16 -Headless -Name endurance-logic
```

Run these independently. The first two use a 1920 × 1080 window with the default high-quality preset. The third omits graphics to check memory and restarts independently of the display driver. All use the packaged program, the Dummy sound driver, seed 41037 and a ceiling of 120 FPS. Single rendered runs save images. Multiple runs stay in one process and restart through the scene's retry command. The pilot steers, visits shops and chooses upgrades. It does not set a loadout. Reports under `output/` include frame intervals, per-run results, engine probes and Windows memory samples. The game prints the screenshot location in its log. Replays bypass normal preferences.

## Frame time

Run the following **serially** on a quiet desktop. The old binaries are retained locally and are not redistributed here. The pressure series is uncapped. The test machine suffered [graphics timeouts](release/graphics.txt) during Vulkan and Direct3D 12 play. Save other work before testing and stop if a timeout recurs.

```powershell
./tools/d_measure.ps1 -Godot $g -Baseline build/0.2.0 -Candidate $dir -RenderingDriver d3d12
./tools/d_startup.ps1 -Baseline build/0.2.0 -Candidate $dir -RenderingDriver d3d12
py ./tools/d_release_report.py
py ./tools/d_release_report.py --folder docs/phase-d/release/raw
```

* The two Python commands read the [D3D12 and headless records](release/d3d12) and [earlier Vulkan measurements](release/raw) separately. The first two PowerShell commands show how to collect a fresh comparison on a suitable machine. The 0.2.0 default was Vulkan. Pass `--folder output/comparison` to read a new series. To include the process measurements, copy `output/startup/startup.csv` into that folder first.
* The historical [matched test](../../tools/matched.gd) drives the same path, view size, six starter guns, initial enemy count and 1,560 simulation steps. It bypasses the normal hit-stop countdown. The timer can stay frozen while attacks keep arriving. This magnifies the cost of re-submitting the same effects. This metric is unsuitable for predicting the frame rate of a normal run.
* The separate clock probe restores the countdown and times effect updates. The CPU probe logs a breakdown and viewport GPU time. Both add measurement overhead. Read the [diagnosis](perf/D07分析.txt) alongside their results.
* The native pressure runs play 36 simulated seconds at wave three. The zero setting adds 50 initial enemies. The other settings top up the crowd to 120, 240 or 360 before a step with the same fixed tier III loadout. The pilot is invulnerable in practice due to a large test health pool. The frame log skips the opening 1.5 seconds. Actual survivors and kills can differ.
* The resource test follows the campaign with a ten-second six-gun fixture to cover the remaining effects. The CSV marks those rows with `fixture=1`. First-use and shop probes use a 120 FPS limit and include the wait for the next frame. The four-frame startup test includes shutdown. It leaves operating system and driver caches intact.

## Layout and controls

```powershell
$pack = Join-Path $dir 'Voidfire.pck'
& $g --main-pack $pack --script "$PWD/tools/d_layout.gd" --audio-driver Dummy --windowed --fixed-fps 60 -- --replay "$PWD/output/layout"
./tools/run_input_test.ps1 -Godot $g -Rendered -Resolution 1024x768 -Fps 20
```

The layout fixture changes the actual window size, sends pointer events through the final viewport transform and checks the visible controls. It does not change the Windows DPI setting. The second test follows the full entry scene with input events. Keep its window focused while it runs.

## Capture

Use a fresh output directory, Python 3, FFmpeg with libx264, and ffprobe on PATH. Leave at least 25 GiB free for the overlapping masters.

```powershell
./tools/capture_film.ps1 -Godot $g -Pack $pack
py ./tools/finish_film.py
py ./tools/highlights.py
```

Godot MovieWriter renders at a fixed 60 frames per simulated second with 48 kHz stereo audio. The run is split at waves 4, 7, 10 and 13 to respect AVI size limits. Each later chapter simulates the preceding waves again before drawing. The shop demonstration buys, inspects and undoes one purchase. The joiner checks wave coverage, overlap cuts, frame and audio sample counts. It tapers each audio join over 25 ms. The recording documents the visuals. Use the separate real-time runs for performance.

The README loop was captured using Microsoft Basic Render Driver, a CPU adapter, with Direct3D 12 and Forward+. To do this on another machine, inspect the Direct3D 12 device list with `--verbose` and pass the Microsoft software adapter's own index to `-SoftwareAdapter`. Its number is machine-dependent. Software capture can take several hours.

## Build identity

The source fixes the main scene root's Godot node ID. The packager preserves a fixed entry order and stamps ZIP entries with the release date, 2026-12-30. It does not alter the working files or logs. The Windows export uses the system graphics runtime. On this workstation, two independent imports from the same game tree produced identical copies of every file, including the ZIP. The compression library, PowerShell and export template versions can affect hashes on other systems.
