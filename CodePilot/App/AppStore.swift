import Foundation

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
  @Published var events: [StreamEvent] = []
  @Published var sessions: [SessionSummary] = []
  @Published var liveDelta = ""
  @Published var liveReasoningDelta = ""
  @Published var prompt = ""
  @Published var selectedProvider = ""
  @Published var selectedModel = ""
  @Published var selectedAgent = "build"
  @Published var selectedThinking = ""
  @Published var isLoading = false
  @Published var streamState = "未连接"
  @Published var errorMessage: String?

  private var streamTask: Task<Void, Never>?
  private var lastSeq = 0
  private var currentSessionId: String?
  private var isAwaitingSentSession = false

  init() {
    baseURLText = UserDefaults.standard.string(forKey: "CodePilotBaseURL") ?? "http://127.0.0.1:8000"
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
    await refreshAll()
  }

  func refreshAll() async {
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
      messages = nextStatus.sessionId == nil ? [] : nextReplay.messages
      events = []
      liveDelta = ""
      liveReasoningDelta = ""
      errorMessage = nil
      streamState = "正在连接"
      connectStream(afterSeq: 0)
    } catch {
      errorMessage = readableConnectionError(error)
    }
  }

  func sendPrompt() async {
    guard canSend, let client = makeClient() else {
      return
    }
    let content = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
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
      ensureStreamConnected()
      prepareForSentSession()
      try await client.send(input)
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

  func newSession() {
    streamTask?.cancel()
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
    events = []
    liveDelta = ""
    liveReasoningDelta = ""
    lastSeq = 0
    streamState = "正在连接"
    connectStream(afterSeq: 0)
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
      messages = replay.messages
      events = []
      liveDelta = ""
      liveReasoningDelta = ""
      lastSeq = 0
      applySelection(config: config, status: nextStatus)
      streamState = "正在连接"
      connectStream(afterSeq: 0)
      await refreshStatusAndSessions()
    } catch {
      errorMessage = readableConnectionError(error)
    }
  }

  func saveBaseURLAndReconnect() async {
    streamTask?.cancel()
    isAwaitingSentSession = false
    baseURLText = normalizedBaseURLText
    lastSeq = 0
    await refreshAll()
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

  private func ensureStreamConnected() {
    if streamTask == nil {
      streamState = "正在连接"
      connectStream(afterSeq: lastSeq)
    }
  }

  private func prepareForSentSession() {
    isAwaitingSentSession = true
    currentSessionId = nil
    messages = []
    events = []
    liveDelta = ""
    liveReasoningDelta = ""
  }

  private func connectStream(afterSeq: Int) {
    guard let url = URL(string: baseURLText) else {
      streamState = "后端地址无效"
      return
    }
    streamTask?.cancel()
    streamTask = Task { [baseURLText] in
      var nextSeq = afterSeq
      while !Task.isCancelled {
        await MainActor.run {
          if baseURLText == self.baseURLText {
            self.streamState = "SSE 连接中"
          }
        }
        let stream = SSEClient(baseURL: url).stream(afterSeq: nextSeq) {
          await MainActor.run {
            if baseURLText == self.baseURLText {
              self.streamState = nextSeq == 0 ? "SSE 已连接" : "SSE 已重连 #\(nextSeq)"
            }
          }
        }
        do {
          for try await event in stream {
            await MainActor.run {
              handle(event)
              nextSeq = lastSeq
            }
          }
        } catch {
          await MainActor.run {
            if baseURLText == self.baseURLText {
              self.streamState = "SSE 重连中"
              self.errorMessage = "SSE 连接断开，正在重连：\(self.readableConnectionError(error))"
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
    if isAwaitingSentSession {
      if let eventSessionId = event.sessionId {
        currentSessionId = eventSessionId
        isAwaitingSentSession = false
      } else {
        return
      }
    } else if let activeSessionId, let eventSessionId = event.sessionId, eventSessionId != activeSessionId {
      return
    } else if activeSessionId == nil {
      guard let eventSessionId = event.sessionId else {
        return
      }
      // 新会话首包可能不是 session_started，先绑定会话再处理当前事件，避免丢掉首条消息或首段流式输出。
      currentSessionId = eventSessionId
    }

    lastSeq = max(lastSeq, event.seq)
    if keyEventTypes.contains(event.eventType) {
      events.append(event)
      if events.count > 200 {
        events.removeFirst(events.count - 200)
      }
    }

    switch event.eventType {
    case "llm_delta":
      liveDelta += event.data["text"]?.stringValue ?? ""
    case "llm_reasoning_delta":
      liveReasoningDelta += event.data["text"]?.stringValue ?? ""
    case "user_message_created":
      if let message = decodeMessage(from: event.data["message"]) {
        upsert(message)
      }
    case "assistant_message_completed":
      if let message = decodeMessage(from: event.data["message"]) {
        liveDelta = ""
        liveReasoningDelta = ""
        upsert(message)
      }
    case "session_started", "session_title_updated", "session_status_changed", "session_finished", "session_failed":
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

private let keyEventTypes: Set<String> = [
  "session_started",
  "session_title_updated",
  "session_status_changed",
  "session_finished",
  "session_failed",
  "user_message_created",
  "assistant_message_completed",
  "tool_call_started",
  "tool_call_finished",
  "tool_call_failed",
  "context_compacted",
  "human_approval_required",
  "human_approval_resolved",
  "human_question_required",
  "human_question_resolved",
  "error",
]
