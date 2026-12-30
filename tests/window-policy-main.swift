import Foundation

@main struct WindowPolicyTests {
    static func main() {
        var policy = UUWindowClosePolicy()
        precondition(!policy.shouldClose(visibleNow: true), "未连入时不应关闭用户窗口")
        policy.beginSession(visibleAtConnect: false)
        precondition(policy.shouldClose(visibleNow: true), "连入后弹出的 UU 主窗口应允许自动关闭")
        precondition(!policy.shouldClose(visibleNow: false), "不可见的窗口无需关闭")
        policy.beginSession(visibleAtConnect: true)
        precondition(policy.shouldClose(visibleNow: true), "控制端变化不能改写连入时的窗口基线")
        policy.endSession()
        precondition(!policy.shouldClose(visibleNow: true), "断开后不在旧会话里关窗")
        policy.beginSession(visibleAtConnect: true)
        precondition(!policy.shouldClose(visibleNow: true), "用户原本开着的 UU 主窗口不得自动关闭")
        policy.endSession()
        print("PASS: only UU windows first shown during a remote session are eligible for auto-close; pre-existing windows stay open")
    }
}