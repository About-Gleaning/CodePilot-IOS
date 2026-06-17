import SwiftUI

// MARK: - 消息气泡（重构版）

/// 根据消息角色渲染不同样式的气泡：
/// - 用户消息：右对齐 + 左侧琥珀色强调边框 + 深色背景
/// - AI 消息：左对齐 + 左侧青色强调边框 + 表面背景
/// - 工具调用部分委托给 `ToolCallView`
struct MessageBubble: View {
  let message: MessageRecord

  var body: some View {
    VStack(alignment: isUser ? .trailing : .leading, spacing: CDSpacing.sm) {
      // 角色标签行
      roleLabel

      // 消息内容
      VStack(alignment: .leading, spacing: CDSpacing.sm) {
        ForEach(Array(message.parts.enumerated()), id: \.offset) { _, part in
          partView(part)
        }
      }
      .padding(CDSpacing.md)
      .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
      .background(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .fill(isUser ? Color.cdSurfaceHigh : Color.cdSurface)
      )
      .overlay(alignment: .leading) {
        RoundedRectangle(cornerRadius: 2)
          .fill(isUser ? Color.cdAmber : Color.cdCyan)
          .frame(width: 3)
          .padding(.vertical, CDRadius.standard)
          .padding(.leading, 1)
      }
    }
    .padding(.horizontal, isUser ? CDSpacing.xl : 0)
  }

  // MARK: - 角色标签

  private var roleLabel: some View {
    HStack(spacing: CDSpacing.xs) {
      Text(isUser ? "User" : "Assistant")
        .font(.cdCaption.weight(.semibold))
        .foregroundStyle(isUser ? Color.cdAmber : Color.cdCyan)

      if let agent = message.info?.agent {
        Text("·")
          .foregroundStyle(Color.cdMuted)
        Text(agent)
          .font(.cdCaption)
          .foregroundStyle(Color.cdMuted)
      }
    }
  }

  // MARK: - 消息部分渲染

  @ViewBuilder
  private func partView(_ part: MessagePart) -> some View {
    switch part.type {
    case "text":
      if let text = part.text, !text.isEmpty {
        Text(text)
          .font(.cdBody)
          .foregroundStyle(Color.cdTextPrimary)
          .textSelection(.enabled)
      }
    case "reasoning":
      if let text = part.text, !text.isEmpty {
        ReasoningSection(text: text)
      }
    case "tool":
      ToolCallView(part: part)
    default:
      EmptyView()
    }
  }

  private var isUser: Bool {
    message.role == "user"
  }
}

// MARK: - 推理内容区域（折叠展示）

private struct ReasoningSection: View {
  let text: String

  @State private var isExpanded: Bool = false

  var body: some View {
    VStack(spacing: 0) {
      Button {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
          isExpanded.toggle()
        }
      } label: {
        HStack(spacing: CDSpacing.sm) {
          Image(systemName: "brain.head.profile")
            .font(.system(size: 11))
          Text("Thinking")
            .font(.cdSubhead.weight(.medium))
          Spacer()
          Image(systemName: "chevron.down")
            .font(.system(size: 9, weight: .bold))
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
        }
        .foregroundStyle(Color.cdPurple)
        .padding(.vertical, CDSpacing.xs)
      }
      .buttonStyle(.plain)

      if isExpanded {
        Divider()
          .background(Color.cdPurple.opacity(0.2))
          .padding(.bottom, CDSpacing.xs)

        Text(text)
          .font(.cdCode)
          .foregroundStyle(Color.cdTextSecondary)
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .padding(CDSpacing.sm)
    .background(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .fill(Color.cdPurple.opacity(0.06))
    )
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .stroke(Color.cdPurple.opacity(0.15), lineWidth: 0.5)
    )
  }
}

// MARK: - 预览

#if DEBUG
struct MessageBubblePreview: View {
  var body: some View {
    ScrollView {
      VStack(spacing: CDSpacing.xl) {
        // 用户消息
        MessageBubble(message: MessageRecord(
          id: "1",
          role: "user",
          info: MessageInfo(id: nil, sessionId: nil, role: "user", agent: "build", agentKind: nil, contextId: nil),
          parts: [
            MessagePart(type: "text", text: "帮我分析一下这个项目的网络层架构"),
          ]
        ))

        // AI 消息（文本 + 工具调用）
        MessageBubble(message: MessageRecord(
          id: "2",
          role: "assistant",
          info: nil,
          parts: [
            MessagePart(type: "text", text: "好的，让我先读取网络层代码。"),
            MessagePart(
              type: "tool",
              tool: "read_file",
              state: MessagePartState(
                status: "completed",
                input: .string("{\"path\": \"Networking/\"}"),
                output: .string("import Foundation\n\nstruct APIClient { ... }"),
                error: nil
              )
            ),
          ]
        ))
      }
      .padding()
    }
    .background(Color.cdBackground)
  }
}

#Preview("Message Bubble") {
  MessageBubblePreview()
    .preferredColorScheme(.dark)
}
#endif
