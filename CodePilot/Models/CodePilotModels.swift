import Foundation

struct ConfigResponse: Decodable {
  let workspaceId: String
  let workspacePath: String
  let codepilotHome: String
  let activatedProviders: [ProviderOption]
  let agents: [String]

  enum CodingKeys: String, CodingKey {
    case workspaceId = "workspace_id"
    case workspacePath = "workspace_path"
    case codepilotHome = "codepilot_home"
    case activatedProviders = "activated_providers"
    case agents
  }
}

struct ProviderOption: Decodable, Identifiable, Hashable {
  let provider: String
  let label: String
  let models: [String]
  let modelCapabilities: [String: ModelCapability]?

  var id: String { provider }

  enum CodingKeys: String, CodingKey {
    case provider
    case label
    case models
    case modelCapabilities = "model_capabilities"
  }
}

struct ModelCapability: Decodable, Hashable {
  let thinking: ThinkingCapability?
}

struct ThinkingCapability: Decodable, Hashable {
  let kind: String
  let allowedValues: [String]
  let defaultValue: String

  enum CodingKeys: String, CodingKey {
    case kind
    case allowedValues = "allowed_values"
    case defaultValue = "default_value"
  }
}

struct StatusResponse: Decodable {
  let workspaceId: String
  let workspacePath: String
  let sessionId: String?
  let status: String
  let agentName: String
  let provider: String?
  let model: String?
  let thinkingEnabled: Bool
  let thinkingValue: String?

  enum CodingKeys: String, CodingKey {
    case workspaceId = "workspace_id"
    case workspacePath = "workspace_path"
    case sessionId = "session_id"
    case status
    case agentName = "agent_name"
    case provider
    case model
    case thinkingEnabled = "thinking_enabled"
    case thinkingValue = "thinking_value"
  }
}

struct ReplayResponse: Decodable {
  let session: JSONValue?
  let messages: [MessageRecord]
  let records: [JSONValue]?
}

struct SessionsResponse: Decodable {
  let sessions: [SessionSummary]
}

struct SessionInputResponse: Decodable {
  let ok: Bool
  let session: SessionInputSession?
}

struct SessionInputSession: Decodable {
  let sessionId: String

  enum CodingKeys: String, CodingKey {
    case sessionId = "session_id"
  }
}

struct SessionSummary: Decodable, Identifiable {
  let sessionId: String
  let title: String?
  let createdAt: String
  let updatedAt: String
  let status: String
  let agentName: String
  let provider: String?
  let model: String?
  let messageCount: Int
  let preview: String

  var id: String { sessionId }

  enum CodingKeys: String, CodingKey {
    case sessionId = "session_id"
    case title
    case createdAt = "created_at"
    case updatedAt = "updated_at"
    case status
    case agentName = "agent_name"
    case provider
    case model
    case messageCount = "message_count"
    case preview
  }
}

struct LoadSessionResponse: Decodable {
  let ok: Bool
  let session: JSONValue?
  let messages: [MessageRecord]
  let records: [JSONValue]?
}

struct MessageRecord: Decodable, Identifiable, Equatable {
  let info: MessageInfo?
  let parts: [MessagePart]

  var id: String { info?.id ?? UUID().uuidString }
  var role: String { info?.role ?? "assistant" }
}

struct MessageInfo: Decodable, Equatable {
  let id: String?
  let sessionId: String?
  let role: String?
  let agent: String?
  let agentKind: String?
  let contextId: String?
  let tokens: TokenUsage?

  enum CodingKeys: String, CodingKey {
    case id
    case sessionId = "session_id"
    case role
    case agent
    case agentKind = "agent_kind"
    case contextId = "context_id"
    case tokens
  }
}

struct TokenUsage: Decodable, Equatable {
  let input: Int?
  let output: Int?
  let reasoning: Int?
  let cache: TokenCacheUsage?
}

struct TokenCacheUsage: Decodable, Equatable {
  let read: Int?
  let write: Int?
}

struct TokenSummary: Equatable {
  let input: Int
  let output: Int
  let reasoning: Int
  let cacheRead: Int

  var total: Int {
    input + output + reasoning
  }

  var cacheHitRate: Double {
    guard input > 0 else { return 0 }
    return min(Double(cacheRead) / Double(input), 1)
  }
}

struct MessagePart: Decodable, Equatable {
  let type: String?
  let text: String?
  let tool: String?
  let callId: String?
  let state: ToolState?
  let raw: JSONValue

  enum CodingKeys: String, CodingKey {
    case type
    case text
    case tool
    case callId = "call_id"
    case state
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    type = try container.decodeIfPresent(String.self, forKey: .type)
    text = try container.decodeIfPresent(String.self, forKey: .text)
    tool = try container.decodeIfPresent(String.self, forKey: .tool)
    callId = try container.decodeIfPresent(String.self, forKey: .callId)
    state = try container.decodeIfPresent(ToolState.self, forKey: .state)
    raw = (try? JSONValue(from: decoder)) ?? .object([:])
  }
}

