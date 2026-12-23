import AppIntents

extension DashCastCarPlayState: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "CarPlay 状态"
    static var caseDisplayRepresentations: [DashCastCarPlayState: DisplayRepresentation] = [
        .stopped: "未启动", .starting: "启动中", .running: "已启动"
    ]
}

extension DashCastProjectionState: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "投屏状态"
    static var caseDisplayRepresentations: [DashCastProjectionState: DisplayRepresentation] = [
        .disconnected: "未连接", .connecting: "连接中", .connected: "已连接"
    ]
}

/// 每个自动化请求及其同步错误均写入现有文件日志，不记录网络密码或认证材料。
@MainActor
private func runDashCastAutomation<Value>(_ title: String, operation: () throws -> Value) throws -> Value {
    RuntimeDiagnostics.shared.record("[快捷指令] 开始：" + title)
    do {
        let value = try operation()
        RuntimeDiagnostics.shared.record("[快捷指令] 完成：\(title)，状态=\(value)")
        return value
    } catch {
        RuntimeDiagnostics.shared.record("[快捷指令] 失败：\(title)，\(error.localizedDescription)")
        throw error
    }
}

/// 异步自动化记录完整等待结果，不把“已派发连接请求”误报为连接成功。
@MainActor
private func runDashCastAutomationAsync<Value>(
    _ title: String,
    operation: () async throws -> Value
) async throws -> Value {
    RuntimeDiagnostics.shared.record("[快捷指令] 开始：" + title)
    do {
        let value = try await operation()
        RuntimeDiagnostics.shared.record("[快捷指令] 完成：\(title)，状态=\(value)")
        return value
    } catch {
        RuntimeDiagnostics.shared.record("[快捷指令] 失败或取消：\(title)，\(error.localizedDescription)")
        throw error
    }
}

struct GetDashCastCarPlayStateIntent: AppIntent {
    static var title: LocalizedStringResource = "获取当前 CarPlay 状态"
    static var description = IntentDescription("返回本进程实时状态；不会启动 CarPlay 或自动连接仪表。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastCarPlayState> {
        let state = try runDashCastAutomation("获取当前 CarPlay 状态") { DashCastAutomationAccess.session.carPlayState }
        return .result(value: state)
    }
}

struct StartDashCastCarPlayIntent: AppIntent {
    static var title: LocalizedStringResource = "启动 CarPlay"
    static var description = IntentDescription("使用已保存配置启动；已启动或启动中时不重复执行。返回启动请求后的实时状态，不代表握手已经完成。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastCarPlayState> {
        let state = try runDashCastAutomation("启动 CarPlay") { try DashCastAutomationAccess.session.startCarPlay() }
        return .result(value: state)
    }
}

struct StopDashCastCarPlayIntent: AppIntent {
    static var title: LocalizedStringResource = "停止 CarPlay"
    static var description = IntentDescription("停止 CarPlay，保留仪表连接并发送未开启画面；已停止时不重复操作。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastCarPlayState> {
        let state = try runDashCastAutomation("停止 CarPlay") { DashCastAutomationAccess.session.stopCarPlay() }
        return .result(value: state)
    }
}

struct GetDashCastProjectionStateIntent: AppIntent {
    static var title: LocalizedStringResource = "获取当前投屏状态"
    static var description = IntentDescription("返回仪表视频通道的连接状态；已连接可显示 CarPlay 或未开启占位画面，不代表画面持续更新。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastProjectionState> {
        let state = try runDashCastAutomation("获取当前投屏状态") { DashCastAutomationAccess.session.projectionState }
        return .result(value: state)
    }
}

struct ConnectDashCastInstrumentIntent: AppIntent {
    static var title: LocalizedStringResource = "连接仪表"
    static var description = IntentDescription("使用已保存的 Wi-Fi 和仪表 IP 或发现配置发起连接；连接中或已连接时不重复操作。返回请求后的状态，握手结果由后续状态查询和日志确认。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastProjectionState> {
        let state = try runDashCastAutomation("连接仪表") { try DashCastAutomationAccess.session.connectInstrument() }
        return .result(value: state)
    }
}

/// 连接成功后才返回；适合需要确认车机已完成握手的自动化流程。
struct ConnectAndWaitDashCastInstrumentIntent: AppIntent {
    static var title: LocalizedStringResource = "连接车机并等待完成"
    static var description = IntentDescription("使用已保存的网络配置连接车机，最多等待 90 秒并进行有限重试；只有 EasyConn 握手成功才返回已连接。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastProjectionState> {
        let state = try await runDashCastAutomationAsync("连接车机并等待完成") {
            try await DashCastAutomationAccess.session.connectInstrumentAndWait()
        }
        return .result(value: state)
    }
}

struct DisconnectDashCastInstrumentIntent: AppIntent {
    static var title: LocalizedStringResource = "断开仪表"
    static var description = IntentDescription("取消网络等待、发现和仪表连接；保留 CarPlay。已断开时不重复操作。")
    static var openAppWhenRun: Bool = false
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<DashCastProjectionState> {
        let state = try runDashCastAutomation("断开仪表") { DashCastAutomationAccess.session.disconnectInstrument() }
        return .result(value: state)
    }
}

/// 六个操作自动出现在快捷指令中；不需要另外创建 Intent 扩展或应用组。
struct DashCastAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: GetDashCastCarPlayStateIntent(), phrases: ["查询 \(.applicationName) 的 CarPlay 状态"],
                    shortTitle: "CarPlay 状态", systemImageName: "car")
        AppShortcut(intent: StartDashCastCarPlayIntent(), phrases: ["启动 \(.applicationName) 的 CarPlay"],
                    shortTitle: "启动 CarPlay", systemImageName: "play.circle")
        AppShortcut(intent: StopDashCastCarPlayIntent(), phrases: ["停止 \(.applicationName) 的 CarPlay"],
                    shortTitle: "停止 CarPlay", systemImageName: "stop.circle")
        AppShortcut(intent: GetDashCastProjectionStateIntent(), phrases: ["查询 \(.applicationName) 的投屏状态"],
                    shortTitle: "投屏状态", systemImageName: "display")
        AppShortcut(intent: ConnectDashCastInstrumentIntent(), phrases: ["连接 \(.applicationName) 的仪表"],
                    shortTitle: "连接仪表", systemImageName: "link")
        AppShortcut(intent: DisconnectDashCastInstrumentIntent(), phrases: ["断开 \(.applicationName) 的仪表"],
                    shortTitle: "断开仪表", systemImageName: "xmark.circle")
        AppShortcut(intent: ConnectAndWaitDashCastInstrumentIntent(),
                    phrases: ["连接 \\(.applicationName) 的车机并等待完成"],
                    shortTitle: "连接并等待", systemImageName: "link.circle")
    }
}
