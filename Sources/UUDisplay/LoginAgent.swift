// 开机启动（登录时自动打开主程序）：~/Library/LaunchAgents + launchctl。
// 不用 SMAppService.mainApp：ad-hoc / 无 Team ID 签名会被系统登录项接口拒绝（Operation not permitted），
// 改名安装后旧 BTM 记录还可能指向已经删除的旧路径。
// 这里写入一次性 LaunchAgent，登录时用 /usr/bin/open 打开当前 App，不常驻、不重复启动。
import Foundation

enum LoginAgent {
    private static let defaultLabel = "com.corndog.uudisplay.login-agent"

    // 以下三个环境变量仅用于隔离测试，正常使用不设置
    static var label: String {
        if let value = ProcessInfo.processInfo.environment["UUDISPLAY_LOGIN_AGENT_LABEL"], !value.isEmpty { return value }
        return defaultLabel
    }

    static var plistURL: URL {
        if let value = ProcessInfo.processInfo.environment["UUDISPLAY_LOGIN_AGENT_PLIST"], !value.isEmpty {
            return URL(fileURLWithPath: value)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var appURL: URL {
        if let value = ProcessInfo.processInfo.environment["UUDISPLAY_LOGIN_AGENT_APP"], !value.isEmpty {
            return URL(fileURLWithPath: value)
        }
        return Bundle.main.bundleURL
    }

    private static var domain: String { "gui/\(getuid())" }

    @discardableResult
    private static func launchctl(_ args: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    static var isLoaded: Bool { launchctl(["print", "\(domain)/\(label)"]) == 0 }

    /// 配置文件存在且 launchd 已加载，才算已开启
    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path) && isLoaded
    }

    static func plistData(label: String, appURL: URL) -> Data? {
        let dict: [String: Any] = [
            "Label": label,
            "ProgramArguments": ["/usr/bin/open", "-a", appURL.path],
            "RunAtLoad": true,
            "ProcessType": "Interactive",
            "LimitLoadToSessionType": "Aqua",
            // 让「登录项与扩展」把它归到本 App 名下
            "AssociatedBundleIdentifiers": [Bundle.main.bundleIdentifier ?? "com.corndog.uudisplay"],
        ]
        return try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
    }

    /// 开启或修复开机启动；失败时返回可展示的原因，成功返回 nil
    @discardableResult
    static func enable() -> String? {
        let fm = FileManager.default
        let app = appURL
        guard app.path.hasSuffix(".app"), fm.fileExists(atPath: app.path) else {
            return "当前不是以 .app 应用形式运行"
        }
        guard let data = plistData(label: label, appURL: app) else {
            return "无法生成启动项配置"
        }

        let existed = fm.fileExists(atPath: plistURL.path)
        let old = existed ? try? Data(contentsOf: plistURL) : nil
        let changed = old != data
        let wasLoaded = isLoaded
        if changed {
            do {
                try fm.createDirectory(at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try data.write(to: plistURL, options: .atomic)
            } catch {
                return "写入启动项失败：\(error.localizedDescription)"
            }
        }

        if changed && wasLoaded { launchctl(["bootout", "\(domain)/\(label)"]) }
        if !isLoaded {
            let rc = launchctl(["bootstrap", domain, plistURL.path])
            if rc != 0 && !isLoaded {
                // 失败后回滚，避免界面显示关闭但下次登录仍被拉起
                if let old {
                    try? old.write(to: plistURL, options: .atomic)
                } else {
                    try? fm.removeItem(at: plistURL)
                }
                return "系统没有接受启动项（launchctl 返回 \(rc)）"
            }
        }

        if changed || !wasLoaded { Log.info("✅ 已设置开机启动（登录时打开 \(app.path)）") }
        return nil
    }

    static func disable() {
        let fm = FileManager.default
        let loaded = isLoaded
        if loaded { launchctl(["bootout", "\(domain)/\(label)"]) }
        let existed = fm.fileExists(atPath: plistURL.path)
        try? fm.removeItem(at: plistURL)
        if loaded || existed { Log.info("已关闭开机启动") }
    }

    /// 正常启动时调用：已开启则确保启动项存在、已加载，并更新为当前 App 路径
    static func reconcileOnLaunch() {
        guard FileManager.default.fileExists(atPath: plistURL.path) else { return }
        if let error = enable() { Log.info("⚠️ 更新开机启动项失败：\(error)") }
    }
}
