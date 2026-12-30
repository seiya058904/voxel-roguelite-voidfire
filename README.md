<h1 align="center">Voxel Roguelite: Voidfire · 体素肉鸽：虚空火力</h1>
<p align="center">
  <strong>Six worlds. Fifteen waves. One panda mechanic.</strong><br>
  <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.0.0/Voidfire-2.0.0-Windows-x64.zip">Download 2.0 for Windows x64</a> &nbsp; · &nbsp;
  <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.0.0/Voidfire-2.0.0-Showcase-1080p60.mp4">Watch the gameplay reel</a> &nbsp; · &nbsp;
  <a href="docs/试玩说明.txt">中文游玩指南</a> &nbsp; · &nbsp;
  <a href="https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.0.0/SHA256.txt">SHA-256</a>
</p>

[![The 2.0 title screen, with the panda mechanic and a six-barrel cannon by the moon gate](docs/v2/media/title.png)](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v2.0.0)

**2.0.0** &nbsp; · &nbsp; Single player &nbsp; · &nbsp; Simplified Chinese &nbsp; · &nbsp; Keyboard and mouse &nbsp; · &nbsp; Godot 4.7.2

Skate across the glass canals of a lunar night market, dodge a train on a floating railway, or face the eclipse hound at the edge of the rift. Your guns aim and fire automatically. You steer, collect batteries and decide what to fit on six orbiting mounts. Every run ends with a guardian unique to the place you chose.

## Play

Extract the entire [Windows archive](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.0.0/Voidfire-2.0.0-Windows-x64.zip) and run `Voidfire.exe` next to `Voidfire.pck`. The build is unsigned. It uses Direct3D 12 and needs a system font with Simplified Chinese characters.

**Graphics advisory.** An RX 7900 XT with driver 31.0.24033.1003 previously had [device timeouts](docs/phase-d/release/graphics.txt) under both Direct3D 12 and Vulkan. A timeout can interrupt the desktop. Save other work before playing and stop if it happens. The game contains fast motion and flashes. You can turn off camera shake in the pause menu.

Select the place name on the title screen to open the atlas. The moon market is a good first stop. Pick the rotary cannon to push back close attackers, the jade railgun to pierce a line, or the firecracker pod for splash damage. With rockets, buy a close-range backup before the lion arrives in wave three.

| Controls | Action |
| --- | --- |
| WASD or arrow keys | Move |
| Wheel or Tab in combat | Zoom or toggle the wide view |
| 1–3 or click | Pick a starter or upgrade |
| Tab, Shift + Tab, Enter | Change focus and confirm |
| R, Ctrl + Z at a shop | Refresh or undo the last trade |
| Drag, double-click, Q / E in the codex | Rotate a model or reset the view |
| Esc, P or Space | Pause, inspect your build or resume |
| M, F11 | Toggle sound or fullscreen |

## Six routes through the night

![The atlas with all six destinations](docs/v2/media/atlas.webp)

| Destination | Final encounter | Watch for |
| --- | --- | --- |
| 月面夜市 · Lunar Market | 蚀日金乌 · Golden Crow | Find the gap in the feathers. |
| 赤霄铸城 · Cinder Foundry | 赤炉烛龙 · Furnace Dragon | Leave room to cross the expanding rings. |
| 青莲泽 · Lotus Marsh | 青翎莲君 · Lotus Regent | Look between the petals before the blossom opens. |
| 极光冰港 · Aurora Harbor | 巡灯鲸王 · Lantern Whale | Get clear of the crossing harpoons. |
| 云樱环线 · Blossom Line | 终点站长 · Stationmaster | Wait for the last carriage to pass. |
| 星渊之眼 · Eye of the Rift | 蚀星天犬 · Eclipse Hound | Keep moving between landings. |

<p>
  <img src="docs/v2/media/forge.webp" width="49%" alt="The Furnace Dragon in the foundry">
  <img src="docs/v2/media/plumes.webp" width="49%" alt="The Lotus Regent in the marsh">
  <img src="docs/v2/media/train.webp" width="49%" alt="The Stationmaster on the Blossom Line">
  <img src="docs/v2/media/totality.webp" width="49%" alt="The Eclipse Hound in the rift">
</p>

## Build your battery

Choose from **34 weapons and 48 upgrades**. Freeze a lane with a line of ice spines, then ignite it with dragon fire. Add a pump to a gravity well to pull batteries into reach, or send paper cranes after a pair of mechanical swallows. The five codex shelves also cover 30 common enemies, 10 elites and six guardians.

<p>
  <img src="docs/v2/media/fan.webp" width="49%" alt="Interactive third-tier weapon preview">
  <img src="docs/v2/media/shop.png" width="49%" alt="After wave one, preview the effect of buying a weapon">
</p>

A matching pair can fire side by side or fuse into one higher-tier gun. With all six mounts occupied, a matching offer can upgrade a tier II gun for the price of two base copies if there is no tier I match. A lock keeps the item for the next stop. The price of upgrades rises as you buy more.

![A six-mount fight over the glass canals](docs/v2/media/bells.png)

## Build and verify

Use PowerShell 7 and the official [Godot 4.7.2 stable Windows editor and matching export templates](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable). Open `game/project.godot` in the editor or use the console executable from the repository root.

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe'
./tools/build_windows.ps1
./tools/test_windows.ps1
```

The build creates `build/Voidfire-2.0.0-Windows-x64.zip` with the player guide, license and Godot notices. For repeat runs use fresh output directories with `-OutputDir` and pass the new ZIP to the tests with `-Archive`. [Windows CI](.github/workflows/windows.yml) tests combat, all three starts, regional encounters, the arsenal, menu input and a full accelerated replay of the extracted executable.

The [gameplay reel](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.0.0/Voidfire-2.0.0-Showcase-1080p60.mp4) cuts between automated runs using the release pack and in-game sound. The regular campaign and the timed performance runs are measured separately. See the [release notes](docs/v2/RELEASE.md), [screen comparisons](docs/v2/Comparison.md), [measurement methods and results](docs/v2/Performance.md), [acceptance notes](docs/v2/逐项验收.txt) and [art and research credits](docs/v2/美术与研究.md).

Settings live in `%APPDATA%\Voidfire\preferences.cfg`. Quitting ends the run. There is no mid-run save.

© 2026 seiya058904. [All rights reserved](LICENSE). The official Windows build is available for personal, non-commercial play. The public source is available for inspection. Third-party components retain their own licenses.
