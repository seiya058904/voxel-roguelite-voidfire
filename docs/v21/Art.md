# 从参考到战场

十种初代普通敌人的造型与受力拆解见[实拍和结构对照](Foes.md)。本次延续原版的铜边、釉面和暖色实心体素，缩小画面看移动方向和落点，拉近镜头看活动件。没有把生成图作为运行画面。

## 用什么判断

- 项目早期的本地照明和预警参考图（K-lighting、K-alert）提供了暖色主体和红色危险边界的对照。结合[齐射参考](../phase-d/concepts/volley.png)，把枪口高亮留在开火轴上，密集弹幕中保留脚下定位和落点。更多概念图的来源见[原版研究记录](../v2/美术与研究.md)。
- 参考 Riot 美术团队在 [Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) 中对轮廓、视觉层级和战斗噪声的讨论，以及 [Visual Effects](https://www.riotgames.com/en/artedu/visual-effects) 对形状、色彩和时间变化的教学。只借鉴判读方法，模型、运动和着色由项目实现。
- [Godot 的管线编译说明](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)用于区分资源加载和绘制时编译。地图切换记录从发出输入到绘制回调，背景预编译和首次进入的时间分开观察。

## 实机取景

| 取景 | 观察点 |
| --- | --- |
| [夜市](media/title.webp) · [图鉴](media/mouse.webp) | 透视主角、机械鼠的黄铜发条、角色与建筑的分离 |
| [铸城](media/salvo.webp) · [赤炉烛龙](media/forge.webp) | 六架齐射，暖色火星与地面警示同时出现 |
| [青莲泽](media/plumes.webp) · [极光冰港](media/whale.webp) | 同一镜头里区分花瓣弹、环境发光和冰面反射 |
| [云樱环线](media/train.webp) · [星渊之眼](media/totality.webp) | 留意横穿的车道，以及日蚀时角色脚下的定位标记 |

上表画面从 Windows 发行资源包的演示剪辑中直接保存。另在实机场景停帧检查[全景青莲泽](media/lotus-wide.webp)和[爆竹残焰](media/pod11.webp)。取景脚本自动操作，剪去等待、商店间隔与部分波次。逐帧读回会改变实际耗时，帧时间另见[性能报告](Performance.md)。
