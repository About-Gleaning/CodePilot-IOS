import SwiftUI

// MARK: - 聊天主视图（重构版）

/// 重构后的聊天页面，采用 Neon Noir 设计语言。
///
/// 布局结构（从上到下）：
/// ```
/// NavigationBar: "CodePilot" | [+] [↻]
/// ChatConfigurationBar — 紧凑配置条（点击弹出配置弹窗）
/// ─────────────────────────────
/// 消息列表（ScrollView + LazyVStack）
/// ─────────────────────────────
/// ChatComposer — 输入区域（固定在底部）
/// ```
struct ChatView: View {
  @EnvironmentObject private var store: AppStore
  @FocusState private var promptFocused: Bool
  @State private var errorShakeCount: Int = 0

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        // 配置条
        ChatConfigurationBar()

        // 错误消息条（带抖动动画）
        if let error = store.errorMessage {
          errorBanner(error)
            .shakeEffect(trigger: errorShakeCount)
            .onChange(of: store.errorMessage) { _, newValue in
              if newValue != nil {
                errorShakeCount += 1
              }
            }
        }

        // 消息列表
        messageList

        // 输入区域
        ChatComposer(
          prompt: $store.prompt,
          canSend: store.canSend,
          isRunning: store.isRunning,
          workspacePath: store.config?.workspacePath,
          onSend: {
            Task { await store.sendPrompt() }
          }
        )
      }
      .background(Color.cdBackground)
      .navigationTitle("CodePilot")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        toolbarContent
      }
    }
    .tint(Color.cdAmber)
  }

  // MARK: - 工具栏

  @ToolbarContentBuilder
  private var toolbarContent: some ToolbarContent {
    #if os(iOS)
    ToolbarItem(placement: .topBarLeading) {
      Button {
        store.newSession()
      } label: {
        Image(systemName: "plus.square")
          .font(.system(size: 16))
      }
      .foregroundStyle(Color.cdAmber)
    }
    ToolbarItem(placement: .topBarTrailing) {
      Button {
        Task { await store.refreshAll() }
      } label: {
        Image(systemName: "arrow.clockwise")
          .font(.system(size: 14))
      }
      .foregroundStyle(Color.cdTextSecondary)
    }
    #else
    ToolbarItem {
      Button {
        store.newSession()
      } label: {
        Image(systemName: "plus.square")
      }
    }
    ToolbarItem {
      Button {
        Task { await store.refreshAll() }
      } label: {
        Image(systemName: "arrow.clockwise")
      }
    }
    #endif
  }

  // MARK: - 错误横幅

  private func errorBanner(_ error: String) -> some View {
    HStack(spacing: CDSpacing.sm) {
      Image(systemName: "exclamationmark.triangle.fill")
        .font(.system(size: 11))
      Text(error)
        .font(.cdCaption)
        .lineLimit(2)
      Spacer()
      Button {
        store.errorMessage = nil
      } label: {
        Image(systemName: "xmark")
          .font(.system(size: 10, weight: .bold))
      }
    }
    .foregroundStyle(Color.cdError)
    .padding(.horizontal, CDSpacing.lg)
    .padding(.vertical, CDSpacing.sm)
    .background(
      Rectangle()
        .fill(Color.cdError.opacity(0.08))
    )
    .overlay(alignment: .bottom) {
      Rectangle()
        .fill(Color.cdError.opacity(0.2))
        .frame(height: 0.5)
    }
  }

  // MARK: - 消息列表

  private var messageList: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: CDSpacing.lg) {
          // 空状态
          if store.messages.isEmpty && store.liveDelta.isEmpty && store.liveReasoningDelta.isEmpty {
            EmptyChatPlaceholder { promptText in
              store.prompt = promptText
            }
            .padding(.top, 60)
          }

          // 历史消息
          ForEach(store.messages) { message in
            MessageBubble(message: message)
              .id(message.id)
              .transition(
                .asymmetric(
                  insertion: .move(edge: .bottom).combined(with: .opacity),
                  removal: .opacity
                )
              )
          }

          // 实时推理输出
          if !store.liveReasoningDelta.isEmpty {
            LiveBubble(
              title: "Reasoning",
              text: store.liveReasoningDelta,
              tint: .cdPurple,
              isActive: store.isRunning
            )
            .id("live-reasoning")
          }

          // 实时 AI 输出
          if !store.liveDelta.isEmpty {
            LiveBubble(
              title: "Assistant",
              text: store.liveDelta,
              tint: .cdCyan,
              isActive: store.isRunning
            )
            .id("live-delta")
          }

          // 底部留白（让最后一条消息不被输入框遮挡）
          Color.clear.frame(height: CDSpacing.sm)
        }
        .padding(.horizontal, CDSpacing.lg)
        .padding(.top, CDSpacing.lg)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.messages.count)
      }
      .background(Color.cdBackground)
      .onChange(of: store.messages.count) { _, _ in
        scrollToBottom(proxy)
      }
      .onChange(of: store.liveDelta) { _, _ in
        scrollToBottom(proxy)
      }
      .onChange(of: store.liveReasoningDelta) { _, _ in
        scrollToBottom(proxy)
      }
    }
  }

  // MARK: - 滚动到底部

  private func scrollToBottom(_ proxy: ScrollViewProxy) {
    withAnimation(.easeOut(duration: 0.18)) {
      if !store.liveDelta.isEmpty {
        proxy.scrollTo("live-delta", anchor: .bottom)
      } else if !store.liveReasoningDelta.isEmpty {
        proxy.scrollTo("live-reasoning", anchor: .bottom)
      } else if let last = store.messages.last {
        proxy.scrollTo(last.id, anchor: .bottom)
      }
    }
  }
}

// MARK: - 预览

#if DEBUG
struct ChatViewPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    ChatView()
      .environmentObject(store)
      .task {
        store.selectedProvider = "anthropic"
        store.selectedModel = "claude-sonnet-4-6"
        store.selectedAgent = "build"
        store.selectedThinking = "high"
        store.status = StatusResponse(
          workspaceId: "ws-1",
          workspacePath: "/Users/dev/project",
          sessionId: "s-1",
          status: "IDLE",
          agentName: "build",
          provider: "anthropic",
          model: "claude-sonnet-4-6",
          thinkingEnabled: true,
          thinkingValue: "high"
        )
      }
  }
}

#Preview("Chat View") {
  ChatViewPreview()
    .preferredColorScheme(.dark)
}
#endif
