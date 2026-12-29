import Foundation

@main struct LoginAgentTests {
    static func main() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("uuyc-login-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let app = dir.appendingPathComponent("Fake.app", isDirectory: true)
        try fm.createDirectory(at: app, withIntermediateDirectories: true)
        let label = "com.corndog.uudisplay.login-test-\(getpid())"
        let plist = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label).plist")
        defer {
            LoginAgent.disable()
            try? fm.removeItem(at: plist)
            try? fm.removeItem(at: dir)
        }
        setenv("UUDISPLAY_LOGIN_AGENT_LABEL", label, 1)
        setenv("UUDISPLAY_LOGIN_AGENT_PLIST", plist.path, 1)
        setenv("UUDISPLAY_LOGIN_AGENT_APP", app.path, 1)

        LoginAgent.disable()
        precondition(!LoginAgent.isEnabled, "初始应关闭")

        let err = LoginAgent.enable()
        precondition(err == nil, "开启失败：\(err ?? "")")
        Thread.sleep(forTimeInterval: 0.5)
        precondition(LoginAgent.isEnabled, "开启后配置应存在且 launchd 已加载")
        precondition(LoginAgent.enable() == nil, "重复开启应幂等成功")

        let data = try Data(contentsOf: plist)
        let obj = try PropertyListSerialization.propertyList(from: data, format: nil)
        let dict = try XCTUnwrapLike(obj as? [String: Any], "plist 根节点")
        precondition(dict["Label"] as? String == label, "Label 应一致")
        precondition(dict["RunAtLoad"] as? Bool == true, "登录时应运行")
        precondition(dict["KeepAlive"] == nil, "只应运行一次，不常驻")
        let args = try XCTUnwrapLike(dict["ProgramArguments"] as? [String], "ProgramArguments")
        precondition(args == ["/usr/bin/open", "-a", app.path], "应通过 open 打开当前 App 路径：\(args)")

        LoginAgent.disable()
        precondition(!LoginAgent.isEnabled, "关闭后不应已加载")
        precondition(!fm.fileExists(atPath: plist.path), "关闭后应移除 plist")

        let notApp = dir.appendingPathComponent("not-an-app")
        fm.createFile(atPath: notApp.path, contents: Data())
        setenv("UUDISPLAY_LOGIN_AGENT_APP", notApp.path, 1)
        let badErr = LoginAgent.enable()
        precondition(badErr != nil, "非 .app 路径应报错")
        precondition(!LoginAgent.isEnabled, "失败后不应处于开启状态")

        print("PASS: login agent writes one-shot LaunchAgent, reports loaded state, is idempotent, and disables cleanly")
    }

    static func XCTUnwrapLike<T>(_ value: T?, _ name: String) throws -> T {
        guard let value else {
            fputs("FAIL: 缺少 \(name)\n", stderr)
            exit(1)
        }
        return value
    }
}
