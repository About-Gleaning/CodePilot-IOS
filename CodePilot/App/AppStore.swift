import Foundation
#if DEBUG
import OSLog
#endif

@MainActor
final class AppStore: ObservableObject {
  @Published var baseURLText: String {
    didSet {
      UserDefaults.standard.set(baseURLText, forKey: "CodePilotBaseURL")
    }
  }
  @Published var config: ConfigResponse?
  @Published var status: StatusResponse?
  @Published var messages: [MessageRecord] = []
  @Published var sessions: [SessionSummary] = []
  @Published var schedules: [ScheduleTask] = []
  @Published var activeScheduleRuns: [ScheduleRun] = []
  @Published var recentScheduleRuns: [ScheduleRun] = []
  @Published var liveDelta = ""
  @Published var liveReasoningDelta = ""
  @Published var prompt = ""
  @Published var selectedProvider = ""
  @Published var selectedModel = ""
  @Published var selectedAgent = "build"
  @Published var selectedThinking = ""
  @Published var showsReasoningContent: Bool {
    didSet {
      UserDefaults.standard.set(showsReasoningContent, forKey: "CodePilotShowsReasoningContent")
    }
  }
  @Published var isLoading = false
  @Published var isScheduleLoading = false
  @Published var streamState = "未连接"
  @Published var errorMessage: String?
  @Published var scheduleError: String?
  @Published var isPerformingBulkLoad = false

  private var streamTask: Task<Void, Never>?
  private var isStreamOpen = false
  private var streamOpenWaiters: [UUID: CheckedContinuation<Void, Error>] = [:]
  private var hasBootstrapped = false
  private var pendingSSEDiagnosticTask: Task<Void, Never>?
  private var lastSeq = 0
  private var currentSessionId: String?
  private var isAwaitingSentSession = false
#if DEBUG
  private let logger = Logger(subsystem: "CodePilot", category: "AppStore")
#endif

  init() {
    baseURLText = UserDefaults.standard.string(forKey: "CodePilotBaseURL") ?? "http://127.0.0.1:8000"
    showsReasoningContent = UserDefaults.standard.object(forKey: "CodePilotShowsReasoningContent") as? Bool ?? true
  }

  var canSend: Bool {
    !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
      !selectedProvider.isEmpty &&
      !selectedModel.isEmpty &&
      !selectedAgent.isEmpty
  }

  var isRunning: Bool {
    status?.status == "RUNNING" || status?.status == "STOPPING"
  }

  var providerOptions: [ProviderOption] {
    config?.activatedProviders ?? []
  }

  var modelOptions: [String] {
    providerOptions.first(where: { $0.provider == selectedProvider })?.models ?? []
  }

  var thinkingOptions: [String] {
    providerOptions
      .first(where: { $0.provider == selectedProvider })?
      .modelCapabilities?[selectedModel]?
      .thinking?
      .allowedValues ?? []
  }

  var tokenSummary: TokenSummary {
    messages.reduce(TokenSummary(input: 0, output: 0, reasoning: 0, cacheRead: 0)) { summary, message in
      guard message.info?.role == "assistant", let tokens = message.info?.tokens else {
        return summary
      }
      return TokenSummary(
        input: summary.input + (tokens.input ?? 0),
        output: summary.output + (tokens.output ?? 0),
        reasoning: summary.reasoning + (tokens.reasoning ?? 0),
        cacheRead: summary.cacheRead + (tokens.cache?.read ?? 0)
      )
    }
  }

  func updateProvider(_ provider: String) {
    selectedProvider = provider
    let models = modelOptions
    if !models.contains(selectedModel) {
      selectedModel = models.first ?? ""
    }
    normalizeThinkingSelection()
  }

  func updateModel(_ model: String) {
    selectedModel = model
    normalizeThinkingSelection()
  }

  func bootstrap() async {
    guard !hasBootstrapped else {
      debugLog("bootstrap skipped alreadyBootstrapped=true")
      return
    }
    hasBootstrapped = true
    await refreshAll(reason: "bootstrap")
  }

