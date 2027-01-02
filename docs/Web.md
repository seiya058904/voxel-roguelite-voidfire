# Voidfire Web 3.0.1

[Play the campaign](https://seiya058904.github.io/voxel-roguelite-voidfire/) · [Live revision and SHA-256 hashes](https://seiya058904.github.io/voxel-roguelite-voidfire/revision.json) · [Windows release](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v3.0.1)

## Play and settings

Use an up-to-date browser with WebGL 2 and WebAssembly. Turn a touch device sideways. If the browser declines a [fullscreen request](https://developer.mozilla.org/en-US/docs/Web/API/Element/requestFullscreen), use its own fullscreen control. The loading page uses a small mip level of the same title texture as the game. A native progress bar reports actual download progress, then the message changes while the engine prepares the scene. The first tap or key press enables sound. Drag on free space to move and tap the magnifier with a second finger to zoom. A canceled touch releases the controls. Leaving the window pauses active combat. A hidden page also mutes the audio bus until a new gesture. Rotating into portrait opens a prompt and pauses combat. The smaller portrait layout remains available by explicit choice.

The canvas fits inside the [safe area](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Environment_variables/Using) with a 16∶9 input rectangle on coarse-pointer devices. UI and game coordinates remain at 1920 × 1080. Width is capped at 1920 physical pixels for this canvas. Touch devices reporting at most four logical processors or at most 4 GiB of memory start in the lighter preset unless a saved preference overrides it. Missing device hints alone do not trigger it. The browser preset changes the shadow atlas from 2048 to 1024 and switches off 2× MSAA. The enemies, weapons, gameplay, mesh detail and particle pools stay the same. Choose **画质** in the pause menu to change this. See [landscape controls and UI tests](v3/Interface.md).

The shell keeps only `preferences.cfg` in the `settings` store of the `voxel-roguelite-voidfire` IndexedDB database. It mounts no shared persistent filesystem. Unsupported settings, a blocked database or a failed transaction leave the game playable with session settings. A malformed record is preserved. Reloading ends a run. The lifecycle handlers use [visibility changes](https://developer.mozilla.org/en-US/docs/Web/API/Document/visibilitychange_event), focus changes and page transitions. A lost graphics context stops play and displays an error. Follow the [graphics advisory](../README.md#play).

## Build

Use a clean Git checkout, PowerShell 7, the official Godot 4.8 stable console editor and matching release templates. See the [pinned downloads and hashes](../.github/workflows/windows.yml).

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
./tools/build_web.ps1 -OutputDir "$PWD/build/web"
```

Use a fresh output directory. Use `-ReuseWindowsBake` only immediately after a build of the same geometry. Serve the generated directory over HTTPS or localhost with `application/wasm` for WASM. Direct file opening does not work. The single-thread template requires neither cross-origin isolation nor a service worker.

The [loader](../tools/web/shell.html) overlaps [Wasm initialization, pack loading](https://docs.godotengine.org/en/stable/tutorials/platform/web/html5_shell_classref.html), settings restoration and the optional shader download. The entry page embeds the Git revision. JS, worklets, WASM, the PCK, the loading title and the shader catalogues have revision-prefixed filenames. Local release-input edits mark the revision dirty. Repeated Godot bakes can generate different PCK bytes. Compare each distribution against its own `revision.json`.

Main pushes and manual runs on main deploy the verified directory. Pull requests run the build and tests without deploying. Only the deployment job has Pages and OIDC write access.

## Rendering and audio

- The browser uses Compatibility with WebGL 2 and shares the 60 Hz simulation with Windows. Windows uses Forward+ and Direct3D 12. The game implements movement and collision itself. Web disables the unused 2D and 3D physics servers to avoid accumulating unused worker groups in the single-thread template. Revisit this choice before adding engine physics bodies.
- Six prebuilt district scenes preserve their animation anchors. Only two non-market districts stay cached at once. The moon market keeps live clocks, lighting, reflections, gates and trains. The browser uses broad spotlights in place of rectangular lights. [The WebGL adapter](../tools/web/programs.js) always normalizes Godot's GLES3 scene shaders with `DISABLE_LIGHT_AREA` and canonical light-disable flags on `MODE_UNSHADED` materials so unshaded shaders never recompile when combat omni lights toggle on or off (including on Firefox and without a catalogue). Recheck the specialization if the lighting model or the pinned engine changes.
- Additive combat discharge profiles are split across three commutative batches (`discharge.gdshader` for core wave-1 profiles `0..12`, `discharge_tech.gdshader` for `13..25`, and `discharge_district.gdshader` for `26..43`), and flat brush strokes use 2-triangle quads while only `Mark.HELIX` uses a subdivided ribbon mesh. On Web first-battle entry, two hidden warming frames behind the loading overlay compile both unlit and omni-lit first-battle variants before active gameplay starts.
- When [parallel shader compilation](https://developer.mozilla.org/en-US/docs/Web/API/KHR_parallel_shader_compile) is available, the loader queues all 281 opening and pressure programs (including the 4 transform-feedback particle programs) during `prime()` in longest-processing-time-first order (boot TF and largest shaders first, then battle shaders). Program reuse requires an exact vertex, fragment, and transform-feedback varying match after normalization. Failed, late, or unsupported downloads fall back cleanly to engine compilation. Four seconds into battle, a separate 67 KB catalogue prelinks 40 late-campaign shader pairs (2 per 50 ms) while retaining still-unused prelinked programs until the 10-minute retirement timer. Missing files leave the engine in charge. See [WebGL best practices](https://developer.mozilla.org/en-US/docs/Web/API/WebGL_API/WebGL_best_practices) and [measured frame times](v3/Performance.md).
- Baked portraits use lossless WebP (`save_webp_to_buffer(false)`), verified bit-exact against RGBA8 source pixels during every bake, reducing the Web PCK by 5.87 MiB (-10.2%).
- Web Audio uses Sample playback. The recordings, hit cues and priorities are shared with Windows. The browser loads the chosen district track on demand and skips obsolete requests. Desktop panner buses stay desktop-only.
- The checked-in game font is a [HarfBuzz subset](https://harfbuzz.github.io/harfbuzz-hb-subset.html) of [Noto Sans CJK SC Bold 2.004](https://github.com/notofonts/noto-cjk/blob/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Sans/SubsetOTF/SC/NotoSansSC-Bold.otf). Both packages include the [SIL Open Font License](../tools/web/OFL.txt). The full source font stays in the development tree. Web uses the subset with system fallback disabled. Windows retains the preferred local faces and adds the subset as a fallback.

## Refresh derived assets

The regular build uses the checked-in font and shader catalogues. Browser checks and collection run headless by default. The optional `VOIDFIRE_VISIBLE=1` setting opens a window for explicit display checks. When adding text, run [subset.py](../tools/web/subset.py) with native HarfBuzz and its subset library available. On Windows, supply `--dll-dir` pointing to those libraries. The source hash must match the pinned face. The pack test checks the source glyph inventory, all 214 audio clips and the five enemy motion families.

After shader changes, run the following against a local Web export with Python, Playwright and Chrome. The recorder disables optional prelinking for the capture, records transform-feedback programs, and orders entries longest-processing-time-first within boot and battle phases. The second pass appends the extra six-gun pressure variants. The third pass runs an accelerated campaign in a local touch viewport and records only the additional pairs, then build the Web release again.

```powershell
py tools/web/collect_programs.py --site build/web --all-starters
py tools/web/collect_programs.py --site build/web --extend-crowd
py tools/web/collect_programs.py --site build/web --campaign-out tools/web/encounter_programs.json.gz
py tools/v3/desktop.py build/web --tour
py tools/v3/mobile.py build/web
```

[Acceptance](v3/Acceptance.md) separates browser automation, simulated touch campaigns, staged screenshots and packaged replay results. No physical phone was used in the 3.0 test matrix.
