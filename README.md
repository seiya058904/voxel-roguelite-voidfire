<p align="center">
  <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v1.0.0"><img src="docs/media/cover.png" width="100%" alt="Illustration of a panda mechanic racing through a lantern market under a solar eclipse"></a>
</p>
<h1 align="center">Voxel Roguelite: Voidfire · 体素肉鸽：虚空火力</h1>
<p align="center">
  The night market is still open. Keep the lights on for fifteen waves.
</p>
<p align="center">
  <strong><a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v1.0.0/Voidfire-1.0.0-Windows-x64.zip">Download for Windows x64</a></strong>
  &nbsp; · &nbsp; <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v1.0.0/Voidfire-1.0.0-Wave13-1080p60.mp4">Watch wave 13 · 27s</a>
  &nbsp; · &nbsp; <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v1.0.0/SHA256.txt">SHA-256</a>
  &nbsp; · &nbsp; <a href="docs/试玩说明.txt">中文游玩指南</a>
</p>

**1.0.0** &nbsp; / &nbsp; Single player &nbsp; / &nbsp; Simplified Chinese &nbsp; / &nbsp; Keyboard and mouse

**Graphics advisory.** Windows uses Direct3D 12 by default. On an RX 7900 XT with driver 31.0.24033.1003, we saw [graphics timeouts](docs/phase-d/release/graphics.txt) with both Direct3D 12 and Vulkan. A timeout can close the game and interrupt the desktop. Save other work before playing.

You steer a panda mechanic across a moonlit plaza. Your floating weapons track their own targets. Cut across a charge, pull a crowd into a gravity well, then turn back through the batteries the last volley left behind. Spend them at the stalls before the next bell.

The cover is AI-generated key art. The footage and screenshots below come from the game. The boss image comes from an accelerated replay. **Flashing lights and rapid motion** appear in combat.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/media/fire.webp">
  <img src="docs/media/volley.webp" width="100%" alt="Six weapons track different enemies as the panda weaves around incoming shots">
</picture>

*Wave 13 · Six automatic weapons in the lunar plaza.* &nbsp; [1080p60 with sound](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v1.0.0/Voidfire-1.0.0-Wave13-1080p60.mp4) &nbsp; · &nbsp; [Release notes](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v1.0.0)

## First bell

Extract the entire ZIP and run **Voidfire.exe** beside **Voidfire.pck**. Use a Windows x64 PC with Direct3D 12 support and Chinese system fonts. The build is unsigned. No installer or account is needed.

<p align="center">
  <img src="docs/media/title.webp" width="49%" alt="The starter rack at the brass moon gate">
  <img src="docs/media/market.webp" width="49%" alt="Looking down on the lanterns and brass inlay from the tactical camera">
</p>

Start with the orange rotary gun for a steady push, the jade railgun for a line of pierces, or the red rocket pod for splash damage. Rockets leave a gap up close. Pick up a second weapon before the mechanical lion arrives in wave three.

| At the controls | Action |
| --- | --- |
| WASD / arrows | Move. Aiming and firing are automatic. |
| Wheel / Tab | Zoom or toggle the full arena view in battle. |
| 1–3 / click | Pick a starter or choose an upgrade. |
| Tab / Shift + Tab / Enter | Move focus forward or back, then confirm. |
| R / Ctrl + Z | Refresh stock or undo the last trade before leaving or refreshing. |
| Esc / P / Space | Pause to inspect your build, change effects or resume. |
| M / F11 | Toggle sound or fullscreen. |

## Six mounts, ten weapons

A duplicate can double your fire now or become half of a stronger gun. Combine two matching weapons of the same rank to reach the next tier. With all six mounts occupied, a matching offer can upgrade a tier II weapon for the cost of two base copies if there is no tier I match.

<p align="center">
  <img src="docs/media/choice.webp" width="49%" alt="Choosing one of three upgrades">
  <img src="docs/media/shop.webp" width="49%" alt="Previewing a transaction at a four-slot night stall">
</p>

There are twelve upgrades. Try the ice cannon with the shatter hammer, or let a mortar land just after a gravity well draws the pack together. Lock an offer to keep it for the next stop. A locked module can still get more expensive as you buy other modules.

## When the sun goes dark

Leave the red seal before it closes. Cross the gaps in the feathers. Keep one eye on the halo as the Golden Crow enters its third and final phase.

<img src="docs/media/eclipse.webp" width="100%" alt="The eclipse turns the plaza crimson as the Golden Crow opens its wings">

<details>
<summary><strong>Inside the Windows build</strong></summary>

Use the official [Godot 4.7.2 stable Windows editor and matching export templates](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable). Install the templates using the editor's Export Template Manager. Open `game/project.godot` and press F5, or run the following from the repository root in PowerShell 7. Set `GODOT_BIN` to the console executable.

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe'
./tools/build_windows.ps1
./tools/test_windows.ps1
```

The build writes `build/Voidfire-1.0.0-Windows-x64.zip` with the player guide, license and engine notices. Use fresh output folders for subsequent runs. Both scripts accept `-OutputDir`. Pass the new ZIP to the tests with `-Archive`.

The tests exercise the game rules, input, all three starts and an accelerated run from the extracted Windows executable. [Windows CI](.github/workflows/windows.yml) builds from source. [Capture and measurement notes](docs/phase-d/REPRODUCE.md) describe the performance tests and how the footage was captured.

</details>

<details>
<summary><strong>Art, evidence and rights</strong></summary>

The 27-second clip uses Godot MovieWriter, the Windows release pack and an automated player. It simulates waves 1–12 before drawing wave 13 with Microsoft’s CPU renderer in Forward+. The video runs at 60 frames per simulated second. It shows gameplay and does not measure hardware performance. See the [art studies and asset sources](docs/phase-d/ART.md), [balance trials](docs/phase-d/balance) and [frame-time data](docs/phase-d/release).

Settings live in `%APPDATA%\Voidfire\preferences.cfg`. A run ends when you quit. No save file is required.

© 2026 seiya058904. [All rights reserved](LICENSE). The Windows release is available for personal, non-commercial play. The public source is available for inspection. Third-party components retain their own licenses.

</details>
