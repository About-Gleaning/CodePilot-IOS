import Foundation
#if DEBUG
import OSLog
#endif

struct SSEClient {
  let baseURL: URL
  var session: URLSession = .shared
#if DEBUG
  private let logger = Logger(subsystem: "CodePilot", category: "SSEClient")
#endif

  func read(
    afterSeq: Int,
    onOpen: (@Sendable () async -> Void)? = nil,
    onEvent: @Sendable (StreamEvent) async -> Void
  ) async throws {
    var components = URLComponents(url: baseURL.appending(path: "/api/session/stream"), resolvingAgainstBaseURL: false)
    components?.queryItems = [URLQueryItem(name: "after_seq", value: String(afterSeq))]
    guard let url = components?.url else {
      throw APIError.invalidBaseURL
    }
#if DEBUG
    logger.debug("open stream afterSeq=\(afterSeq) url=\(url.absoluteString, privacy: .public)")
#endif
    var request = URLRequest(url: url)
    request.timeoutInterval = .infinity
    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
    request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")

    let (bytes, response) = try await session.bytes(for: request)
    guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
      throw APIError.invalidResponse
    }
#if DEBUG
    logger.debug(
      "stream response status=\(httpResponse.statusCode) contentType=\(httpResponse.value(forHTTPHeaderField: "content-type") ?? "nil", privacy: .public) cacheControl=\(httpResponse.value(forHTTPHeaderField: "cache-control") ?? "nil", privacy: .public) transferEncoding=\(httpResponse.value(forHTTPHeaderField: "transfer-encoding") ?? "nil", privacy: .public)"
    )
#endif
    await onOpen?()

    var frame = SSEFrame()
    var rawLineCount = 0
    for try await line in bytes.lines {
      try Task.checkCancellation()
      rawLineCount += 1
      // 心跳/注释行。检查是否有待刷新的业务事件（如 session_finished），
      // 因为心跳之后可能长时间没有新的 id: 行，必须在此处触发刷新。
      if line.hasPrefix(":") {
        if !frame.dataLines.isEmpty {
#if DEBUG
          logger.debug(
            "sse frame boundary (comment-triggered) lines=\(rawLineCount) id=\(frame.id ?? "nil", privacy: .public) event=\(frame.event ?? "nil", privacy: .public) dataBytes=\(frame.dataByteCount)"
          )
#endif
          if let event = frame.decodeEvent() {
#if DEBUG
            logger.debug("decoded event seq=\(event.seq) type=\(event.eventType, privacy: .public) session=\(event.sessionId ?? "nil", privacy: .public)")
#endif
            await onEvent(event)
          }
          frame = SSEFrame()
        }
#if DEBUG
        logger.debug("sse heartbeat/comment line bytes=\(line.utf8.count)")
#endif
        continue
      }
      // 核心修复：后端的 _to_sse() 为每个事件都输出 id: 行。
      // 当读到新的 id: 行且当前帧已有 data 时，说明上一个事件的数据已经完整接收，
      // 应立即解码回调，避免多个事件的 data 累积导致 JSON 解码失败。
      // 这比依赖空行（\n\n）更可靠，因为 URLSession.AsyncBytes.lines 在 chunked
      // transfer encoding 下可能不会为连续换行符产生空字符串元素。
      if line.hasPrefix("id:") {
#if DEBUG
        logger.debug("sse raw id line bytes=\(line.utf8.count)")
#endif
        if !frame.dataLines.isEmpty {
#if DEBUG
          logger.debug(
            "sse frame boundary (id-triggered) lines=\(rawLineCount) id=\(frame.id ?? "nil", privacy: .public) event=\(frame.event ?? "nil", privacy: .public) dataBytes=\(frame.dataByteCount)"
          )
#endif
          if let event = frame.decodeEvent() {
#if DEBUG
            logger.debug("decoded event seq=\(event.seq) type=\(event.eventType, privacy: .public) session=\(event.sessionId ?? "nil", privacy: .public)")
#endif
            await onEvent(event)
          }
          frame = SSEFrame()
        }
        frame.append(line)
        continue
      }
      // 保留空行检测作为补充（向后兼容，部分场景下空行仍可能被产生）
      if line.isEmpty {
#if DEBUG
        logger.debug(
          "sse frame boundary (empty-line) lines=\(rawLineCount) id=\(frame.id ?? "nil", privacy: .public) event=\(frame.event ?? "nil", privacy: .public) dataBytes=\(frame.dataByteCount)"
        )
#endif
        if !frame.dataLines.isEmpty, let event = frame.decodeEvent() {
#if DEBUG
          logger.debug("decoded event seq=\(event.seq) type=\(event.eventType, privacy: .public) session=\(event.sessionId ?? "nil", privacy: .public)")
#endif
          await onEvent(event)
        }
        frame = SSEFrame()
        continue
      }
#if DEBUG
      if line.hasPrefix("event:") {
        logger.debug("sse raw event line bytes=\(line.utf8.count)")
      } else if line.hasPrefix("data:") {
        logger.debug("sse raw data line bytes=\(line.utf8.count)")
      } else {
        logger.debug("sse raw unknown line bytes=\(line.utf8.count)")
      }
#endif
      frame.append(line)
    }
    // 流正常结束时，刷新最后一个未完成的帧
    if !frame.dataLines.isEmpty {
#if DEBUG
      logger.debug(
        "sse frame boundary (stream-end) id=\(frame.id ?? "nil", privacy: .public) event=\(frame.event ?? "nil", privacy: .public) dataBytes=\(frame.dataByteCount)"
      )
#endif
      if let event = frame.decodeEvent() {
#if DEBUG
        logger.debug("decoded event seq=\(event.seq) type=\(event.eventType, privacy: .public) session=\(event.sessionId ?? "nil", privacy: .public)")
#endif
        await onEvent(event)
      }
    }
#if DEBUG
    logger.debug("stream ended by server")
#endif
  }
}

private struct SSEFrame {
  var id: String?
  var event: String?
  var dataLines: [String] = []

  var dataByteCount: Int {
    dataLines.reduce(0) { $0 + $1.utf8.count }
  }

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
    do {
      return try JSONDecoder().decode(StreamEvent.self, from: bytes)
    } catch {
#if DEBUG
      let logger = Logger(subsystem: "CodePilot", category: "SSEClient")
      logger.debug(
        "decode failed id=\(id ?? "nil", privacy: .public) event=\(event ?? "nil", privacy: .public) bytes=\(bytes.count) error=\(String(describing: error), privacy: .public)"
      )
#endif
      return nil
    }
  }
}