  func refreshAll(reason: String = "manualRefresh") async {
    guard let client = makeClient() else {
      errorMessage = "后端地址无效"
      return
    }
    isLoading = true
    defer { isLoading = false }

    do {
      async let configResponse = client.config()
      async let statusResponse = client.status()
      async let replayResponse = client.replay()
      async let sessionsResponse = client.sessions()
      let (nextConfig, nextStatus, nextReplay, nextSessions) = try await (configResponse, statusResponse, replayResponse, sessionsResponse)

      config = nextConfig
      status = nextStatus
      sessions = nextSessions.sessions
      currentSessionId = nextStatus.sessionId
      applySelection(config: nextConfig, status: nextStatus)
      isPerformingBulkLoad = true
      messages = nextStatus.sessionId == nil ? [] : nextReplay.messages
      liveDelta = ""
      liveReasoningDelta = ""
      errorMessage = nil
      streamState = "正在连接"
      // 仅在会话活跃运行中才建立 SSE 连接，避免历史事件回放
      if nextStatus.status == "RUNNING" {
        connectStream(afterSeq: 0, reason: reason)
      } else {
        streamState = nextStatus.sessionId == nil ? "等待发送" : "已就绪"
      }
      // 延迟重置标记，确保 SwiftUI 在无动画状态下完成首次布局
      Task { @MainActor in
        try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
        isPerformingBulkLoad = false
      }
    } catch {
      errorMessage = readableConnectionError(error)
    }
  }

  func sendPrompt() async {
    guard canSend, let client = makeClient() else {
      return
    }
    let content = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
    let isStartingNewSession = currentSessionId == nil
    prompt = ""
    errorMessage = nil
    var metadata: [String: JSONValue] = [:]
    if !selectedThinking.isEmpty {
      metadata["thinking_value"] = .string(selectedThinking)
    }
    let input = GatewayInput(
      type: "user_message",
      sessionId: currentSessionId,
      content: content,
      agentName: selectedAgent,
      provider: selectedProvider,
      model: selectedModel,
      metadata: metadata
    )

    do {
      if isStartingNewSession {
        prepareForSentSession()
      }
      // 发送前必须先有 SSE 队列在后端订阅，否则新会话的首批流式事件可能在 POST 返回前丢失。
      try await ensureStreamConnected(reason: isStartingNewSession ? "sendNewSession" : "sendExistingSession")
      let seqBeforeSend = lastSeq
      debugLog(
        "sendPrompt start new=\(isStartingNewSession) current=\(currentSessionId ?? "nil") lastSeq=\(lastSeq) messages=\(messages.count)"
      )
      let response = try await client.send(input)
      debugLog("sendPrompt response session=\(response.session?.sessionId ?? "nil") awaiting=\(isAwaitingSentSession)")
      if let nextSessionId = response.session?.sessionId {
        currentSessionId = nextSessionId
        isAwaitingSentSession = false
      }
      scheduleSSEDiagnostic(sessionId: response.session?.sessionId ?? currentSessionId, seqBeforeSend: seqBeforeSend)
      await refreshStatusAndSessions()
    } catch {
      isAwaitingSentSession = false
      errorMessage = readableConnectionError(error)
      prompt = content
    }
  }

  func stop() async {
    guard let client = makeClient() else {
      return
    }
    do {
      try await client.stop()
      await refreshStatusAndSessions()
    } catch {
      errorMessage = readableConnectionError(error)
    }
  }

  func refreshSchedules() async {
    guard let client = makeClient() else {
      scheduleError = "后端地址无效"
      return
    }
    isScheduleLoading = true
    defer { isScheduleLoading = false }
    do {
      async let schedulesResponse = client.schedules()
      async let runsResponse = client.scheduleRuns()
      let (nextSchedules, nextRuns) = try await (schedulesResponse, runsResponse)
      schedules = nextSchedules.schedules
      activeScheduleRuns = nextRuns.active
      recentScheduleRuns = nextRuns.recent
      scheduleError = nil
    } catch {
      scheduleError = readableConnectionError(error)
    }
  }

  func toggleScheduleEnabled(_ task: ScheduleTask) async {
    guard let client = makeClient() else {
      scheduleError = "后端地址无效"
      return
    }
    isScheduleLoading = true
    defer { isScheduleLoading = false }
    do {
      let nextSchedules = try await client.updateScheduleEnabled(taskId: task.id, enabled: !task.enabled)
      let nextRuns = try await client.scheduleRuns()
      schedules = nextSchedules.schedules
      activeScheduleRuns = nextRuns.active
      recentScheduleRuns = nextRuns.recent
      scheduleError = nil
    } catch {
      scheduleError = readableConnectionError(error)
    }
  }

  func newSession() {
    currentSessionId = nil
    isAwaitingSentSession = false
    status = status.map {
      StatusResponse(
        workspaceId: $0.workspaceId,
        workspacePath: $0.workspacePath,
        sessionId: nil,
        status: "IDLE",
        agentName: selectedAgent,
        provider: selectedProvider.isEmpty ? nil : selectedProvider,
        model: selectedModel.isEmpty ? nil : selectedModel,
        thinkingEnabled: false,
        thinkingValue: nil
      )
    }
    messages = []
    liveDelta = ""
    liveReasoningDelta = ""
    debugLog("newSession cleared ui lastSeq=\(lastSeq) streamTask=\(streamTask == nil ? "nil" : "active")")
    streamState = streamTask == nil ? "等待发送" : streamState
  }

