import Foundation

/// 通过 UURemoteServer 的受控会话日志判断 UU 是否仍在连接中。
/// 新版 UU 被控时不一定有覆盖窗口或主窗口 AX 表格，但连接日志会在会话期间持续刷新。
enum UUActivity {
    static let maxAge: TimeInterval = 12

    static var logDirectory: URL {
        if let override = ProcessInfo.processInfo.environment["UUDISPLAY_UU_LOG_DIR"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        return URL(fileURLWithPath: "/Users/Shared/UURemote/\(getuid())/com.netease.uuremote.server/Logs/Streamer", isDirectory: true)
    }

    static func recentlyActive(maxAge: TimeInterval = maxAge, now: Date = Date()) -> Bool {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: logDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return false }

        for file in files {
            let name = file.lastPathComponent
            guard name.hasPrefix("connection_log_controlled") || name.hasPrefix("streamer_log_controlled") else { continue }
            guard let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .isRegularFileKey]),
                  values.isRegularFile == true,
                  let modified = values.contentModificationDate else { continue }
            let age = now.timeIntervalSince(modified)
            // 容忍少量时钟/文件系统偏差；明显位于未来的旧文件（时钟回拨后不再更新）不能算活跃。
            if age <= maxAge && age >= -5 { return true }
        }
        return false
    }
}
