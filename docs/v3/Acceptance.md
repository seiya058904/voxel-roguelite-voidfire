# 3.0.0 验收与边界

[网页游玩](https://seiya058904.github.io/voxel-roguelite-voidfire/) · [发行包](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/tag/v3.0.0) · [自动构建](https://github.com/seiya058904/voxel-roguelite-voidfire/actions/workflows/windows.yml) · [线上清单](https://seiya058904.github.io/voxel-roguelite-voidfire/revision.json)

## 可玩范围

单人、简体中文。六个战场各有一条 15 波路线，14 次补给，最终首领有三阶段。只有设置会保存，刷新页面或退出游戏会结束本局。游戏含闪烁和密集运动，暂停页可关闭震动和界面动画。

## 本机结果

| 检查对象 | 结果与证据 |
| --- | --- |
| 角色、武器和敌人 | 源工程 2,164 项、Windows 实包 2,244 项模型与动画检查通过，六位首领进入谢幕时落败动作的时间、位置和角度连续。见[模型与动作](Actors.md)。 |
| 战斗与平衡 | 六地各三种开局全部通关，逐波对比的 252 条非终战记录一致。34 把武器都能及时转向护卫，12 项反击结算通过。进程内混音复测 487,424 帧，密集段峰值 −3.22 dBFS，无掉样或削波。见[终战复验](Combat.md)和[逐局末波数据](guardians.csv)。 |
| 导出资源 | 两平台各检查 86 个烘焙资源与 128 张图标。Web 实包核对 954 个源代码字符和 214 个音频资源。Windows 核对备用字体与授权文件。 |
| 键鼠和触控 | 输入脚本通过 370 项，含完整战役、胜负和重试。触点测试覆盖 224 个位置，三套字体排版与 128 项图鉴预览通过。见[界面检查](Interface.md)。 |
| Windows x64 | 四组测试通过。三种开局模拟 3/3 通关。解压后以无窗口方式启动发行程序，15 波、14 家商店、六枪、首领 0 → 1 → 2 阶段全部完成，剩余生命 12，击破 4,966。 |
| 桌面 Web | Chrome 159、Chromium 151 和 Firefox 159 验证按键进战、声音、全景、暂停与设置。Web Audio 取样峰值约 0.189、0.353、0.085，静音后均为 0。Firefox 还验证了不使用着色器目录的路径。Chromium 151 实测进入全屏、退出和六地切换。Chrome 159 在有用户点击激活的情况下仍返回 `not granted`，页面显示备用提示，未绕过浏览器限制。未找到可供测试的 Edge。 |
| 横屏 Web | 本机 Chrome 159，触摸模拟，像素倍率 2。检查 667 × 375、740 × 360、844 × 390、915 × 412、1024 × 768 和 390 × 844 的画布边界，实际双指事件、触点取消、旋转暂停、设置恢复、阻塞及坏档保护均通过。 |
| 完整 Web 战役 | 横屏导出包回放完成 15 波、14 次补给和三阶段首领，剩余生命 12，击破 4,966。独立触控场景通过 303 次接触，27,650 步后通关，经过 14 次补给和 13 次升级，剩余生命 9，击破 4,793。 |
| 运行与内存 | 同一进程 16 局连过，224 次补给，505,124 个逻辑步，全程采样 639 次，工作集峰值 293.85 MiB，采样序列等分四段的中位数分别为 276.85、281.88、283.34、283.48 MiB。进程私有内存峰值 262.59 MiB。仅覆盖加速回放约 172 秒，不能排除更长运行中的泄漏。见[性能对照和原始记录](Performance.md)。 |
| 画面 | [固定机位对照](Art.md)来自同一台电脑的 Chrome，特写另行摆位。图中显示的均为实时渲染结果。 |

### 可复验入口

按 [README](../../README.md#build-and-verify) 构建并运行四组 Windows 检查。其余本机复验从仓库根目录启动。需要 Python、Playwright、Chrome、Chromium 和 Playwright 对应的 Firefox。使用已有的 Playwright 浏览器时，可将 `PLAYWRIGHT_CHROMIUM` 和 `PLAYWRIGHT_FIREFOX` 设为对应的可执行文件路径。测试使用一次性浏览器配置，脚本默认无窗口运行。需要人工检查全屏、焦点或 GPU 显示路径时，可针对单次命令显式启用可见窗口。无法取得并行编译目录的分支用 `--no-catalogue` 禁用测试页的解压接口。

```powershell
./tools/v21/endurance.ps1 -Label V3Long16 -Rounds 16 -Binary build/3.0.0/Voidfire.exe
& $env:GODOT_BIN --headless --main-pack "$PWD/build/3.0.0/Voidfire.pck" --script "$PWD/tools/v3/actors.gd" -- --baked
py tools/v3/desktop.py build/web --tour
py tools/v3/desktop.py build/web --browser chromium
py tools/v3/desktop.py build/web --browser firefox --no-catalogue
py tools/v3/mobile.py build/web
py tools/v3/replay.py build/web web-campaign campaign
```

[键鼠脚本](../../tools/v3/desktop.py)打开正式网页，用按键开始战斗、移动、控制声音、切换全景和暂停。音量取浏览器 Web Audio 输出节点前的采样峰值，范围通常为 0 到 1。没有录制系统、麦克风或测试扬声器。[触控脚本](../../tools/v3/mobile.py)在 Chrome 模拟触屏，检查双指、取消、旋转、重新载入、失焦、受限存储和损坏记录。本机最终记录中切换标签页触发了原生失焦。自动化有时会让两个页面同时持有焦点，脚本允许改用跨文档焦点切换并记录事件来源。未观察到自然的页面隐藏事件，另行合成该事件测试监听器。没有测试手机系统冻结或回收标签页。

两种通关测试独立进行。[导出包](../../tools/v3/replay.py)通过本机入口页传入回放参数，使用原包的自动驾驶，按五倍速度加速。[触控路径](../../tools/v3/ux.gd)在单独测试场景以 20 Hz 提供移动方向，菜单、升级和补给全部通过游戏内触点事件选择。两种都不代表真人手动通关。实体手机、iOS Safari、持续发热和弱网质量未验。

## Windows 图形边界

这台 RX 7900 XT 机器有[历史图形超时记录](../phase-d/release/graphics.txt)，上版 Windows 硬件测试还出现过 [0x887A0005](../v21/Performance.md)。本轮未在原生硬件路径继续压测。核对 2.1.1 基线时，用 Microsoft Basic Render Driver 软件绘制六地，日志到达 `Captured districts 6`，随后超过 90 秒未正常退出。已停止该测试进程，未再运行原生图形测试。这次没有观察到新的设备丢失提示，退出停滞的原因未确定。未改系统、驱动或其设置。

Windows 3.0.0 的打包、启动、回放、逻辑和工作集检查均在无窗口模式完成。Web 测试使用独立的浏览器图形路径。两者都不能推断 Windows 原生 Direct3D 12 的画面、帧率或稳定性。建议在独立的受支持电脑上再做一轮完整的原生游玩验收。如出现设备丢失或桌面中断，请立即停止。