  func loadSession(_ sessionId: String) async {
    guard let client = makeClient() else {
      return
    }
    do {
      let replay = try await client.loadSession(sessionId)
      let nextStatus = try await client.status()
      status = nextStatus
      currentSessionId = nextStatus.sessionId
      isAwaitingSentSession = false
      isStreamOpen = false
      isPerformingBulkLoad = true
      messages = replay.messages
      liveDelta = ""
      liveReasoningDelta = ""
      let maxSeq = replay.records?.compactMap { record in
        record.objectValue?["seq"]?.numberValue.map { Int($0) }
      }.max() ?? 0
      lastSeq = maxSeq
      applySelection(config: config, status: nextStatus)
      streamState = "正在连接"
      // 仅在会话活跃运行中才建立 SSE 连接，避免历史事件回放
      if nextStatus.status == "RUNNING" {
        connectStream(afterSeq: maxSeq, reason: "loadSession")
      } else {
        streamState = "已就绪"
      }
      await refreshStatusAndSessions()
      // 延迟重置标记，确保 SwiftUI 在无动画状态下完成首次布局
      Task { @MainActor in
        try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
        isPerformingBulkLoad = false
      }
    } catch {
      errorMessage = readableConnectionError(error)
    }
  }

  func saveBaseURLAndReconnect() async {
    streamTask?.cancel()
    isAwaitingSentSession = false
    isStreamOpen = false
    baseURLText = normalizedBaseURLText
    lastSeq = 0
    await refreshAll(reason: "baseURL")
  }

  private func refreshStatusAndSessions() async {
    guard let client = makeClient() else {
      return
    }
    do {
      async let nextStatus = client.status()
      async let nextSessions = client.sessions()
      let (statusResponse, sessionsResponse) = try await (nextStatus, nextSessions)
      status = statusResponse
      if !isAwaitingSentSession {
        currentSessionId = statusResponse.sessionId
      }
      sessions = sessionsResponse.sessions
      applySelection(config: config, status: statusResponse)
    } catch {
      errorMessage = readableConnectionError(error)
    }
  }

  private func ensureStreamConnected(reason: String) async throws {
    if streamTask == nil {
      streamState = "正在连接"
      connectStream(afterSeq: lastSeq, reason: reason)
    }
    try await waitForStreamOpen(timeout: .seconds(2))
  }

  private func prepareForSentSession() {
    isAwaitingSentSession = true
    currentSessionId = nil
    messages = []
    liveDelta = ""
    liveReasoningDelta = ""
    // 保留已有 SSE 和 lastSeq：后端会在新 session_started 到达时把连接从旧会话切到新会话。
    streamState = "等待新会话"
    debugLog("prepareForSentSession lastSeq=\(lastSeq) streamTask=\(streamTask == nil ? "nil" : "active")")
  }

  private func connectStream(afterSeq: Int, reason: String) {
    guard let url = URL(string: baseURLText) else {
      streamState = "后端地址无效"
      return
    }
    debugLog(
      "connectStream requested reason=\(reason) afterSeq=\(afterSeq) hadTask=\(streamTask == nil ? "false" : "true") current=\(currentSessionId ?? "nil") awaiting=\(isAwaitingSentSession) open=\(isStreamOpen)"
    )
    streamTask?.cancel()
    isStreamOpen = false
    streamTask = Task { [baseURLText] in
      var nextSeq = afterSeq
      while !Task.isCancelled {
        await MainActor.run {
          if baseURLText == self.baseURLText {
            self.streamState = "SSE 连接中"
            self.debugLog("connectStream connecting reason=\(reason) afterSeq=\(nextSeq) baseURL=\(baseURLText)")
          }
        }
        do {
          try await SSEClient(baseURL: url).read(
            afterSeq: nextSeq,
            onOpen: {
              await MainActor.run {
                if baseURLText == self.baseURLText {
                  self.streamState = nextSeq == 0 ? "SSE 已连接" : "SSE 已重连 #\(nextSeq)"
                  self.markStreamOpen()
                  self.debugLog("connectStream opened reason=\(reason) afterSeq=\(nextSeq)")
                }
              }
            },
            onEvent: { event in
              await MainActor.run {
                handle(event)
                nextSeq = lastSeq
              }
            }
          )
          await MainActor.run {
            if baseURLText == self.baseURLText {
              self.isStreamOpen = false
              self.streamState = "SSE 重连中"
              self.debugLog("connectStream ended reason=\(reason) nextSeq=\(nextSeq)")
            }
          }
        } catch {
          await MainActor.run {
            if baseURLText == self.baseURLText {
              self.isStreamOpen = false
              if Task.isCancelled || (error as NSError).code == NSURLErrorCancelled {
                self.streamState = "SSE 已关闭"
                self.debugLog("connectStream cancelled reason=\(reason) nextSeq=\(nextSeq)")
              } else {
                self.streamState = "SSE 重连中"
                self.errorMessage = "SSE 连接断开，正在重连：\(self.readableConnectionError(error))"
                self.debugLog("connectStream error reason=\(reason) nextSeq=\(nextSeq) error=\(self.readableConnectionError(error))")
              }
            }
          }
        }
        if !Task.isCancelled {
          try? await Task.sleep(for: .milliseconds(1200))
        }
      }
    }
  }

