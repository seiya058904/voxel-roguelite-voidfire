# 月相回响 · 实机对照

左侧是 [2.1.1-web.2](https://github.com/seiya058904/voxel-roguelite-voidfire/tree/d067557953094371b6ae83fa00da6f4894344986)，右侧是 3.0.0。点图可放大。两侧都在本机 Chrome 的 WebGL 2 画布中取景。图片直接来自游戏，未对单张图片补画、调色或放大角色。

| 2.1.1-web.2 | 3.0.0 |
| --- | --- |
| ![旧版夜市首页](media/old-moon-title.webp) | ![新版夜市首页](media/moon-title.webp) |
| ![旧版月面夜市](media/old-moon-play.webp) | ![新版月面夜市](media/moon-play.webp) |
| ![旧版赤霄铸城](media/old-forge-edge.webp) | ![新版赤霄铸城](media/forge-edge.webp) |
| ![旧版青莲泽](media/old-lotus-edge.webp) | ![新版青莲泽](media/lotus-edge.webp) |
| ![旧版极光冰港](media/old-polar-play.webp) | ![新版极光冰港](media/polar-play.webp) |
| ![旧版云樱环线](media/old-rail-play.webp) | ![新版云樱环线](media/rail-play.webp) |
| ![旧版星渊之眼](media/old-rift-play.webp) | ![新版星渊之眼](media/rift-play.webp) |

## 从四轮参考到画面

1. **熊猫与火力**。从上版首页、铸城战斗和补给站截图生成角色与材质稿，对比黄铜炮口、红绸、漆甲和寒焰的轮廓。手机预览中六个炮口糊成了一块金色圆盘，于是加深炮膛，把亮色留给击发。对照第二次取景，把飘过熊猫眼睛的前景花瓣移到了角色与月门之间。详见[角色网格与动作](Actors.md)。
2. **六境**。第二张参考稿把六个战场按相同视角排在一起。将各地的机械装置布置在场外，地面只保留能帮助定位的低对比细节。夜市的月相嵌条呼应水下星仪，金铃挂在下垂的缆线上。铸城的热量从炉箅后面透出，莲泽水车旁有苔痕，冰港的冰面下有气泡。环线的玻璃边反射列车灯光，星渊的星盘和悬台有不同的转动节奏。没有给地面花纹添加碰撞或伤害。
3. **横屏**。第三张稿直接取材于本机 844 × 390 的首页、战斗和暂停截图。把计时、波次、电池和暂停集中在顶部。倍率按真实镜头计算，电池保留深色轮廓，敌弹尖端显示方向。去掉原先挡住主角脚部的右下角按钮，保留双手的走位空间。详见[触控与构筑](Interface.md)。
4. **加载页**。第四张稿尝试月门居中和左右分栏两种构图。桌面由月门托住题字，横屏小窗让齿轮与题字并列，留出真实加载进度和第一条操作提示。题字取自游戏内贴图的一层缩略图，月相仪由矢量线条和色块绘制。

![横屏浏览器加载页](media/loading.png)

四轮 AI 参考稿只用于探索构图、用色和尺寸。仓库保留能复拍的游戏画面。上方的[角色](media/moon-title.webp)、[横屏](media/landscape.png)和下方特写都由游戏的模型、材质、灯光和界面绘制。

![金乌的羽弹与贯轨光束](media/counter.webp)

金乌的红色弹头在自己的羽翼、青色光束和水下亮部上都要可辨。预警面积与实际伤害范围的关系见[战斗说明](Combat.md)。设计时对照了 [Riot 的技能辨识度复盘](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/)、[Valve 的轮廓与材质研究](https://steamcdn-a.akamaihd.net/apps/valve/2007/NPAR07_IllustrativeRenderingInTeamFortress2.pdf)和 [Godot 的批量绘制实例](https://github.com/godotengine/godot-docs/blob/master/tutorials/performance/using_multimesh.rst)。开阔俯视场地很少有完全遮住一整片敌人的墙体，审视 [Godot 的遮挡与细节层次示例](https://github.com/godotengine/godot-demo-projects/blob/master/3d/occlusion_culling_mesh_lod/README.md)后，主要优化几何复用、逐帧更新和无用提交，保留实际战斗距离内的机械细节。

## 取景方法

[脚本](../../tools/v3/stills.gd)固定种子、场景钟和方向输入。各场战斗推进 268 个 60 Hz 逻辑步，铸城和莲泽把镜头移到北侧近景，对应文件名的 `edge`。其余战斗使用默认镜头。标题和结算的演出时钟、独立粒子、浏览器的插值及材质时间可能仍有微小差异。首领特写取自[单独摆位](../../tools/v3/combat_stills.gd)，角色和攻击均由正式战斗逻辑构造，镜头更近并隐藏界面。图鉴、商店和升级页采用[固定库存和触控输入](../../tools/v3/ux.gd)。

先按[构建说明](../Web.md)准备两个本机站点。使用 Python 3.12、Playwright、Chrome、Git 及与构建一致的 Godot。只在本机拦截入口参数和测试包，不给发布页面增加测试接口。旧版放在空的取景目录中运行，新版使用当前工程重新构建取景包。

```powershell
py tools/v3/capture.py build/baseline300 stills output/playwright/v3/before --prepare --base d067557 --all --edge
py tools/v3/capture.py build/web-preview3 stills output/playwright/v3/after --prepare --all --edge
py tools/v3/capture.py build/web-preview3 combat_stills output/playwright/v3/fx
py tools/v3/capture.py build/web-preview3 combat_stills output/playwright/v3/fx --shield
py tools/v3/capture.py build/web-preview3 ux output/playwright/v3/ui --touch-shots --campaign
```

为避免混用新旧文件，换版本时使用空的 `output/v3-temp/photo`。取景需要暂停、读回和压缩画面，[性能对照](Performance.md)单独运行。
