<h1 align="center">Voxel Roguelite: Voidfire · 体素肉鸽：虚空火力</h1>
<p align="center">
  <strong>Six worlds. Fifteen waves. One panda mechanic.</strong><br>
  <a href="https://seiya058904.github.io/voxel-roguelite-voidfire/">Play in your browser</a> &nbsp; · &nbsp;
  <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.1/Voidfire-3.0.1-Windows-x64.zip">Download for Windows x64</a> &nbsp; · &nbsp;
  <a href="docs/试玩说明.txt">中文游玩指南</a> &nbsp; · &nbsp;
  <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.1/SHA256.txt">SHA-256</a>
</p>

[![The panda mechanic and the six-barrel cannon in the lantern market](docs/v3/media/moon-title.webp)](https://seiya058904.github.io/voxel-roguelite-voidfire/)

**Windows and Web 3.0.1** · Single player · Simplified Chinese · Godot 4.8

Skate over a canal of clockwork fish. Pick up batteries to level up, then spend them on six orbiting gun mounts. The weapons aim and fire on their own. You steer through the gaps, decide when to fuse a pair of guns and take on the guardian of your chosen district.

## Play

**[Web](https://seiya058904.github.io/voxel-roguelite-voidfire/)** runs the full campaign in a WebGL 2 browser. Allow time for the first download and shader compilation. Tap or press a key to enable sound. Turn your phone sideways, drag anywhere on open ground and use a second finger to tap the magnifier for a wider view. Losing focus pauses combat. Tap **继续战斗** to resume. Only settings persist. Reloading ends the run.

![Two fingers control movement and the camera independently in landscape](docs/v3/media/landscape.png)

**[Windows x64](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v3.0.1)** uses Direct3D 12. Extract the entire unsigned archive. Launch `Voidfire.exe` with `Voidfire.pck` beside it. A Chinese fallback font is included. Settings live in `%APPDATA%\Voidfire\preferences.cfg`.

> **Graphics advisory**
>
> An RX 7900 XT with driver 31.0.24033.1003 previously had [timeouts on Direct3D 12 and Vulkan](docs/phase-d/release/graphics.txt). A [2.1 Windows campaign](docs/v21/Performance.md) stopped on error `0x887A0005`. The cause remains unresolved. A timeout can interrupt the desktop. Save other work before playing and stop if it happens. Local 3.0 Windows package checks ran without graphics. See [validation and limitations](docs/v3/Acceptance.md).

The game features flashes and fast movement. You can disable camera shake and interface motion from the pause menu.

| Keyboard or mouse | Action |
| --- | --- |
| WASD or arrow keys | Move |
| Wheel or Tab in combat | Zoom or switch to the wide view |
| 1–3 or click | Pick a starter or upgrade |
| Tab, Shift + Tab, Enter | Move focus and confirm |
| R, Ctrl + Z at a shop | Refresh or undo the last trade |
| Drag or Q / E in the codex | Rotate a model. Double-click or press Home to reset |
| Esc, P or Space | Pause, inspect your build or resume |
| M, F11 | Toggle sound or fullscreen |

## Your first build

Start in **月面夜市** with the rotary cannon to push back close attackers. The railgun pierces a line and the firecracker pod deals splash damage. If you pick rockets, look for a close-range backup before the lion arrives in wave three.

Choose from **34 weapons and 48 upgrades**. Try ice spines and dragon fire together. Give a gravity well a pump to pull batteries within reach. In the codex, follow a linked icon to see which weapons activate an upgrade and at what tier.

<p>
  <img src="docs/v3/media/touch-partners.webp" width="49%" alt="Looking up compatible equipment in the codex">
  <img src="docs/v3/media/touch-preview.webp" width="49%" alt="Previewing an offer before spending batteries">
</p>

Two matching guns can fire side by side or fuse into one higher-tier weapon. At the shop, tap an offer to preview a purchase. Lock it to keep it for the next stop. Check which upgrades would go inactive before selling a gun. You can undo the last trade until you refresh or leave.

## Six routes through the night

Select the place name on the title screen to change districts. The five codex shelves include **30 common enemies, 10 elites and six guardians**. A gold shield marks a guardian changing phase. Watch for attacks already in motion while your guns turn to its escort.

![Choosing a destination and its final guardian](docs/v3/media/touch-atlas.webp)

| Destination | Guardian | What to watch for |
| --- | --- | --- |
| 月面夜市 · Lunar Market | 蚀日金乌 · Golden Crow | Find the gap in the feathers. |
| 赤霄铸城 · Cinder Foundry | 赤炉烛龙 · Furnace Dragon | Leave room to cross the expanding rings. |
| 青莲泽 · Lotus Marsh | 青翎莲君 · Lotus Regent | Move between the petals before the blossom opens. |
| 极光冰港 · Aurora Harbor | 巡灯鲸王 · Lantern Whale | Get clear of the crossing harpoons. |
| 云樱环线 · Blossom Line | 终点站长 · Stationmaster | Wait for the last carriage to pass. |
| 星渊之眼 · Eye of the Rift | 蚀星天犬 · Eclipse Hound | Keep moving between landings. |

<p>
  <img src="docs/v3/media/temper.webp" width="49%" alt="A close-up of ice and fire meeting the Furnace Dragon">
  <img src="docs/v3/media/counter.webp" width="49%" alt="The Golden Crow launches a fan of directional shots">
  <img src="docs/v3/media/lilies.webp" width="49%" alt="Warning rings under the Lotus Regent">
  <img src="docs/v3/media/shield.webp" width="49%" alt="The Eclipse Hound changing phase">
</p>

These close-ups use staged encounters in the game renderer. [Compare the six districts at matching camera positions](docs/v3/Art.md) or see the [character studies](docs/v3/Actors.md), [combat and balance tests](docs/v3/Combat.md) and [touch controls](docs/v3/Interface.md).

## Build and verify

Use PowerShell 7 and the official [Godot 4.8 stable Windows editor and matching export templates](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable). From a fresh checkout, run the following commands at the repository root.

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
./tools/build_windows.ps1
./tools/test_windows.ps1
./tools/build_web.ps1 -ReuseWindowsBake
```

The build precomputes 34 weapon assemblies, 46 enemy meshes, six district scenes and 128 lossless WebP portraits. Source runs use procedural geometry. The Windows archive lands at `build/Voidfire-3.0.1-Windows-x64.zip`. For subsequent builds use fresh directories with `-OutputDir` and pass the corresponding ZIP to the tests with `-Archive`.

[CI](.github/workflows/windows.yml) verifies combat, presentation, input, campaigns and the extracted executable before exporting the Web build. See the [Web build notes](docs/Web.md), [deployed revision](https://seiya058904.github.io/voxel-roguelite-voidfire/revision.json), [3.0.1 release notes](docs/v3/RELEASE.md), [measurements](docs/v3/Performance.md) and [acceptance report](docs/v3/Acceptance.md). The [2.1 release](docs/v21/RELEASE.md), [2.0 archive](docs/v2/RELEASE.md) and [earlier art credits](docs/v2/美术与研究.md) remain available.

© 2026 seiya058904. [All rights reserved](LICENSE). The official Windows release is available for personal, non-commercial play. The public source is available for inspection. Godot and third-party material retain their own licenses, including the [bundled font](tools/web/OFL.txt).