  private func handle(_ event: StreamEvent) {
    let activeSessionId = currentSessionId
    debugLog(
      "event received seq=\(event.seq) type=\(event.eventType) eventSession=\(event.sessionId ?? "nil") current=\(activeSessionId ?? "nil") awaiting=\(isAwaitingSentSession)"
    )
    if isAwaitingSentSession {
      guard event.eventType == "session_started" else {
        debugLog("event filtered awaiting-new-session type=\(event.eventType) seq=\(event.seq)")
        return
      }
      if let eventSessionId = event.sessionId {
        currentSessionId = eventSessionId
        isAwaitingSentSession = false
        debugLog("event bound new session=\(eventSessionId) seq=\(event.seq)")
      } else {
        debugLog("event filtered missing-session type=\(event.eventType) seq=\(event.seq)")
        return
      }
    } else if let activeSessionId, let eventSessionId = event.sessionId, eventSessionId != activeSessionId {
      debugLog("event filtered session-mismatch current=\(activeSessionId) event=\(eventSessionId) seq=\(event.seq)")
      return
    } else if activeSessionId == nil {
      guard event.eventType == "session_started", let eventSessionId = event.sessionId else {
        debugLog("event filtered unbound type=\(event.eventType) seq=\(event.seq)")
        return
      }
      // 与 Web 保持一致：只有 session_started 可以在空会话状态下建立新绑定，避免旧会话重放事件误绑定。
      currentSessionId = eventSessionId
      debugLog("event bound session=\(eventSessionId) seq=\(event.seq)")
    }

    lastSeq = max(lastSeq, event.seq)

    switch event.eventType {
    case "llm_delta":
      liveDelta += event.data["text"]?.stringValue ?? ""
      debugLog("llm_delta applied liveDeltaCount=\(liveDelta.count)")
    case "llm_reasoning_delta":
      liveReasoningDelta += event.data["text"]?.stringValue ?? ""
      debugLog("llm_reasoning_delta applied liveReasoningCount=\(liveReasoningDelta.count)")
    case "user_message_created":
      if let message = decodeMessage(from: event.data["message"]) {
        upsert(message)
        debugLog("user_message_created applied messages=\(messages.count)")
      } else {
        debugLog("user_message_created decode failed seq=\(event.seq)")
      }
    case "assistant_message_completed":
      if let message = decodeMessage(from: event.data["message"]) {
        liveDelta = ""
        liveReasoningDelta = ""
        upsert(message)
        debugLog("assistant_message_completed applied messages=\(messages.count)")
      } else {
        debugLog("assistant_message_completed decode failed seq=\(event.seq)")
      }
    case "session_started", "session_title_updated", "session_status_changed", "session_finished", "session_failed", "loop_finished":
      Task { await refreshStatusAndSessions() }
    default:
      break
    }
  }

  private func decodeMessage(from value: JSONValue?) -> MessageRecord? {
    guard let value else {
      return nil
    }
    return try? JSONDecoder().decode(MessageRecord.self, from: JSONEncoder().encode(value))
  }

  private func upsert(_ message: MessageRecord) {
    if let index = messages.firstIndex(where: { $0.id == message.id }) {
      messages[index] = message
    } else {
      messages.append(message)
    }
  }

