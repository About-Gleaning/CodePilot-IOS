import SwiftUI

// MARK: - 空状态占位页

/// 聊天页面的空状态设计 — 居中图标 + 标题 + 推荐提示词卡片
///
/// 点击任意推荐提示词卡片将文本回传，由父视图填充到输入框。
struct EmptyChatPlaceholder: View {
  /// 点击推荐提示词的回调
  var onPromptTap: (String) -> Void

  /// 推荐提示词列表
  private let suggestions: [(icon: String, title: String, prompt: String)] = [
    ("doc.text.magnifyingglass", "解读代码库", "Explain the architecture of this codebase"),
    ("hammer", "重构优化", "Refactor the networking layer for better error handling"),
    ("testtube.2", "编写测试", "Write unit tests for the message processing logic"),
    ("ant", "排查 Bug", "Debug the SSE connection — events stop arriving after reconnect"),
  ]

  var body: some View {
    VStack(spacing: CDSpacing.xxxl) {
      Spacer()

      // 品牌图标区
      VStack(spacing: CDSpacing.lg) {
        Image(systemName: "terminal")
          .font(.system(size: 44))
          .foregroundStyle(Color.cdCyan)
          .padding(CDSpacing.xl)
          .background(
            RoundedRectangle(cornerRadius: CDRadius.medium)
              .fill(Color.cdCyan.opacity(0.08))
          )
          .overlay(
            RoundedRectangle(cornerRadius: CDRadius.medium)
              .stroke(Color.cdCyan.opacity(0.2), lineWidth: 1)
          )

        VStack(spacing: CDSpacing.xs) {
          Text("CodePilot Ready")
            .font(.cdLargeTitle)
            .foregroundStyle(Color.cdTextPrimary)
          Text("选择一个模型并发送你的第一个任务")
            .font(.cdBody)
            .foregroundStyle(Color.cdTextSecondary)
        }
      }

      // 推荐提示词卡片
      VStack(spacing: CDSpacing.sm) {
        Text("快速开始")
          .font(.cdCaption)
          .foregroundStyle(Color.cdMuted)
          .frame(maxWidth: .infinity, alignment: .leading)

        ForEach(suggestions, id: \.title) { suggestion in
          SuggestionCard(
            icon: suggestion.icon,
            title: suggestion.title,
            prompt: suggestion.prompt,
            onTap: { onPromptTap(suggestion.prompt) }
          )
        }
      }

      Spacer()
    }
    .padding(.horizontal, CDSpacing.xxl)
  }
}

// MARK: - 推荐提示词卡片

private struct SuggestionCard: View {
  let icon: String
  let title: String
  let prompt: String
  let onTap: () -> Void

  @State private var isPressed: Bool = false

  var body: some View {
    Button {
      onTap()
    } label: {
      HStack(spacing: CDSpacing.md) {
        Image(systemName: icon)
          .font(.system(size: 16))
          .foregroundStyle(Color.cdAmber)
          .frame(width: 28)

        VStack(alignment: .leading, spacing: 2) {
          Text(title)
            .font(.cdSubhead.weight(.medium))
            .foregroundStyle(Color.cdTextPrimary)
          Text(prompt)
            .font(.cdCaption)
            .foregroundStyle(Color.cdTextSecondary)
            .lineLimit(1)
        }

        Spacer()

        Image(systemName: "arrow.up.forward")
          .font(.system(size: 10, weight: .bold))
          .foregroundStyle(Color.cdMuted)
      }
      .padding(CDSpacing.md)
      .background(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .fill(Color.cdSurface)
      )
      .overlay(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .stroke(Color.cdBorder, lineWidth: 0.5)
      )
      .scaleEffect(isPressed ? 0.98 : 1.0)
    }
    .buttonStyle(.plain)
    .onLongPressGesture(minimumDuration: .infinity, pressing: { pressing in
      withAnimation(.easeOut(duration: 0.1)) {
        isPressed = pressing
      }
    }, perform: {})
  }
}

// MARK: - 预览

#if DEBUG
struct EmptyChatPlaceholderPreview: View {
  var body: some View {
    EmptyChatPlaceholder { prompt in
      print("Tapped: \(prompt)")
    }
    .background(Color.cdBackground)
  }
}

#Preview("Empty Chat") {
  EmptyChatPlaceholderPreview()
    .preferredColorScheme(.dark)
}
#endif
