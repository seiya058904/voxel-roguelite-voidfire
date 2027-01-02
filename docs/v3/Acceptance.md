# 3.0.1 验收与边界

[网页游玩](https://seiya058904.github.io/voxel-roguelite-voidfire/) · [发行包](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v3.0.1) · [自动构建](https://github.com/seiya058904/voxel-roguelite-voidfire/actions/workflows/windows.yml) · [线上清单](https://seiya058904.github.io/voxel-roguelite-voidfire/revision.json)

## 可玩范围

单人、简体中文。六个战场各有一条 15 波路线，14 次补给，最终首领有三阶段。只有设置会保存，刷新页面或退出游戏会结束本局。游戏含闪烁和密集运动，暂停页可关闭震动和界面动画。

## 本机结果（3.0.1）

| 检查对象 | 结果与证据 |
| --- | --- |
| 角色、武器和敌人 | 源工程与 Windows 实包 `actors.gd --baked` 2,244 项模型与动画检查 0 失败，六位首领落败动作连续。见[模型与动作](Actors.md)。 |
| 战斗与平衡 | 全部四组 Windows CI 测试（含 11.4 万+ 战斗/武器/六境/首领/耦合断言、新增的网格越界/盾牌消耗/MultiMesh 边界/描边生命周期/`Advice.escape` 回归测试）100% 通过。 |
| 导出资源 | 两平台各检查 86 个烘焙资源与 128 张逐像素无损 WebP 头像。Web 实包核对 955 个源代码字符和 214 个音频资源；PCK 体积从 57.33 MiB 降至 51.47 MiB（-10.23%）。 |
| 键鼠和触控 | 输入脚本通过 370 项，含完整战役、胜负和重试。触点测试覆盖 224 个位置，三套字体排版与 128 项图鉴预览通过。见[界面检查](Interface.md)。 |
| Windows x64 | 四组测试通过。三种开局模拟 3/3 通关。解压后以无窗口方式启动发行程序，15 波、14 家商店、六枪、首领 0 → 1 → 2 阶段全部完成，剩余生命 12，击破 4,966（31,724 步与 3.0.0 逐位一致）。`crowd=120` 交错中位数 `engine_ms` 提速 33.3%。 |
| 桌面 Web | Chrome 159（含 `--tour` 六境切换、图鉴、全屏切换成功）、Chromium 161（`missed=0`）和 Firefox 159（默认及 `--no-catalogue` 路径）全部零报错通过。Web Audio 峰值 0.200 / 0.214 / 0.045 / 0.060，静音后均为 0。Chrome 冷首战 `missed=0 / slowCalls=0`，Firefox 活跃首战最差帧从 937–2,128 ms 降至 12.5–15.6 ms。 |
| 横屏 Web | 本机 Chrome 159，触摸模拟，像素倍率 2。`mobile.py` 全部边界、双指、触点取消、旋转暂停、标签失焦恢复、设置恢复、阻塞及坏档保护均零报错通过。 |
| 完整 Web 战役 | 横屏导出包 5× 回放完成 15 波、14 次补给和三阶段首领，剩余生命 12，击破 4,966；纯净配对 `p100` 从 1,605.8 ms 降至 130.2 ms（-91.9%），`--trace` 全程 0 次 >25 ms 同步 WebGL 调用。 |
| 运行与内存 | 同一进程 16 局连过（`V301Long16`），224 次补给，505,124 个逻辑步，用时 117.0 秒，工作集峰值 295.35 MiB，四等分中位数 280.26、285.33、286.35、287.25 MiB（私有内存峰值 265.54 MiB），无内存泄漏，0 帧超过 16.67 ms。见[性能对照](Performance.md)。 |
| 画面 | [固定机位对照](Art.md)来自同一台电脑的 Chrome，特写另行摆位。图中显示的均为实时渲染结果。 |

### 可复验入口

按 [README](../../README.md#build-and-verify) 构建并运行四组 Windows 检查。其余本机复验从仓库根目录启动。需要 Python、Playwright、Chrome、Chromium 和 Playwright 对应的 Firefox。使用已有的 Playwright 浏览器时，可将 `PLAYWRIGHT_CHROMIUM` 和 `PLAYWRIGHT_FIREFOX` 设为对应的可执行文件路径。测试使用一次性浏览器配置，脚本默认无窗口运行。无法取得并行编译目录的分支用 `--no-catalogue` 禁用测试页的解压接口。

```powershell
./tools/v21/endurance.ps1 -Label V301Long16 -Rounds 16 -Binary build/3.0.1/Voidfire.exe
& $env:GODOT_BIN --headless --main-pack "$PWD/build/3.0.1/Voidfire.pck" --script "$PWD/tools/v3/actors.gd" -- --baked
py tools/v3/desktop.py build/web --tour
py tools/v3/desktop.py build/web --browser chromium
py tools/v3/desktop.py build/web --browser firefox --no-catalogue
py tools/v3/mobile.py build/web
py tools/v3/replay.py build/web web-campaign campaign
```

[键鼠脚本](../../tools/v3/desktop.py)打开正式网页，用按键开始战斗、移动、控制声音、切换全景和暂停。音量取浏览器 Web Audio 输出节点前的采样峰值，范围通常为 0 到 1。没有录制系统、麦克风或测试扬声器。[触控脚本](../../tools/v3/mobile.py)在 Chrome 模拟触屏，检查双指、取消、旋转、重新载入、失焦、受限存储和损坏记录。没有测试手机系统冻结或回收标签页。

两种通关测试独立进行。[导出包](../../tools/v3/replay.py)通过本机入口页传入回放参数，使用原包的自动驾驶，按五倍速度加速。[触控路径](../../tools/v3/ux.gd)在单独测试场景以 20 Hz 提供移动方向，菜单、升级和补给全部通过游戏内触点事件选择。两种都不代表真人手动通关。实体手机、iOS Safari、持续发热和弱网质量未验。

## Windows 图形边界

这台 RX 7900 XT 机器有[历史图形超时记录](../phase-d/release/graphics.txt)，上版 Windows 硬件测试还出现过 [0x887A0005](../v21/Performance.md)。本轮未在原生硬件路径继续压测。未观察到新的设备丢失提示，未改系统、驱动或其设置。

Windows 3.0.1 的打包、启动、回放、逻辑和工作集检查均在无窗口模式完成。Web 测试使用独立的浏览器图形路径。两者都不能推断 Windows 原生 Direct3D 12 的画面、帧率或稳定性。建议在独立的受支持电脑上再做一轮完整的原生游玩验收。如出现设备丢失或桌面中断，请立即停止。