  private func scheduleSSEDiagnostic(sessionId: String?, seqBeforeSend: Int) {
    pendingSSEDiagnosticTask?.cancel()
    pendingSSEDiagnosticTask = Task { [sessionId, seqBeforeSend] in
      try? await Task.sleep(for: .seconds(3))
      await MainActor.run {
        if Task.isCancelled {
          return
        }
        if self.lastSeq == seqBeforeSend {
          self.debugLog(
            "SSE no event after send session=\(sessionId ?? "nil") lastSeqBefore=\(seqBeforeSend) lastSeqNow=\(self.lastSeq) streamOpen=\(self.isStreamOpen) status=\(self.status?.status ?? "nil") messages=\(self.messages.count) current=\(self.currentSessionId ?? "nil") awaiting=\(self.isAwaitingSentSession)"
          )
        } else {
          self.debugLog(
            "SSE event observed after send session=\(sessionId ?? "nil") lastSeqBefore=\(seqBeforeSend) lastSeqNow=\(self.lastSeq) messages=\(self.messages.count)"
          )
        }
      }
    }
  }

  private func waitForStreamOpen(timeout: Duration) async throws {
    if isStreamOpen {
      return
    }
    let waiterId = UUID()
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        if isStreamOpen {
          continuation.resume()
          return
        }
        streamOpenWaiters[waiterId] = continuation
        Task {
          try? await Task.sleep(for: timeout)
          await MainActor.run {
            if let continuation = self.streamOpenWaiters.removeValue(forKey: waiterId) {
              self.debugLog("stream ready timeout")
              continuation.resume(throwing: StreamReadyError.timeout)
            }
          }
        }
      }
    } onCancel: {
      Task { @MainActor in
        if let continuation = self.streamOpenWaiters.removeValue(forKey: waiterId) {
          continuation.resume(throwing: CancellationError())
        }
      }
    }
  }

  private func markStreamOpen() {
    isStreamOpen = true
    let waiters = streamOpenWaiters
    streamOpenWaiters.removeAll()
    for continuation in waiters.values {
      continuation.resume()
    }
  }

  private func debugLog(_ message: String) {
#if DEBUG
    logger.debug("\(message, privacy: .public)")
#endif
  }

  private func applySelection(config: ConfigResponse?, status: StatusResponse?) {
    let providerIds = Set(config?.activatedProviders.map(\.provider) ?? [])
    if let statusProvider = status?.provider, providerIds.isEmpty || providerIds.contains(statusProvider) {
      selectedProvider = statusProvider
    } else if selectedProvider.isEmpty, let first = config?.activatedProviders.first {
      selectedProvider = first.provider
    }

    let models = config?.activatedProviders.first(where: { $0.provider == selectedProvider })?.models ?? []
    if let statusModel = status?.model, models.contains(statusModel) {
      selectedModel = statusModel
    } else if !models.contains(selectedModel) {
      selectedModel = models.first ?? ""
    }

    if let agent = status?.agentName, !agent.isEmpty {
      selectedAgent = agent
    } else if selectedAgent.isEmpty {
      selectedAgent = config?.agents.first ?? "build"
    }

    if let thinking = status?.thinkingValue, !thinking.isEmpty {
      selectedThinking = thinking
    } else {
      normalizeThinkingSelection()
    }
  }

  private func normalizeThinkingSelection() {
    let options = thinkingOptions
    if options.isEmpty {
      selectedThinking = ""
    } else if !options.contains(selectedThinking) {
      selectedThinking = options.first ?? ""
    }
  }

  private func makeClient() -> CodePilotAPIClient? {
    guard let url = URL(string: normalizedBaseURLText) else {
      return nil
    }
    return CodePilotAPIClient(baseURL: url)
  }

  private var normalizedBaseURLText: String {
    var value = baseURLText.trimmingCharacters(in: .whitespacesAndNewlines)
    if !value.contains("://") {
      value = "http://\(value)"
    }
    while value.last == "/" {
      value.removeLast()
    }
    return value
  }

  private func readable(_ error: Error) -> String {
    if let localized = error as? LocalizedError, let description = localized.errorDescription {
      return description
    }
    return error.localizedDescription
  }

  private func readableConnectionError(_ error: Error) -> String {
    let message = readable(error)
    guard usesLoopbackHost else {
      return message
    }
    return "\(message)。如果正在真机上运行，127.0.0.1/localhost 指向手机本机，请在 Settings 中改用 Mac 的 Wi-Fi IP，例如 http://<Mac Wi-Fi IP>:8000。"
  }

  private var usesLoopbackHost: Bool {
    guard let host = URL(string: normalizedBaseURLText)?.host?.lowercased() else {
      return false
    }
    return host == "127.0.0.1" || host == "localhost" || host == "::1"
  }
}

private enum StreamReadyError: LocalizedError {
  case timeout

  var errorDescription: String? {
    "SSE 连接超时，未发送任务"
  }
}
