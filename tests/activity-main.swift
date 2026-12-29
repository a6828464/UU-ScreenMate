import Foundation

@main struct ActivityTests {
    static func main() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("uuyc-activity-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        setenv("UUDISPLAY_UU_LOG_DIR", dir.path, 1)

        let now = Date(timeIntervalSince1970: 1_000)
        let connection = dir.appendingPathComponent("connection_log_controlled_20261224_064326_51149.slog")
        precondition(!UUActivity.recentlyActive(now: now), "空目录不应判定活跃")
        fm.createFile(atPath: connection.path, contents: Data("x".utf8))
        func touch(_ file: URL, _ date: Date) throws {
            try fm.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
        }
        try touch(connection, now.addingTimeInterval(-11))
        precondition(UUActivity.recentlyActive(now: now), "11 秒内更新过连接日志应判定活跃")
        try touch(connection, now.addingTimeInterval(-13))
        precondition(!UUActivity.recentlyActive(now: now), "超过 12 秒未更新应判定不活跃")

        let streamer = dir.appendingPathComponent("streamer_log_controlled_20261224_064326_51149.slog")
        fm.createFile(atPath: streamer.path, contents: Data("x".utf8))
        try touch(streamer, now.addingTimeInterval(-9))
        precondition(UUActivity.recentlyActive(now: now), "streamer 日志近期更新也应判定活跃")

        let unrelated = dir.appendingPathComponent("connection_log_other.slog")
        fm.createFile(atPath: unrelated.path, contents: Data("x".utf8))
        try touch(connection, now.addingTimeInterval(-30))
        try touch(streamer, now.addingTimeInterval(-30))
        try touch(unrelated, now)
        precondition(!UUActivity.recentlyActive(now: now), "无关日志不能算活跃")

        try touch(connection, now.addingTimeInterval(-100))
        precondition(!UUActivity.recentlyActive(now: now), "明显位于未来的旧文件不能算活跃")
        print("PASS: activity heartbeat accepts fresh controlled logs and rejects stale/unrelated logs")
    }
}
