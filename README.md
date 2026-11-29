# LAST FERRY: 03:17 / 末班渡轮：03:17

横屏第一人称恐怖解谜。末班船已经开走，但候船厅的钟永远停在 03:17。去货运室、售票厅和泵房找录音，用控制室的收音机拼出信号，再前往四号码头。值夜人会追踪灯光和脚步；躲进壁龛比跑得快更可靠。

- Android：左侧拖动移动，右侧滑动观察；用 USE、LIGHT、CROUCH 和 PAUSE 操作。
- PC：WASD 移动、鼠标观察、E 交互、F 手电筒、C 蹲下、Shift 跑步、Esc 暂停。暂停菜单可以查看已拾取录音。
- 被抓会回到候船厅，录音不会丢失。找到三段录音并重建广播后才能输入闸机密码。
- 此分支的入口和 APK 都是恐怖版；赛车项目保留在 `neon-harbor-aftershift`。APK 包名独立，不会覆盖旧游戏。

GitHub Actions 使用仓库现有 Sketchfab Secret 仅在构建时下载模型；游戏离线运行。素材作者见 [Credits](ferry/CREDITS.md)。本地编辑器可运行不含外部模型的预览，正式流水线要求全部模型都加载成功。

本地若要使用正式墙地材质，先运行 `python3 tools/fetch_ferry_photomaps.py`，再打开 Godot。正式包强制验证墙地各自的原生 2K 色彩与法线图、1K 粗糙度图。
