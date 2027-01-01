# 体素肉鸽：虚空火力 3.0.0 · 月相回响

[浏览器直接开战](https://seiya058904.github.io/voxel-roguelite-voidfire/) · [Windows x64](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.0/Voidfire-3.0.0-Windows-x64.zip) · [中文说明](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.0/Voidfire-3.0.0-Guide-zh-CN.txt) · [SHA-256](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.0/SHA256.txt)

选择一座战场，带着熊猫机修员守住 15 波。武器会自动瞄准开火。绿色电池既能让你升级，也能在波间补给站换来新武器。

## 这版先试什么

- **在夜市转个弯。** 看双层红巾和铃铛如何跟上脚步。走过玻璃水道可以看到下方的机械鱼与星仪。六座战场各自有新的动态细节。
- **给六个枪位配一套联动。** 图鉴可在武器和强化之间跳转。商店能预览交易结果，换掉一把关键武器前先看看哪些强化会暂停。
- **看准红色弹头。** 尖端指示飞行方向，地面预警保留安全空隙。34 把武器分用六组命中形状与音色，冰冻、点燃和电弧各有反馈。
- **留意首领的金盾。** 换阶段时，武器会转向附近的护卫。需要挡弹或收集电池时，相关装备仍会工作。修复了反击击败首领后同一步仍可能阵亡的问题。
- **横屏双指操作。** 在空白处按住拖动，另一根手指点放大镜或暂停。旋转与失焦会暂停战斗，点继续即可回到原处。

## 安装和兼容性

浏览器版需要 WebGL 2 和 WebAssembly。首次加载会下载资源并编译着色器。存储受限时，设置只在当前页面有效。刷新或退出会结束本局。移动端验收使用本机浏览器模拟横屏和触摸，未测试实体手机。

快速进战时仍可能短暂停顿。五倍速自动回放的最长帧约两秒，详见下方性能数据。若浏览器拒绝游戏的全屏请求，可用浏览器自身的全屏功能。

Windows 包未签名。完整解压后，双击与 `Voidfire.pck` 同目录的 `Voidfire.exe`。本作含密集闪光和快速运动，暂停菜单可关闭镜头震动。

**显卡提示**　RX 7900 XT 搭配驱动 31.0.24033.1003 在历史 Windows 测试中出现过图形超时，原因仍未确认。请先保存其他工作，出现设备丢失或桌面中断时停止游玩。本轮原生 Windows 新版核验使用无窗口模式。实机画面对照来自本机 Web 版。

[六地前后对照](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.0/docs/v3/Art.md) · [战斗与平衡](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.0/docs/v3/Combat.md) · [性能数据](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.0/docs/v3/Performance.md) · [验收范围](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.0/docs/v3/Acceptance.md)
