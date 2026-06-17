import SwiftUI

// MARK: - 实时流式气泡

/// 活跃的 SSE 流式输出气泡，支持：
/// - 打字机动画（`AnimatedText`）
/// - 青色 AI 输出 / 紫色推理过程的颜色区分
/// - 推理气泡默认可折叠
/// - 加载旋转指示器
///
/// 使用示例：
/// ```swift
/// LiveBubble(
///   title: "Assistant",
///   text: store.liveDelta,
///   tint: .cdCyan,
///   isActive: store.isRunning
/// )
/// ```
struct LiveBubble: View {
  let title: String
  let text: String
  let tint: Color
  let isActive: Bool

  @State private var isReasoningExpanded: Bool = true

  var isReasoning: Bool {
    title == "Reasoning"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      // 标题行
      if isReasoning {
        // 推理气泡 — 可折叠
        reasoningHeader
      } else {
        // AI 输出气泡 — 标准标题行
        standardHeader
      }

      // 内容区域
      if !isReasoning || isReasoningExpanded {
        AnimatedText(
          text: text,
          isActive: isActive,
          cursorColor: tint
        )
        .font(.cdBody)
        .foregroundStyle(Color.cdTextPrimary)
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .padding(CDSpacing.md)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .fill(tint.opacity(0.06))
    )
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .stroke(tint.opacity(0.2), lineWidth: 0.5)
    )
    .overlay(alignment: .leading) {
      RoundedRectangle(cornerRadius: 2)
        .fill(tint)
        .frame(width: 3)
        .padding(.vertical, CDRadius.standard)
        .padding(.leading, 1)
    }
  }

  // MARK: - AI 输出标题行

  private var standardHeader: some View {
    HStack(spacing: CDSpacing.sm) {
      if isActive {
        ProgressView()
          .controlSize(.small)
          .tint(tint)
      } else {
        Image(systemName: "sparkles")
          .font(.system(size: 11))
          .foregroundStyle(tint)
      }

      Text(title)
        .font(.cdCaption.weight(.semibold))
        .foregroundStyle(tint)
    }
  }

  // MARK: - 推理标题行（可折叠）

  private var reasoningHeader: some View {
    Button {
      withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
        isReasoningExpanded.toggle()
      }
    } label: {
      HStack(spacing: CDSpacing.sm) {
        Image(systemName: "brain.head.profile")
          .font(.system(size: 11))
          .foregroundStyle(tint)

        Text(title)
          .font(.cdCaption.weight(.semibold))
          .foregroundStyle(tint)

        if isActive {
          ProgressView()
            .controlSize(.small)
            .tint(tint)
        }

        Spacer()

        Image(systemName: "chevron.down")
          .font(.system(size: 9, weight: .bold))
          .foregroundStyle(Color.cdMuted)
          .rotationEffect(.degrees(isReasoningExpanded ? 180 : 0))
      }
    }
    .buttonStyle(.plain)
  }
}

// MARK: - 预览

#if DEBUG
struct LiveBubblePreview: View {
  @State private var demoText = "这是一段模拟的 AI 流式输出文字，正在以打字机效果呈现..."
  @State private var reasoningText = "用户询问了关于网络层架构的问题，我需要先读取相关文件了解结构..."

  var body: some View {
    VStack(spacing: CDSpacing.xl) {
      // AI 输出气泡
      LiveBubble(
        title: "Assistant",
        text: demoText,
        tint: .cdCyan,
        isActive: true
      )

      // 推理气泡
      LiveBubble(
        title: "Reasoning",
        text: reasoningText,
        tint: .cdPurple,
        isActive: true
      )
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Live Bubbles") {
  LiveBubblePreview()
    .preferredColorScheme(.dark)
}
#endif
