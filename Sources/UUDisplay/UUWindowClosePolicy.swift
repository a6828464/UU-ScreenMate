/// 只有「连入前没打开、连入后才出现」的 UU 主窗口才允许伴侣自动关闭。
/// 用户本来就开着的 UU 主界面不自动关闭。
struct UUWindowClosePolicy {
    private(set) var sessionActive = false
    private(set) var visibleAtConnect = false

    mutating func beginSession(visibleAtConnect: Bool) {
        guard !sessionActive else { return }
        sessionActive = true
        self.visibleAtConnect = visibleAtConnect
    }

    mutating func endSession() {
        sessionActive = false
        visibleAtConnect = false
    }

    func shouldClose(visibleNow: Bool) -> Bool {
        sessionActive && !visibleAtConnect && visibleNow
    }
}
