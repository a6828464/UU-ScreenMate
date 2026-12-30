# 修改记录与来源说明

## 上游来源与署名

- **原始项目**：[AoyamaShou / UUyc-companion](https://github.com/aoyamashou/UUyc-companion)（原名「UU远程伴侣 / UUyc companion」）
- **基线版本**：`v1.1.3`，commit `f5e45dc`
- **原作者**：AoyamaShou（GitHub 账号 [@aoyamashou](https://github.com/aoyamashou)）
- **上游贡献者**：aka. Corndog・リョウ、JetsonChan（据上游 git 历史）
- **原项目许可证**：MIT，原始版权声明为 `Copyright (c) 2026 AoyamaShou`，完整文本见 [LICENSE](LICENSE)
- **衍生版维护**：[a6828464 / UU-ScreenMate](https://github.com/a6828464/UU-ScreenMate)，衍生修改 © 2026 a6828464
- **改名说明**：对外显示名改为「UU屏幕伴侣 / UU ScreenMate」，避免与已安装的旧版「UUyc companion / UU远程伴侣」混淆；本项目不是原作者官方发布。

## 相对上游 v1.1.3 的改动（当前 v1.1.6 全部包含）

### 1. 修复虚拟屏过一会儿自动消失、分辨率退回

**现象**：打开 UU远程 后点击伴侣图标，虚拟屏（如 SHUNAN-YOGA 设置的 2944×1840 HiDPI）出现；几秒后虚拟屏被移除，主屏回到物理屏 3840×2160。

**定位依据**：

- 原版日志中，控制端连入约 1.8 秒后物理屏被关闭，但约 5～8 秒后伴侣记录「检测到 UU 断开」或「看门狗：UU 已断开但物理屏未恢复」，随后恢复物理屏并移除虚拟屏。
- 同一时段 UURemoteServer 的 ScreenCaptureKit 抓屏仍在虚拟屏上运行；系统 `pmset` 日志也显示 UU 的防休眠断言仍被持有，说明远程连接并未真实断开。
- 结论：上游 v1.1.3 仅以「覆盖窗口存在」或「主窗口 AX 表格能读到控制端名」作为在线依据。新版 UU 在会话期间可能隐藏这两类窗口，伴侣在 1.5 秒防抖后误判断开，主动移除虚拟屏；看门狗又用同一误判信号提前恢复物理屏。

**改动**：

- 新增 `Sources/UUDisplay/UUActivity.swift`：扫描 `/Users/Shared/UURemote/<uid>/com.netease.uuremote.server/Logs/Streamer`，若 `connection_log_controlled*` 或 `streamer_log_controlled*` 常规文件的修改时间在最近 12 秒内（允许 5 秒时钟偏差），视为 UU 会话仍活跃；测试可用环境变量 `UUDISPLAY_UU_LOG_DIR` 覆盖目录。只读取文件元数据，不解密日志。
- `Sources/UUDisplay/UUConnectionState.swift`：`update(overlay:controllers:activity:now:)` 将日志心跳并入连接条件 `overlay || activity || name != nil`；心跳停止后仍保留原有 1.5 秒防抖。
- `Sources/UUDisplay/UUMonitor.swift`：注入 `hasActivity` 提供者，以 1 秒缓存调用心跳检查，避免每 0.5 秒扫描目录；连入日志补充「连接心跳」。
- `Sources/UUDisplay/Watchdog.swift`：守护助手使用 `assumeUU || overlayPresent() || UUActivity.recentlyActive()`，不再因窗口隐藏而恢复物理屏。
- 测试：新增 `tests/activity-main.swift`（新鲜/过期/无关/未来时间文件）；`tests/connection-main.swift` 增加仅心跳连接、保持、控制端变化、心跳停止 1.5 秒后断开；`tests/monitor-main.swift` 增加心跳独立重连与断开；均接入 `scripts/test-connection.sh`。

### 2. 修复「开机启动」设置失败

**定位依据**：

- 原版使用 `SMAppService.mainApp.register()`。本机没有可用的 Apple Developer 签名身份，衍生版只能 ad-hoc 签名、没有 Team ID，设置时报 `Operation not permitted`；系统后台任务记录仍指向旧的 `/Applications/UUyc companion.app`。

**改动**：

- 新增 `Sources/UUDisplay/LoginAgent.swift`，改用用户级一次性 LaunchAgent：写入 `~/Library/LaunchAgents/com.corndog.uudisplay.login-agent.plist`，`ProgramArguments = [/usr/bin/open, -a, <App 路径>]`，`RunAtLoad = true`，`ProcessType = Interactive`，`LimitLoadToSessionType = Aqua`，带 `AssociatedBundleIdentifiers`，不设置 `KeepAlive`；由 launchd 启动 App 后作业自然退出。
- `enable()` 写 plist → `launchctl bootstrap gui/<uid>` → 校验加载，任一步失败则回滚并返回具体错误；`disable()` 执行 `bootout` 并删除 plist；`isEnabled` 同时检查 plist 存在和 launchctl 已加载；`reconcileOnLaunch()` 在正常启动时修复旧路径并补加载。
- `Sources/UUDisplay/SettingsWindow.swift` 改用 `LoginAgent.isEnabled/enable/disable`，不再 `import ServiceManagement`；`Sources/UUDisplay/main.swift` 正常启动时调用 `LoginAgent.reconcileOnLaunch()`（`--open-settings` 调试模式不调用）。
- 测试：新增 `tests/login-agent-main.swift`，用真实 launchctl 验证初始关闭、开启、状态查询、重复开启幂等、plist 字段、关闭移除、非 `.app` 路径报错；接入 `scripts/test-connection.sh`。

### 3. 应用显示名与界面文案更改

- 中文显示名由「UU远程伴侣」改为「UU屏幕伴侣」，英文显示名由「UUyc companion」改为「UU ScreenMate」。
- 涉及 `Sources/UUDisplay/` 下的窗口、菜单、状态栏、权限引导、功能导览、关于窗口、设置页文案，虚拟屏默认名称改为 `UU ScreenMate · <设备名>`，以及 `scripts/build-app.sh` 的 App 名与 `CFBundleName`/`CFBundleDisplayName`/本地化 `InfoPlist.strings`；`README.md`、`文案.md` 同步。
- **内部标识保持不变**：Bundle ID 仍为 `com.corndog.uudisplay`，可执行文件仍为 `UUDisplay` / `UUDisplayWatchdog`，看门狗 LaunchAgent label 仍为 `com.corndog.uudisplay.watchdog-agent`，配置目录 `~/Library/Application Support/UUDisplay` 与日志 `~/Library/UUDisplay.log` 不变，沿用原有辅助功能授权记录与用户配置。

### 4. 修复源码构建依赖并更新打包

- 上游 `Package.swift` 引用的 `https://github.com/aoyamashou/AboutKit.git` 已 404，无法构建。改为本地路径依赖 `Vendor/AboutKit`，新增 `Vendor/AboutKit/Package.swift`、`Sources/AboutKit/AboutKit.swift` 与资源 `Resources/author.jpg`（取自原 App 包）。本地实现保留 `OpenSourceCredit`、`AboutApp`、`AboutWindowController`（`show`/`render`）与 `DebugLabels` 接口；「关于」窗口为兼容性精简版，显示仓库链接、开源致谢、说明文字与作者头像。
- 删除只锁定失效远程 AboutKit 3.0.0 的 `Package.resolved`。
- `scripts/build-app.sh` 版本号更新为 `1.1.5`，并在注释中说明 ad-hoc / 无 Team ID 场景改用 LaunchAgent。
- 本机构建命令：`SIGN_IDENTITY=- scripts/build-app.sh`；产出 `build/UU屏幕伴侣.app`，ad-hoc 签名，`codesign --verify --deep --strict` 通过。

### 5. 自动关闭 UU 被控主窗口，不再需要手动关页面

**现象**：每次远程连入，屏幕上都会弹出 UU远程 的「本机被控中」主窗口，远程结束后仍留在桌面，需要手动点关闭。

**定位依据**：

- 旧版 `Coordinator.readControllerName()` 在辅助功能读不到 UU 主窗口时，会直接调用 `UUReader.showMainWindow()` 点开 UU 主窗口来读取控制端名称；伴侣日志出现「UU 主窗口未打开，尝试打开以读取控制端名称」后，窗口监控立即发现 UU 主窗口出现在屏幕上。
- 旧版打开后不会自动关闭；即使读到了名称或连接结束，窗口仍留在桌面。

**改动**：

- 新增 `Sources/UUDisplay/UUWindowClosePolicy.swift`：记录连入时主窗口是否已经可见，只允许关闭「连入前没开、连入后才出现」的 UU 主窗口；用户自己原本开着的窗口不自动关闭。
- `Sources/UUDisplay/UUReader.swift`：新增 `isMainWindowVisible()`（按 UU 进程的屏幕窗口判断）与 `closeMainWindow()`（通过辅助功能点标准窗口的关闭按钮，不结束 UU 进程）；优先关闭带「被控/远程控制」或设备列表标记的窗口。
- `Sources/UUDisplay/Coordinator.swift`：连入后先等 1 秒尝试直接读到控制端名称；仍没有窗口时才短暂打开 UU 主窗口，并快速轮询读取；拿到名称立即关闭，2 秒仍未读到也会关闭；断开、读取超时或暂停伴侣时同样兜底关闭。
- 新增 `tests/window-policy-main.swift` 并接入 `scripts/test-connection.sh`；本机实测 `UUReader.showMainWindow()` → `isMainWindowVisible()` → `closeMainWindow()` → 窗口隐藏，并实测关闭旧版伴侣拉起的「本机被控中」窗口成功。

## 版本记录

- **v1.1.6**（2026-12-30）：连入时不再让 UU 被控主窗口长期停留；必要时短暂打开读取设备名，读到后立即自动关闭，断开/超时兜底关闭。
- **v1.1.5**（2026-12-30）：增加 `LoginAgent`，修复无 Team ID / ad-hoc 签名下开机启动失败；更新方案。
- **v1.1.4**（2026-12-30）：首个衍生版本；增加 `UUActivity` 日志心跳修复虚拟屏闪退；改名「UU屏幕伴侣」；加入本地 AboutKit 兼容实现，恢复完整源码构建。

## 验证记录

- 环境：macOS 27.3.1（Build 26C91），Mac18,5 / Apple M6，Swift 6.4.4。
- `scripts/test-connection.sh`：连接状态、窗口自动关闭策略、监控循环、日志心跳、LaunchAgent 五组测试通过，退出码 0。
- 实机：`UUReader.showMainWindow()` 后确认窗口可见，`UUReader.closeMainWindow()` 后确认窗口隐藏；并对旧版伴侣拉起的「本机被控中」窗口实测关闭成功。
- 构建：`SIGN_IDENTITY=- scripts/build-app.sh` 成功产出 v1.1.6 App；`codesign --verify --deep --strict` 通过；应用包 zip 通过 `unzip -t`。
- 实际使用：用户安装 v1.1.4 后确认虚拟屏可正常保持；v1.1.5 已修复开机启动设置并获用户确认。

## 已知限制

- 本仓库发布包为 ad-hoc 签名，未经过 Apple notarization；替换或重新构建后，macOS 可能要求重新授予辅助功能权限。
- `Vendor/AboutKit` 是上游仓库不可用后的本地兼容实现，不保证与作者私有模块的界面细节完全一致。
- 连接心跳依赖 UU远程 本机 `com.netease.uuremote.server` 的受控会话日志文件名与更新行为；若 UU 未来改版改变日志目录或命名，需要同步调整 `UUActivity.swift`。
