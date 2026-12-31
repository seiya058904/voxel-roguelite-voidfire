# 体素肉鸽：虚空火力 · V2.1.0

[Windows x64](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.1.0/Voidfire-2.1.0-Windows-x64.zip) · [综合演示 1080p60](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.1.0/Voidfire-2.1.0-Showcase-1080p60.mp4) · [中文游玩说明](../试玩说明.txt) · [校验清单](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.1.0/SHA256.txt)

![出发前的月面夜市](media/title.webp)

## 本次变化

- 改进战场首次进入和资源回收。青莲泽的光泽、微风、花叶开合与游鱼保留独立运动。连换多个地区时只保留最近两个外地场景。
- 发条鼠、冲锋饭团、墨雨伞等十种初代普通敌人更新了造型、活动件和受击表现。急转时熊猫的支撑脚会跟随重心，枪口反向转动更连贯。
- 夜市外五地各有普通和强袭战斗音乐，六地环境声不同。敌人材质、爆炸来源和左右方位参与混音，危险提示享有优先级。
- 爆竹飞弹第一架追远，后续同款兼顾近防。调整满架付费刷新、末站收益和售枪联动提示。各地大编队与终战护卫强化地区差异。
- 保留原来的熊猫主角、34 把武器、48 项强化、六地战役和每局 15 波。图鉴可拖动旋转，双击或按 Home 复位。

## 安装与兼容

将压缩包完整解压到独立目录，保留同目录的 `Voidfire.exe` 和 `Voidfire.pck`，运行前者。64 位 Windows，Direct3D 12，键鼠操作，需支持简体中文的系统字体。程序未签名。原有偏好设置自动沿用，退出后不保存本局进度。快速闪烁和镜头震动可能造成不适，震动可在暂停菜单关闭。

| 文件 | SHA-256 |
| --- | --- |
| Voidfire-2.1.0-Windows-x64.zip | `94356b5575016137a09cca5b8edcafededd34114efd97c00d9b556dcf013a39a` |
| Voidfire-2.1.0-Showcase-1080p60.mp4 | `a2ec2dffee94b76399fbf90452aa48a822abeeb8d00951bfbf8c49bbaf00c2d1` |
| Voidfire-2.1.0-Guide-zh-CN.txt | `2193759d217f8f2ab7ad6328763b159f62c73956d15bc73fdfba248f50c26ede` |

## 实机演示

[影片](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v2.1.0/Voidfire-2.1.0-Showcase-1080p60.mp4)共 73.9 秒，1920 × 1080、60 帧、4,434 帧，H.264 与 44.1 kHz 双声道 AAC。使用发行资源包、游戏内音乐和效果声，脚本代操作，按同一份[镜头记录](traces/edit.csv)分别取得音频与逐帧画面，最后编码。六地来自不同局，跳过部分波次，枪架和交易按正常规则取得。录制速度不参与性能比较。

| 片段 | 内容 |
| --- | --- |
| 00:00–00:15 | [选区](media/atlas.webp)、夜市开局、升级、[购物](media/shop.webp)及[合成](media/combine.webp) |
| 00:15–00:20 | [金翎铳](media/fan.webp)与[发条鼠](media/mouse.webp) |
| 00:20–00:34 | [六枪齐射](media/salvo.webp)、云樱环线与极光冰港 |
| 00:34–00:48 | [金乌](media/crow.webp)、[青翎莲君](media/plumes.webp)与[赤炉烛龙](media/forge.webp) |
| 00:48–01:14 | [鲸王](media/whale.webp)、[站长](media/train.webp)、[蚀星天犬](media/totality.webp)与[结算](media/clear.webp) |

## 实测边界

[性能报告](Performance.md)保留首次加载的长帧、冷启动和多次切图的得失。[平衡报告](Balance.md)列出了空刷改善和三阶枪数量下降。自动战役不能预测真人胜率，混音采集没有测量扬声器到屏幕的物理延迟。本机新版完整战役在约 99 秒时遇到 D3D12 错误 `0x887A0005`，保护机制已中止测试。整局实机回归未完成，未确定原因。如遇显示异常，请停止运行。

[逐项验收和旧问题](Acceptance.md) · [美术与研究](Art.md) · [声音](Sound.md) · [构建与运行](../../README.md) · [原版记录](../v2/RELEASE.md)

本游戏及源文件的使用范围见 [LICENSE](../../LICENSE)。Windows 压缩包内含 Godot 及第三方声明。
