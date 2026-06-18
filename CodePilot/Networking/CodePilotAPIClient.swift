import Foundation

struct CodePilotAPIClient {
  var baseURL: URL
  var session: URLSession = .shared

  func config() async throws -> ConfigResponse {
    try await get("/api/config")
  }

  func status() async throws -> StatusResponse {
    try await get("/api/session/status")
  }

  func replay() async throws -> ReplayResponse {
    try await get("/api/session/replay")
  }

  func sessions() async throws -> SessionsResponse {
    try await get("/api/sessions")
  }

  func schedules() async throws -> SchedulesResponse {
    try await get("/api/schedules")
  }

  func scheduleRuns() async throws -> ScheduleRunsResponse {
    try await get("/api/schedule-runs")
  }

  func loadSession(_ sessionId: String) async throws -> LoadSessionResponse {
    try await post("/api/session/load", body: ["session_id": JSONValue.string(sessionId)])
  }

  func send(_ input: GatewayInput) async throws -> SessionInputResponse {
    try await post("/api/session/input", body: input)
  }

  func stop() async throws {
    let input = GatewayInput(
      type: "stop",
      sessionId: nil,
      content: nil,
      agentName: nil,
      provider: nil,
      model: nil,
      metadata: [:]
    )
    let _: SessionInputResponse = try await send(input)
  }

  func updateScheduleEnabled(taskId: String, enabled: Bool) async throws -> SchedulesResponse {
    let _: EmptyResponse = try await patch("/api/schedules/\(taskId)", body: ScheduleEnabledPatch(enabled: enabled))
    return try await schedules()
  }

  private func get<T: Decodable>(_ path: String) async throws -> T {
    let request = URLRequest(url: url(path))
    return try await perform(request)
  }

  private func post<T: Decodable, Body: Encodable>(_ path: String, body: Body) async throws -> T {
    var request = URLRequest(url: url(path))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(body)
    return try await perform(request)
  }

  private func patch<T: Decodable, Body: Encodable>(_ path: String, body: Body) async throws -> T {
    var request = URLRequest(url: url(path))
    request.httpMethod = "PATCH"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(body)
    return try await perform(request)
  }

  private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
    let (data, response) = try await session.data(for: request)
    guard let httpResponse = response as? HTTPURLResponse else {
      throw APIError.invalidResponse
    }
    guard (200..<300).contains(httpResponse.statusCode) else {
      let detail = String(data: data, encoding: .utf8) ?? "HTTP \(httpResponse.statusCode)"
      throw APIError.requestFailed(detail)
    }
    if T.self == EmptyResponse.self {
      return EmptyResponse() as! T
    }
    return try JSONDecoder().decode(T.self, from: data)
  }

  private func url(_ path: String) -> URL {
    baseURL.appending(path: path)
  }
}

struct EmptyResponse: Decodable {}

enum APIError: LocalizedError {
  case invalidBaseURL
  case invalidResponse
  case requestFailed(String)

  var errorDescription: String? {
    switch self {
    case .invalidBaseURL:
      return "后端地址无效"
    case .invalidResponse:
      return "后端响应无效"
    case .requestFailed(let detail):
      return detail
    }
  }
}
