import SwiftUI

// MARK: - 输入区域

/// 聊天页面底部的消息输入区域：
/// - 自适应高度的多行 TextEditor（48pt ~ 150pt）
/// - 圆形琥珀色发送按钮（带缩放弹性动画）
/// - 底部显示当前工作区路径
///
/// 使用示例：
/// ```swift
/// ChatComposer(
///   prompt: $store.prompt,
///   canSend: store.canSend,
///   isRunning: store.isRunning,
///   workspacePath: store.config?.workspacePath,
///   onSend: { await store.sendPrompt() }
/// )
/// ```
struct ChatComposer: View {
  @Binding var prompt: String
  let canSend: Bool
  let isRunning: Bool
  var workspacePath: String?
  var onSend: () -> Void

  @FocusState private var isFocused: Bool
  @State private var sendButtonScale: CGFloat = 1.0

  var body: some View {
    VStack(spacing: CDSpacing.sm) {
      // 主输入行
      HStack(alignment: .bottom, spacing: CDSpacing.sm) {
        // 自适应文本编辑器
        ZStack(alignment: .topLeading) {
          TextEditor(text: $prompt)
            .focused($isFocused)
            .font(.cdBody)
            .foregroundStyle(Color.cdTextPrimary)
            .frame(minHeight: 48, maxHeight: 150)
            .scrollContentBackground(.hidden)
            .padding(CDSpacing.sm)

          // 占位符文字
          if prompt.isEmpty {
            Text("输入任务描述...")
              .font(.cdBody)
              .foregroundStyle(Color.cdMuted)
              .padding(.horizontal, CDSpacing.md)
              .padding(.vertical, CDSpacing.md)
              .allowsHitTesting(false)
          }
        }
        .background(
          RoundedRectangle(cornerRadius: CDRadius.standard)
            .fill(Color.cdSurfaceHigh)
        )
        .overlay(
          RoundedRectangle(cornerRadius: CDRadius.standard)
            .stroke(
              isFocused ? Color.cdAmber.opacity(0.5) : Color.cdBorder,
              lineWidth: isFocused ? 1 : 0.5
            )
        )
        .animation(.easeInOut(duration: 0.2), value: isFocused)

        // 发送按钮
        Button {
          withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            sendButtonScale = 0.85
          }
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
              sendButtonScale = 1.0
            }
          }
          isFocused = false
          onSend()
        } label: {
          Image(systemName: "paperplane.fill")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.black)
            .frame(width: 36, height: 36)
            .background(
              Circle()
                .fill(canSend ? Color.cdAmber : Color.cdMuted.opacity(0.3))
            )
        }
        .disabled(!canSend || isRunning)
        .scaleEffect(sendButtonScale)
      }

      // 底部信息行
      if let path = workspacePath {
        HStack(spacing: CDSpacing.xs) {
          Image(systemName: "folder")
            .font(.system(size: 9))
          Text(path)
            .font(.cdCodeSmall)
        }
        .foregroundStyle(Color.cdMuted)
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .padding(CDSpacing.md)
    .background(
      Rectangle()
        .fill(Color.cdElevated)
        .overlay(alignment: .top) {
          Rectangle()
            .fill(Color.cdBorder)
            .frame(height: 0.5)
        }
    )
  }
}


// MARK: - 预览

#if DEBUG
struct ChatComposerPreview: View {
  @State private var prompt = ""

  var body: some View {
    VStack {
      Spacer()
      ChatComposer(
        prompt: $prompt,
        canSend: !prompt.isEmpty,
        isRunning: false,
        workspacePath: "/Users/dev/project",
        onSend: { print("Send: \(prompt)") }
      )
    }
    .background(Color.cdBackground)
  }
}

#Preview("Composer") {
  ChatComposerPreview()
    .preferredColorScheme(.dark)
}
#endif
