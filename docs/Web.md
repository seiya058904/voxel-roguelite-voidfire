# Voidfire Web 2.1.1-web.2

[Play the full campaign](https://seiya058904.github.io/voxel-roguelite-voidfire/) · [Deployed revision and SHA-256 hashes](https://seiya058904.github.io/voxel-roguelite-voidfire/revision.json) · [Windows 2.1.1](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v2.1.1)

## Running and publishing

Use a clean checkout, PowerShell 7, Git, the official Godot 4.8 stable console editor and the matching release templates. See [the workflow](../.github/workflows/windows.yml) for the pinned downloads and hashes.

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
./tools/build_web.ps1
```

Use a fresh `-OutputDir` for each build. The script imports the game, bakes the same assets as Windows, exports the single-thread Web preset, patches the pinned Godot 4.8 Emscripten WebGL shader hooks with [programs.js](../tools/web/programs.js), validates and stages the optional first-battle shader catalogue (`*.programs.gz`), verifies the exported pack and generates the final HTML, notices and manifest. Use `-ReuseWindowsBake` only immediately after a Windows build from the same sources. Serve the resulting directory (default `build/web`) over HTTPS or localhost with `application/wasm` for WASM. Opening the file from disk does not work. No cross-origin isolation or service worker is required.

To refresh `tools/web/first_battle_programs.json.gz` after changing shaders or upgrading Godot, run `python tools/web/collect_programs.py --site build/web --all-starters` against a local Web export in a fresh Chrome profile.

The entry page embeds the full Git revision. Scripts, worklets, WASM, PCK and the optional shader catalogue use a revision prefix. Local edits to release inputs mark the build dirty. Compare files against the manifest from the same build. Repeated Godot scene bakes can produce different PCK bytes.

CI runs Windows and Web checks on pull requests. The four Windows test groups run concurrently on one worker with separate logs. Running `./tools/test_windows.ps1` locally runs all four in sequence. Only a push to main or a manual run on main can upload and deploy the tested directory. Only the deployment job has Pages and OIDC write permissions. Windows archives and historical tags are separate.

## Platform decisions

- The campaign, 60 Hz simulation, six regions, builds, enemy counts and art assets are shared. The Web preset uses WebGL 2 Compatibility at a logical 1920 × 1080, 2× MSAA and a 2048 directional shadow map. Low quality switches to no MSAA and 1024. Windows defaults remain Forward+, Direct3D 12, 4× and 4096.
- Web shaders compensate for the Compatibility color space and specialize enemy motion by baked joint range. Warm-up covers the first combat draw without advancing combat. Other regions load on demand. Broad colored spotlights replace the market's rectangular lights; [programs.js](../tools/web/programs.js) always applies the Godot 4.8 GLES3 `DISABLE_LIGHT_AREA` specialization on every WebGL 2 path. Recheck this optimization if the engine changes or Web gains rectangular lights.
- When the browser exposes `KHR_parallel_shader_compile`, [programs.js](../tools/web/programs.js) optionally pre-compiles and links an exact catalogue of the 248 post-transform vertex/fragment pairs used during startup and first battle on the real WebGL 2 context (skipping transform-feedback particle programs). Compile and link status are always checked against the real WebGL shader/program objects without faking success. Missing catalogues, unsupported extensions (including Firefox, which currently does not expose `KHR_parallel_shader_compile`), source mismatches and `webglcontextlost` all fall back cleanly to Godot's normal synchronous WebGL 2 path.
- Paired local measurements (Windows, RX 7900 XT, 1280 × 720, 2 interleaved cold/warm pairs against `5e2c2a9`): on Chrome cold, startup fell from 12.55 s to 5.10 s (-59.4%), first battle entry from 6.46 s to 0.26 s (-96.0%, max transition rAF 6,438.9 → 242.2 ms), and active first-combat max frame from 1,093.8 ms to 48.4 ms (-95.6%, frames > 100 ms from 3.5 to 0.0, 246/246 non-TF exact hits, JS heap 141.9 → 98.7 MB). On Chrome warm, first battle fell from 0.58 s to 0.25 s (-56.9%) and active combat max frame from 114.0 ms to 28.0 ms (-75.4%). On Firefox (`KHR_parallel_shader_compile` unavailable), both cold and warm runs stay on the normal fallback path with 0 errors and cold shader linking can still stall for several seconds.
- The game computes its own movement and collisions. Web keeps the physics tick and disables the unused 2D and 3D physics servers to avoid outstanding worker groups in the single-thread template. Revisit this if adding physics bodies. The Web culling threshold also keeps the scene on the serial path.
- Web Audio uses Sample playback, gated by a user gesture. The recordings, mix priorities and music transitions are shared. Desktop panner buses stay desktop-only. The single-thread build loads the requested region track on demand and skips obsolete requests.
- The browser stores only the text of `preferences.cfg` in the `settings` store of the `voxel-roguelite-voidfire` IndexedDB database. It mounts no shared persistent filesystem. If storage fails or the saved text is invalid, the page warns the player and stops writing. Reloading ends the current run. Windows continues to use its existing settings path.
- Web bundles the unmodified [Noto Sans CJK SC Bold subset OTF, v2.004](https://github.com/notofonts/noto-cjk/blob/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Sans/SubsetOTF/SC/NotoSansSC-Bold.otf) under the [SIL Open Font License](../tools/web/OFL.txt). SHA-256 is `c6cb5a93abaa9edc8ee7463b7ebb7f42d618d40e6ed2f7a5371c97b0b64767c0`. The Web pack check tests the source character inventory with system fallback disabled, all 214 recordings, baked geometry, portraits and motion families. Windows excludes this font.

## Release checks

Use a fresh browser profile. Compare the page revision and manifest against the deployed commit. Check title text, first gesture, mute and unmute, fullscreen, all region previews, the compendium and the first fight. Switch away during combat, return and resume. Test drag, view and pause in landscape. Change a preference, refresh, close and reopen the page. In disposable profiles also deny IndexedDB and inject a malformed setting, then verify that it survives another save attempt unchanged.

For a local performance comparison use the existing `--replay --record` showcase on both targets at 1280 × 720. Supply the arguments after Godot's `--` separator in a local test shell only. Keep startup and first-scene stalls separate from sampled fight frames. Check the complete accelerated replay separately from real-time frame measurements. The [graphics advisory](../README.md#play) still applies. Stop testing immediately on device loss or timeout.

Engine references include [Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [project settings](https://docs.godotengine.org/en/4.8/classes/class_projectsettings.html) and [audio playback modes](https://docs.godotengine.org/en/4.8/tutorials/audio/audio_streams.html).
