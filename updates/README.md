# 安卓抢先体验更新提示

编辑 [android-early-access.json](https://github.com/h1collab/ggme/edit/backrooms-android-update-check/updates/android-early-access.json)。只有当新版已能通过 Google Play **抢先体验**下载时，才修改：

- **versionCode**：Play Console 中的整数，例如版本 1.10.4 对应 58。
- **versionName**：玩家看到的版本号，例如 `1.10.4`。
- **notes**：玩家看到的更新说明，最多 1200 字符，支持 `\n` 换行，纯文本。

`schema`、`channel` 和 `package` 不要改。JSON 不包含下载地址、签名密钥或玩家数据；按钮固定打开本游戏的 Google Play 页面。没有新版或网络异常时不妨碍游玩。返回前台或启动时读取，在线前台每 30 秒尝试刷新。GitHub CDN 更新和网络可导致延迟；关闭应用时不收推送。玩家在菜单可读正文，在游戏中只显示短提示，不打断剧情或操作。点击 Later 本次运行不再提示相同版本。

初始文件仍列出已发布的 1.10.3（57）。此分支准备的是下一个版本的功能，不会让已经安装的 1.10.3 新增更新检查。把此改动集成到即将发布的 Android 构建后，必须实机测试首次打开、后台返回、弱网、同版本和更高版本。之后才修改 JSON 指向新上线的版本。Android 的 `export_presets.cfg` 版本字段须与 `project.godot` 一致；测试会检查这点。

此更新检查只发出对 GitHub 固定公开文件的 HTTPS 请求，不传玩家账号、存档或设备标识；网络提供方仍可处理正常的连接元数据。发布者应在新版发布前核对隐私政策及 Google Play 数据安全申报。

## 打包前检查

此分支不是已上线的 1.10.3 源码快照。更新功能旁的 Play Games 桥接已补回前台校验、逐条同步、重试退避及成就菜单状态。发布候选包仍需配置同一个 Play Games 项目和全部十个成就 ID，并通过从 Google Play 安装的 Android 16 覆盖更新验证：保留原进度、能打开官方成就列表、第一次解锁新成就时能同步，以及更新提示按预期出现。不要把未验证的候选包上传到正式抢先体验轨道。
