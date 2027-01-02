# 体素肉鸽：虚空火力 3.0.1 · 月相回响性能精修

[浏览器直接开战](https://seiya058904.github.io/voxel-roguelite-voidfire/) · [Windows x64](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.1/Voidfire-3.0.1-Windows-x64.zip) · [中文说明](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.1/Voidfire-3.0.1-Guide-zh-CN.txt) · [SHA-256](https://github.com/seiya058904/voxel-roguelite-voidfire/releases/download/v3.0.1/SHA256.txt)

完整保留 3.0.0 的六座战场、34 把武器、48 项强化、46 种敌人/首领、全部美术演出、214 个音频与战役数值，专注消除 Web 冷首战长帧、提升高密实战帧率与稳定性并瘦身双端包体。

## 3.0.1 核心改进

- **Web 冷启动与首战告别卡顿。** 纳入 4 个粒子 Transform Feedback 程序并按最长编译优先（LPT）调度，移除旧的 `starters=248` 截断，Chrome 标题后卡顿由约 1.3 秒降至 35–47 毫秒，5× 完整 15 波战役最长帧由 1.6 秒降至 130 毫秒（全程 0 次 >25 ms 同步 WebGL 调用）。
- **Firefox 首战同步卡死清零。** 拆分 `discharge.gdshader` 为核心/科技/六境三组可交换加色批次，对全部无光照着色器归一化灯光宏并在加载遮罩内预热有/无点光源变体，Firefox 首战 6 秒最差帧由 937–2,128 毫秒降至 12.5–15.6 毫秒（`--no-catalogue` 路径同等受益）。
- **CPU 与几何全面提速。** `Advice.escape` 闪避建议提速 11.7×（0 偏差），平面描边顶点数降 36×，密集战斗 Chrome `crowd=120` 掉帧数减少 67%、P95 降至 13.9 ms；Windows `crowd=120` 引擎耗时提速 33.3%，16 轮连续耐久提速 32%。
- **无损包体瘦身与稳定性加固。** 128 张烘焙头像改用逐像素无损 WebP，Web PCK 缩小 5.87 MiB（-10.2%），Windows ZIP 缩小 5.83 MiB（-6.4%）；补齐分离网格越界保护、MultiMesh 容量边界与描边零泄漏回收。

## 安装和兼容性

浏览器版需要 WebGL 2 和 WebAssembly。首次加载会下载资源并编译着色器。存储受限时，设置只在当前页面有效。刷新或退出会结束本局。移动端验收使用本机浏览器模拟横屏和触摸，未测试实体手机。若浏览器拒绝游戏的全屏请求，可用浏览器自身的全屏功能。

Windows 包未签名。完整解压后，双击与 `Voidfire.pck` 同目录的 `Voidfire.exe`。本作含密集闪光和快速运动，暂停菜单可关闭镜头震动。

**显卡提示**　RX 7900 XT 搭配驱动 31.0.24033.1003 在历史 Windows 测试中出现过图形超时，原因仍未确认。请先保存其他工作，出现设备丢失或桌面中断时停止游玩。本轮原生 Windows 新版核验使用无窗口模式。实机画面对照来自本机 Web 版。

[六地前后对照](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.1/docs/v3/Art.md) · [战斗与平衡](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.1/docs/v3/Combat.md) · [性能数据](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.1/docs/v3/Performance.md) · [验收范围](https://github.com/seiya058904/voxel-roguelite-voidfire/blob/v3.0.1/docs/v3/Acceptance.md)
