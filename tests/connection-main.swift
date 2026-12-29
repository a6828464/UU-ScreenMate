import Foundation
@main struct ConnectionTests {
 static func main() {
  let t = Date(timeIntervalSince1970: 100)
  var s = UUConnectionState()
  precondition(s.update(overlay: false, controllers: [], now: t) == nil)
  precondition(s.update(overlay: false, controllers: ["OPPO Find N2"], now: t) == .connected)
  precondition(s.update(overlay: false, controllers: ["OPPO Find N2"], now: t.addingTimeInterval(1)) == nil)
  precondition(s.update(overlay: false, controllers: [], now: t.addingTimeInterval(2)) == nil)
  precondition(s.update(overlay: false, controllers: [], now: t.addingTimeInterval(2.6)) == .disconnected)
  precondition(s.update(overlay: true, controllers: nil, now: t.addingTimeInterval(3)) == .connected)
  precondition(s.update(overlay: true, controllers: ["iPhone 17"], now: t.addingTimeInterval(3.5)) == .controllerChanged)
  precondition(s.update(overlay: true, controllers: ["OPPO Find N2"], now: t.addingTimeInterval(4)) == .controllerChanged)
  precondition(s.update(overlay: false, controllers: nil, now: t.addingTimeInterval(5)) == nil)
  precondition(s.update(overlay: false, controllers: nil, now: t.addingTimeInterval(5.6)) == .disconnected)
  precondition(s.update(overlay: false, controllers: nil, now: t.addingTimeInterval(7)) == nil)
  // 权限缺失/主窗口关闭：仅覆盖窗口仍能确认连接。
  var fallback = UUConnectionState()
  precondition(fallback.update(overlay: false, controllers: nil, now: t) == nil)
  precondition(fallback.update(overlay: true, controllers: nil, now: t) == .connected)
  precondition(fallback.update(overlay: false, controllers: nil, now: t.addingTimeInterval(1.5)) == nil)
  precondition(fallback.update(overlay: false, controllers: nil, now: t.addingTimeInterval(1.51)) == .disconnected)
  precondition(fallback.update(overlay: false, controllers: ["OPPO Find N2"], now: t.addingTimeInterval(2)) == .connected)
  // 明确无人控制的表格不应单独触发；覆盖窗口存在时仍保留旧路径。
  var idle = UUConnectionState()
  for i in 0..<1000 {
   precondition(idle.update(overlay: false, controllers: [], now: t.addingTimeInterval(Double(i))) == nil)
  }
  precondition(idle.update(overlay: true, controllers: [], now: t.addingTimeInterval(1000)) == .connected)
  // 只有 UURemoteServer 日志心跳（覆盖窗口和 AX 表格都缺失）也能连接、保持并识别控制端；
  // 心跳停止后仍按 1.5 秒防抖断开。
  var heartbeat = UUConnectionState()
  let h = t.addingTimeInterval(10)
  precondition(heartbeat.update(overlay: false, controllers: nil, activity: true, now: h) == .connected)
  precondition(heartbeat.update(overlay: false, controllers: nil, activity: true, now: h.addingTimeInterval(1)) == nil)
  precondition(heartbeat.update(overlay: false, controllers: ["SHUNAN-YOGA"], activity: true, now: h.addingTimeInterval(1.2)) == .controllerChanged)
  precondition(heartbeat.update(overlay: false, controllers: nil, activity: true, now: h.addingTimeInterval(2)) == nil)
  precondition(heartbeat.update(overlay: false, controllers: nil, activity: false, now: h.addingTimeInterval(2.6)) == nil)
  precondition(heartbeat.update(overlay: false, controllers: nil, activity: false, now: h.addingTimeInterval(3.6)) == .disconnected)
  print("PASS: Android without overlay, unchanged session, debounce, delayed name, device switch, disconnect, heartbeat")
 }
}
