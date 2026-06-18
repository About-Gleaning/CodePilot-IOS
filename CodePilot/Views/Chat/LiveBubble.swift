import SwiftUI

struct LiveBubble: View {
  let title: String
  let text: String
  let tint: Color
  let isActive: Bool

  @State private var isReasoningExpanded: Bool = true

  var isReasoning: Bool {
    title == "Reasoning" || title == "推理"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      if isReasoning {
        reasoningHeader
      } else {
        standardHeader
      }

      if !isReasoning || isReasoningExpanded {
        AnimatedText(
          text: text,
          isActive: isActive,
          cursorColor: tint
        )
        .font(.body)
        .foregroundStyle(Color.cdTextPrimary)
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .padding(CDSpacing.md)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: CDRadius.medium)
        .fill(Color.cdSurface)
    )
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.medium)
        .stroke(tint.opacity(0.18), lineWidth: 1)
    )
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
        .font(.caption.weight(.semibold))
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
          .font(.caption.weight(.semibold))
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
