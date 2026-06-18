import Foundation

// MARK: - 调试用模型构造器
//
// 由于 CodePilotModels 中的类型均为 Decodable-only，
// 此文件在 DEBUG 模式下提供手动初始化器，使 #Preview 代码可以直接构造示例数据。
// 生产编译时此文件不被包含，不影响运行时行为。

#if DEBUG

extension ConfigResponse {
  init(
    workspaceId: String = "ws-debug",
    workspacePath: String,
    codepilotHome: String,
    activatedProviders: [ProviderOption],
    agents: [String]
  ) {
    self.workspaceId = workspaceId
    self.workspacePath = workspacePath
    self.codepilotHome = codepilotHome
    self.activatedProviders = activatedProviders
    self.agents = agents
  }
}

extension ProviderOption {
  init(provider: String, label: String, models: [String]) {
    self.provider = provider
    self.label = label
    self.models = models
    self.modelCapabilities = nil
  }
}

extension StatusResponse {
  init(
    workspaceId: String = "ws-debug",
    workspacePath: String,
    sessionId: String? = nil,
    status: String,
    agentName: String,
    provider: String? = nil,
    model: String? = nil,
    thinkingEnabled: Bool = false,
    thinkingValue: String? = nil
  ) {
    self.workspaceId = workspaceId
    self.workspacePath = workspacePath
    self.sessionId = sessionId
    self.status = status
    self.agentName = agentName
    self.provider = provider
    self.model = model
    self.thinkingEnabled = thinkingEnabled
    self.thinkingValue = thinkingValue
  }
}

extension SessionSummary {
  init(
    sessionId: String,
    title: String?,
    preview: String,
    status: String,
    agentName: String,
    model: String?,
    createdAt: String = "",
    updatedAt: String
  ) {
    self.sessionId = sessionId
    self.title = title
    self.createdAt = createdAt
    self.updatedAt = updatedAt
    self.status = status
    self.agentName = agentName
    self.provider = nil
    self.model = model
    self.messageCount = 0
    self.preview = preview
  }
}

extension StreamEvent {
  init(
    seq: Int,
    eventType: String,
    sessionId: String? = nil,
    data: [String: JSONValue] = [:],
    createdAt: String
  ) {
    self.seq = seq
    self.eventId = "evt-\(seq)"
    self.eventType = eventType
    self.sessionId = sessionId
    self.createdAt = createdAt
    self.data = data
  }
}

extension MessageRecord {
  init(
    id: String,
    role: String,
    info: MessageInfo? = nil,
    parts: [MessagePart]
  ) {
    self.info = info ?? MessageInfo(
      id: id,
      sessionId: nil,
      role: role,
      agent: nil,
      agentKind: nil,
      contextId: nil,
      tokens: nil
    )
    self.parts = parts
  }
}

extension MessageInfo {
  init(
    id: String? = nil,
    sessionId: String? = nil,
    role: String? = nil,
    agent: String? = nil,
    agentKind: String? = nil,
    contextId: String? = nil
  ) {
    self.id = id
    self.sessionId = sessionId
    self.role = role
    self.agent = agent
    self.agentKind = agentKind
    self.contextId = contextId
  }
}

extension MessagePart {
  init(
    type: String? = nil,
    text: String? = nil,
    tool: String? = nil,
    callId: String? = nil,
    state: ToolState? = nil
  ) {
    self.type = type
    self.text = text
    self.tool = tool
    self.callId = callId
    self.state = state
    self.raw = .object([:])
  }
}

extension ToolState {
  init(
    status: String? = nil,
    input: JSONValue? = nil,
    output: JSONValue? = nil,
    error: JSONValue? = nil
  ) {
    self.status = status
    self.input = input
    self.output = output
    self.error = error
    self.raw = nil
    self.title = nil
  }
}

// MARK: - 在调试预览上下文中将 ToolState 重命名为 MessagePartState

/// 为预览代码提供便捷的类型别名（原模型中的 `ToolState`）
typealias MessagePartState = ToolState

#endif
