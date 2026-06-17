import SwiftUI

// MARK: - 打字机动画文字视图

/// 逐字符显示文本的打字机效果组件，用于流式 AI 输出。
///
/// 核心设计：
/// - 通过 `Timer` 以约 15ms 间隔逐步追加字符，模拟"正在输入"的感觉。
/// - 当外部 `text` 增长速度快于内部动画时，直接跳至最新内容（避免积压）。
/// - 使用 `.drawingGroup()` 将渲染卸载到 GPU，避免大量字符时掉帧。
///
/// 使用示例：
/// ```swift
/// AnimatedText(text: store.liveDelta, isActive: store.isRunning)
///   .font(.cdBody)
///   .foregroundStyle(Color.cdCyan)
/// ```
struct AnimatedText: View {
  /// 外部提供的完整文本（来自 SSE 流式更新的 `liveDelta` / `liveReasoningDelta`）
  let text: String

  /// 是否正在活跃流式输出（停止后光标消失）
  let isActive: Bool

  /// 打字速度控制（默认 0.015 秒/字符 ≈ ~66 字符/秒）
  let interval: TimeInterval

  /// 光标的强调色
  let cursorColor: Color

  /// 已动画显示到的字符位置
  @State private var displayedCount: Int = 0

  /// 是否为首次加载（避免回放消息时逐字动画）
  @State private var hasCompletedInitial: Bool = false

  private let timer = Timer.publish(every: 0.015, on: .main, in: .common)
    .autoconnect()

  init(
    text: String,
    isActive: Bool,
    interval: TimeInterval = 0.015,
    cursorColor: Color = .cdCyan
  ) {
    self.text = text
    self.isActive = isActive
    self.interval = interval
    self.cursorColor = cursorColor
  }

  var body: some View {
    Text(String(text.prefix(displayedCount)))
      .onReceive(timer) { _ in
        advanceDisplay()
      }
      .onChange(of: text) { _, newText in
        // 当外部文本增长时，加速追赶
        if displayedCount < newText.count {
          // 如果差距很大（>50 字符），直接跳到最新（处理回放/加载场景）
          if !hasCompletedInitial && newText.count > 200 {
            displayedCount = newText.count
            hasCompletedInitial = true
          }
        } else if newText.isEmpty {
          // 新消息开始，重置
          displayedCount = 0
          hasCompletedInitial = false
        }
      }
      .cursorBlink(
        isActive: isActive || displayedCount < text.count,
        color: cursorColor
      )
      .drawingGroup() // GPU 加速渲染
  }

  private func advanceDisplay() {
    guard displayedCount < text.count else {
      if !isActive && displayedCount > 0 {
        hasCompletedInitial = true
      }
      return
    }

    // 首次加载大段文本时跳过动画
    if !hasCompletedInitial && text.count > 200 {
      displayedCount = text.count
      hasCompletedInitial = true
      return
    }

    // 每次追加 1-2 个字符（模拟不均匀的打字节奏）
    let remaining = text.count - displayedCount
    let step = min(remaining, remaining > 20 ? 3 : 1)
    withAnimation(.none) {
      displayedCount += step
    }

    if displayedCount >= text.count && !isActive {
      hasCompletedInitial = true
    }
  }
}

// MARK: - 简化版动画文字（无需 isActive 参数）

struct SimpleAnimatedText: View {
  let text: String
  let tint: Color

  @State private var displayedCount: Int = 0

  private let timer = Timer.publish(every: 0.015, on: .main, in: .common)
    .autoconnect()

  var body: some View {
    Text(String(text.prefix(displayedCount)))
      .onReceive(timer) { _ in
        if displayedCount < text.count {
          let remaining = text.count - displayedCount
          displayedCount += min(remaining, remaining > 20 ? 3 : 1)
        }
      }
      .onChange(of: text) { _, _ in
        if displayedCount > text.count {
          displayedCount = 0
        }
      }
      .cursorBlink(isActive: displayedCount < text.count, color: tint)
      .drawingGroup()
  }
}

// MARK: - 预览

#if DEBUG
struct AnimatedTextPreview: View {
  @State private var sampleText = ""
  @State private var demoActive = true

  private let demo = "Hello, I'm CodePilot. 这段文字将以打字机效果逐字显示。It simulates the feeling of real-time AI output."

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.xl) {
      Text("打字机效果预览").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)

      AnimatedText(text: sampleText, isActive: demoActive)
        .font(.cdBody)
        .foregroundStyle(Color.cdCyan)
        .padding()
        .cdCardStyle()

      HStack(spacing: CDSpacing.lg) {
        Button("开始演示") {
          sampleText = ""
          demoActive = true
          // 模拟 SSE 流式增长
          var index = 0
          Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { t in
            if index < demo.count {
              sampleText.append(demo[demo.index(demo.startIndex, offsetBy: index)])
              index += 1
            } else {
              demoActive = false
              t.invalidate()
            }
          }
        }
        .buttonStyle(.bordered)

        Button("重置") {
          sampleText = ""
          demoActive = false
        }
        .buttonStyle(.bordered)
      }
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Animated Text") {
  AnimatedTextPreview()
    .preferredColorScheme(.dark)
}
#endif
