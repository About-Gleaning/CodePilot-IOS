import Foundation

struct SSEClient {
  let baseURL: URL
  var session: URLSession = .shared

  func stream(
    afterSeq: Int,
    onOpen: (@Sendable () async -> Void)? = nil
  ) -> AsyncThrowingStream<StreamEvent, Error> {
    AsyncThrowingStream { continuation in
      let task = Task {
        do {
          var components = URLComponents(url: baseURL.appending(path: "/api/session/stream"), resolvingAgainstBaseURL: false)
          components?.queryItems = [URLQueryItem(name: "after_seq", value: String(afterSeq))]
          guard let url = components?.url else {
            throw APIError.invalidBaseURL
          }
          var request = URLRequest(url: url)
          request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
          let (bytes, response) = try await session.bytes(for: request)
          guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
          }
          await onOpen?()

          var frame = SSEFrame()
          for try await line in bytes.lines {
            try Task.checkCancellation()
            if line.isEmpty {
              if let event = frame.decodeEvent() {
                continuation.yield(event)
              }
              frame = SSEFrame()
              continue
            }
            if line.hasPrefix(":") {
              continue
            }
            frame.append(line)
          }
          continuation.finish()
        } catch is CancellationError {
          continuation.finish()
        } catch {
          continuation.finish(throwing: error)
        }
      }

      continuation.onTermination = { _ in
        task.cancel()
      }
    }
  }
}

private struct SSEFrame {
  var id: String?
  var event: String?
  var dataLines: [String] = []

  mutating func append(_ line: String) {
    if line.hasPrefix("id:") {
      id = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
      return
    }
    if line.hasPrefix("event:") {
      event = String(line.dropFirst(6)).trimmingCharacters(in: .whitespaces)
      return
    }
    if line.hasPrefix("data:") {
      dataLines.append(String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces))
    }
  }

  func decodeEvent() -> StreamEvent? {
    guard !dataLines.isEmpty else {
      return nil
    }
    let data = dataLines.joined(separator: "\n")
    guard let bytes = data.data(using: .utf8) else {
      return nil
    }
    return try? JSONDecoder().decode(StreamEvent.self, from: bytes)
  }
}