struct ToolState: Decodable, Equatable {
  let status: String?
  let input: JSONValue?
  let output: JSONValue?
  let error: JSONValue?
  let raw: String?
  let title: String?
}

struct StreamEvent: Decodable, Identifiable {
  let seq: Int
  let eventId: String
  let eventType: String
  let sessionId: String?
  let createdAt: String
  let data: [String: JSONValue]

  var id: Int { seq }

  enum CodingKeys: String, CodingKey {
    case seq
    case eventId = "event_id"
    case eventType = "event_type"
    case sessionId = "session_id"
    case createdAt = "created_at"
    case data
  }
}

struct GatewayInput: Encodable {
  let type: String
  let sessionId: String?
  let content: String?
  let agentName: String?
  let provider: String?
  let model: String?
  let metadata: [String: JSONValue]

  enum CodingKeys: String, CodingKey {
    case type
    case sessionId = "session_id"
    case content
    case agentName = "agent_name"
    case provider
    case model
    case metadata
  }
}

struct SchedulesResponse: Decodable {
  let schedules: [ScheduleTask]
}

struct ScheduleRunsResponse: Decodable {
  let active: [ScheduleRun]
  let recent: [ScheduleRun]
}

struct ScheduleTask: Decodable, Identifiable, Equatable {
  let id: String
  let name: String
  let prompt: String
  let agentName: String
  let provider: String
  let model: String
  let trigger: ScheduleTrigger
  let workingDir: String
  let enabled: Bool
  let nextRunAt: String?
  let lastRunAt: String?

  enum CodingKeys: String, CodingKey {
    case id
    case name
    case prompt
    case agentName = "agent_name"
    case provider
    case model
    case trigger
    case workingDir = "working_dir"
    case enabled
    case nextRunAt = "next_run_at"
    case lastRunAt = "last_run_at"
  }
}

struct ScheduleTrigger: Decodable, Equatable {
  let kind: String
  let runAt: String?
  let intervalSeconds: Int?
  let timeOfDay: String?
  let dayOfWeek: Int?
  let timezone: String?

  enum CodingKeys: String, CodingKey {
    case kind
    case runAt = "run_at"
    case intervalSeconds = "interval_seconds"
    case timeOfDay = "time_of_day"
    case dayOfWeek = "day_of_week"
    case timezone
  }
}

struct ScheduleRun: Decodable, Identifiable, Equatable {
  let id: String
  let taskId: String
  let taskName: String
  let sessionId: String?
  let status: String
  let scheduledAt: String
  let startedAt: String?
  let finishedAt: String?
  let pid: Int?
  let workingDir: String
  let error: String?
  let summary: String?

  enum CodingKeys: String, CodingKey {
    case id
    case taskId = "task_id"
    case taskName = "task_name"
    case sessionId = "session_id"
    case status
    case scheduledAt = "scheduled_at"
    case startedAt = "started_at"
    case finishedAt = "finished_at"
    case pid
    case workingDir = "working_dir"
    case error
    case summary
  }
}

struct ScheduleEnabledPatch: Encodable {
  let enabled: Bool
}

enum JSONValue: Codable, Equatable, Hashable {
  case string(String)
  case number(Double)
  case bool(Bool)
  case object([String: JSONValue])
  case array([JSONValue])
  case null

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if container.decodeNil() {
      self = .null
    } else if let value = try? container.decode(Bool.self) {
      self = .bool(value)
    } else if let value = try? container.decode(Double.self) {
      self = .number(value)
    } else if let value = try? container.decode(String.self) {
      self = .string(value)
    } else if let value = try? container.decode([JSONValue].self) {
      self = .array(value)
    } else {
      self = .object(try container.decode([String: JSONValue].self))
    }
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case .string(let value):
      try container.encode(value)
    case .number(let value):
      try container.encode(value)
    case .bool(let value):
      try container.encode(value)
    case .object(let value):
      try container.encode(value)
    case .array(let value):
      try container.encode(value)
    case .null:
      try container.encodeNil()
    }
  }

  var stringValue: String? {
    if case .string(let value) = self { return value }
    return nil
  }

  var objectValue: [String: JSONValue]? {
    if case .object(let value) = self { return value }
    return nil
  }

  var numberValue: Double? {
    if case .number(let value) = self { return value }
    return nil
  }

  var prettyString: String {
    switch self {
    case .string(let value):
      return value
    case .number(let value):
      return String(value)
    case .bool(let value):
      return value ? "true" : "false"
    case .null:
      return "null"
    case .array, .object:
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
      guard let data = try? encoder.encode(self), let text = String(data: data, encoding: .utf8) else {
        return String(describing: self)
      }
      return text
    }
  }
}
