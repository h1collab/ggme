# NEON HARBOR: AFTERSHIFT

一款 Godot 4.7.2 第三人称 3D 开放街区驾驶游戏。午夜过后，开着青色跑车穿过旧城、中央公园和集装箱码头；你可以只兜风，也可以跑完三条限时路线并刷新纪录。

## 开玩

在 Godot 4.7.2 导入仓库根目录的 `project.godot`，按 **F5** 进入游戏。进入时已经坐在车里：按 **E** 接第一单，跟随青色光环和右上角小地图。任务开始会把车送回起点。

| PC | 操作 |
| --- | --- |
| WASD / 方向键 | 驾驶，或下车后步行 |
| Space / Shift | 手刹漂移 / 氮气；下车时 Shift 跑步 |
| E / F | 接单或靠近车时上车 / 停车后上下车 |
| Esc / R / M | 取消当前任务 / 重开当前任务 / 静音 |

Android 横屏提供触控按钮：**JOB** 接单、**CAR** 上下车、**ESC** 取消任务；方向、加速、刹车、漂移和氮气可以多指同时按。电脑版可加 `-- --touch` 检查触控界面。

三条任务依次解锁、循环可重玩。剩余时间和漂移带来额外奖励；积分和各路线的最佳时间保存在本机。建议在路口之前减速，出弯再用氮气。城市、车辆、材质、游戏图标及声音都是程序化生成或本项目编写的，没有使用 GTA 素材。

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

本分支的 GitHub Actions 会运行测试、生成画面预览，并尝试导出 Android APK。成功后在该次运行的 **Artifacts** 中下载。

安装与 Godot 版本匹配的 Android 导出模板及 Android SDK、Java 17 后，用本分支的 Android 预设导出：

```bash
mkdir -p build
godot --headless --path . --import
godot --headless --path . --export-debug Android build/neon-harbor-aftershift.apk
```

原《逃离黑松疗养院》代码仍在 `scripts/`，原场景改存为 `legacy_black_pine.tscn`。旧版游戏和旧 APK 工作流没有被替换或删除。
