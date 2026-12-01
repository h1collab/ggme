# Backrooms: Exit Protocol | Nintendo Switch 移植预览

目标：第一代 Nintendo Switch，保留原版关卡、存档规则和本地成就。当前交付是公开 Godot 工程的移植分支和 PC 手柄预览配置，并不是 Nintendo Switch 安装包。

## 操作

| Nintendo 按键 | 操作 |
| --- | --- |
| 左摇杆 / 右摇杆 | 移动 / 观察 |
| 方向键 | 菜单选项 |
| A（右侧）/ B（下方） | 确认、互动 / 返回 |
| X / Y | 打开地图 / 手电筒 |
| L / + | 冲刺 / 暂停 |
| 地图：左摇杆、L/R、按下右摇杆 | 平移、缩小/放大、回到角色 |

普通 PC 手柄按**物理位置**映射。在 Xbox 布局上，右侧 B 对应 Nintendo A，下方 A 对应 Nintendo B，上方 Y 对应 Nintendo X，左侧 X 对应 Nintendo Y。游戏保持最后选中的手柄，断开时暂停，重新连接后按确认恢复。

## 在电脑上试

用 GitHub 的这个分支，在项目目录安装 Python Pillow，再运行：

```sh
python3 tools/fetch_backrooms_94_assets.py
godot --headless --import
XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 -- --switch-preview
```

Godot 版本为 4.7.2。Linux 示例使用临时用户数据目录，不会碰原本的 PC 存档；在其他系统上测试前，请备份或使用独立测试用户。该分支无 `switch_port` 特性或 `--switch-preview` 参数时继续使用原有输入。地图、读档、成就走原有流程，不接入 Google Play 的原生功能。

如果已经下载了 `backrooms-switch-preview.pck`，则无需获取源贴图；在电脑上将 Godot 4.7.2 命令行程序与 PCK 放在可访问的位置，然后启动：

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --main-pack backrooms-switch-preview.pck --resolution 1280x720
```

这个 PCK 不含编辑器或可执行文件，也不能装在 Switch 上。Windows 可用同版本 Godot 的 Console 程序执行 `--main-pack backrooms-switch-preview.pck --resolution 1280x720`，请使用独立测试用户或先备份桌面存档。

## 交给有 Nintendo 授权的移植负责人

1. 在 [Nintendo Developer Portal](https://developer.nintendo.com/web/development/register) 获得第一代 Nintendo Switch 开发授权后，使用匹配该项目 Godot 版本的授权移植和导出工具（例如 [W4 Consoles](https://www.w4games.com/w4consoles)）。若工具链版本不同，先迁移并复测。
2. 在私有导出配置中添加 `switch_port` 自定义特性，按许可方要求设置渲染、文件系统、用户及控制器支持。不要将 SDK、模板、开发包或签名材料提交到公开仓库。PC 预览预设仅用于桌面，不用于 Switch 打包。
3. 在原版 Switch 开发机上测掌机 / 底座 720p、1080p 输出：当前渲染配置的目标是约 720p 的 3D 预算、30 FPS 上限，同时让界面以输出分辨率显示；这些是配置，不是真机性能实测。
4. 实机必测：双 Joy-Con / Pro Controller 映射与重连，HOME/睡眠恢复，退出存档与恢复，手柄断开停在暂停页，电视安全边距，各关卡（特别是 Level !、94、C-324）帧率/内存、关卡切换、地图与字幕、离线成就和平台要求。真机打包和认证未进行。

自动化测试：在全新的用户数据目录运行 `godot --headless --script res://tools/backrooms_switch_preview_test.gd -- --switch-preview`。它向游戏注入 Godot 手柄事件，不替代真实 Joy-Con 测试。
