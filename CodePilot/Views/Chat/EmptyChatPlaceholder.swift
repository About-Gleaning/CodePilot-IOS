import SwiftUI

// MARK: - 对话空状态

struct EmptyChatPlaceholder: View {
  var onPromptTap: (String) -> Void

  private let suggestions: [(icon: String, title: String, prompt: String)] = [
    ("doc.text.magnifyingglass", "解读代码库", "Explain the architecture of this codebase"),
    ("hammer", "重构优化", "Refactor the networking layer for better error handling"),
    ("testtube.2", "编写测试", "Write unit tests for the message processing logic"),
    ("wrench.and.screwdriver", "排查问题", "Debug the SSE connection; events stop arriving after reconnect"),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.xl) {
      ContentUnavailableView(
        "开始一次对话",
        systemImage: "bubble.left.and.text.bubble.right",
        description: Text("选择模型后，输入任务描述即可让 CodePilot 开始工作。")
      )
      .frame(maxWidth: .infinity, minHeight: 180)

      VStack(alignment: .leading, spacing: CDSpacing.sm) {
        Text("快速开始")
          .font(.headline)
          .foregroundStyle(Color.cdTextPrimary)

        ForEach(suggestions, id: \.title) { suggestion in
          Button {
            onPromptTap(suggestion.prompt)
          } label: {
            HStack(spacing: CDSpacing.md) {
              Image(systemName: suggestion.icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)

              VStack(alignment: .leading, spacing: 2) {
                Text(suggestion.title)
                  .font(.subheadline.weight(.semibold))
                  .foregroundStyle(Color.cdTextPrimary)
                Text(suggestion.prompt)
                  .font(.caption)
                  .foregroundStyle(Color.cdTextSecondary)
                  .lineLimit(1)
              }

              Spacer()

              Image(systemName: "plus")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.cdTextSecondary)
            }
            .padding(CDSpacing.md)
            .background(Color.cdSurface, in: RoundedRectangle(cornerRadius: CDRadius.standard))
          }
          .buttonStyle(.plain)
        }
      }
    }
    .padding(.horizontal, CDSpacing.xxl)
  }
}

#if DEBUG
#Preview("空对话") {
  EmptyChatPlaceholder { _ in }
    .background(Color.cdBackground)
}
#endif
