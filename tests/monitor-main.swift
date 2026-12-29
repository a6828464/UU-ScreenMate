import Foundation

// 不访问真实 UU 或显示器，只替代 monitor 默认依赖。
enum UUReader {
    static var isTrusted: Bool { false }
    static func readControllers() -> [String]? { nil }
}
enum UUActivity {
    static func recentlyActive(maxAge: TimeInterval = 12, now: Date = Date()) -> Bool { false }
}
enum Log { static func info(_ message: String) {} }

@main struct MonitorTests {
    static func main() {
        let lock = NSLock()
        var reads = 0
        var overlay = true
        var activity = false
        var connects = 0
        var disconnects = 0
        var pulses = 0
        let monitor = UUMonitor(trusted: { true }, readControllers: {
            lock.lock(); reads += 1; lock.unlock()
            Thread.sleep(forTimeInterval: 3)
            return ["stale controller"]
        }, hasOverlay: { overlay }, hasActivity: { activity })
        monitor.onConnect = { connects += 1 }
        monitor.onDisconnect = { disconnects += 1 }
        monitor.start()
        let heartbeat = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in pulses += 1 }
        RunLoop.main.run(until: Date().addingTimeInterval(0.7))
        precondition(connects == 1, "覆盖窗口检测不能等待 AX 返回")
        overlay = false
        RunLoop.main.run(until: Date().addingTimeInterval(1.9))
        precondition(disconnects == 1, "AX 阻塞时仍应按覆盖窗口缺席触发断开")
        lock.lock(); let count = reads; lock.unlock()
        precondition(count == 1, "AX 读取不能堆积或并发")
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        precondition(connects == 1, "过期的 AX 结果不能重新触发连接")
        precondition(pulses >= 30, "AX 读取不能阻塞主线程")
        // 窗口与 AX 表格都不可用时，仅靠日志心跳重新连入并保持。
        activity = true
        // 心跳读取有 1 秒节流，留足两个 tick 余量。
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
        precondition(connects == 2, "日志心跳应能独立触发连接")
        precondition(disconnects == 1)
        activity = false
        RunLoop.main.run(until: Date().addingTimeInterval(3.5))
        precondition(connects == 2, "过期 AX 结果不能借心跳重新触发连接")
        precondition(disconnects == 2, "心跳停止后应断开")
        heartbeat.invalidate()
        print("PASS: blocked AX keeps main thread responsive; no overlapping reads; overlay disconnect; heartbeat reconnect/disconnect; stale result rejected")
    }
}
