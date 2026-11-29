# NEON HARBOR: AFTERSHIFT

一款 Godot 4.7.2 第三人称 3D 开放街区驾驶游戏。午夜过后，开着青色跑车穿过旧城、中央公园和集装箱码头；你可以只兜风，也可以跑完三条限时路线并刷新纪录。

## 开玩

在 Godot 4.7.2 导入仓库根目录的 `project.godot`，按 **F5** 进入游戏。进入时已经坐在车里：按 **E** 接第一单，跟随青色光环和右上角小地图。任务开始会把车送回起点。

| PC | 操作 |
| --- | --- |
| WASD / 方向键 | 驾驶，或下车后步行 |
| Space / Shift | 手刹漂移 / 氮气；下车时 Shift 跑步 |
| E / F | 接单或靠近车时上车 / 停车后上下车 |
| V | 切换近景和远景追车镜头 |
| Tab 或 Esc / R / M | 暂停地图 / 重开当前任务 / 静音 |

Android 横屏提供触控按钮：**JOB** 接单、**CAR** 上下车、**MAP** 暂停并打开地图、**CAM** 切换镜头；方向、加速、刹车、漂移和氮气可以多指同时按。电脑版可加 `-- --touch` 检查触控界面。

三条任务依次解锁、循环可重玩。剩余时间和漂移带来额外奖励；积分和各路线的最佳时间保存在本机。建议在路口之前减速，出弯再用氮气。城市、材质、游戏图标及声音为这个项目制作。玩家跑车、街灯和港口集装箱来自 Sketchfab，见 [模型署名](harbor/SKETCHFAB_CREDITS.md)；没有使用 GTA 素材。

## 运行和测试

```bash
godot --path .                         # 启动游戏
xdg_data="$(mktemp -d)"                # 用独立目录测试，不覆盖真实纪录
XDG_DATA_HOME="$xdg_data" godot --headless --path . --script harbor/smoke.gd
```

Godot **Mobile** 渲染器是默认选项；不支持 Vulkan 的电脑可用兼容性模式启动，部分光效会降级：

```bash
godot --path . --rendering-method gl_compatibility
```

### Android

本分支的 GitHub Actions 只在下载步骤读取已有的仓库 Secret `SKETCHFAB_TOKEN`（也支持 `SKETCHFAB_OAUTH_ACCESS_TOKEN`）。CI 从 Sketchfab 官方 API 获取九件授权模型，检查它们确实出现在场景中，然后生成截图及 APK。成功后在该次运行的 **Artifacts** 中下载。游戏本身不联网、不含密钥。只想在本地运行时不用下载模型，会显示原先的程序化占位模型。

安装与 Godot 版本匹配的 Android 导出模板及 Android SDK、Java 17 后，用本分支的 Android 预设导出：

```bash
mkdir -p build
godot --headless --path . --import
godot --headless --path . --export-debug Android build/neon-harbor-aftershift.apk
```

原《逃离黑松疗养院》代码仍在 `scripts/`，原场景改存为 `legacy_black_pine.tscn`。旧版游戏和旧 APK 工作流没有被替换或删除。

Android 的 Districts 使用独立测试包名，可以和之前的版本并排安装；旧版本记录不会被覆盖，也不会自动转移。

街区商铺使用 [原创招牌贴图](harbor/signs)，贴在带边框和固定件的 3D 牌面上。

街景窗户贴图、路牌和金属材质见 [素材来源](harbor/streetscape/SOURCES.md)。红绿灯使用另一个 Sketchfab 模型，测试会检查实际加载。

树林使用两套 Sketchfab 树种和分区实例渲染，天空是 Poly Haven 的实拍黄昏全景。导入前先运行 `python tools/fetch_neon_environment.py`，详见[环境素材](harbor/environment/SOURCES.md)。


### 步行和画质

停下后按 **F**（手机点 **CAR**）下车。步行、冲刺与停止分别使用 Walk、Run 和 Idle 动画；附近车流是两款独立的 Sketchfab 车型。远车仍保持路线和位置，但不会绘制。

按 **P**（手机点 **GFX**）切换 Performance、Native、Ultra 4K。三档均按实际屏幕像素渲染，不用动态降分辨率或 TAA。Performance 减少阴影和远景；PC 的 Ultra 4K 在显示器可输出 3840×2160 时进入全屏。低于 4K 的屏幕不会变成 4K。真机帧率取决于设备。


### 城区地图

按 **Tab** 或 **Esc**，或在 Android 点 **MAP**，打开 City Atlas。暂停不会丢失任务进度。自由探索时点击地图可添加一个路点，导航沿街道走；进行任务时保留任务路线。暂停界面的 Contracts 显示计时与纪录，Settings 可以改画质、镜头和声音。放弃任务要在地图右侧单独按 Abandon Contract。
