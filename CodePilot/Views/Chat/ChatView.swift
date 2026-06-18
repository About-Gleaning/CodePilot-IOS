import SwiftUI

struct ChatView: View {
  @EnvironmentObject private var store: AppStore
  @FocusState private var promptFocused: Bool
  @State private var showsNewSessionConfirmation = false

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        ChatConfigurationBar()

        if let error = store.errorMessage {
          ErrorStateBanner(message: error) {
            store.errorMessage = nil
          }
          .padding(.horizontal, CDSpacing.lg)
          .padding(.top, CDSpacing.sm)
        }

        messageList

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
      .navigationTitle("对话")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        toolbarContent
      }
      .confirmationDialog("开始新的对话？", isPresented: $showsNewSessionConfirmation, titleVisibility: .visible) {
        Button("新建对话", role: .destructive) {
          store.newSession()
        }
        Button("取消", role: .cancel) {}
      } message: {
        Text("当前对话内容会从界面中清空，但不会删除后端历史记录。")
      }
    }
    .tint(.accentColor)
  }

  // MARK: - 工具栏

  @ToolbarContentBuilder
  private var toolbarContent: some ToolbarContent {
    #if os(iOS)
    ToolbarItem(placement: .topBarLeading) {
      Button {
        if store.messages.isEmpty && store.liveDelta.isEmpty && store.liveReasoningDelta.isEmpty {
          store.newSession()
        } else {
          showsNewSessionConfirmation = true
        }
      } label: {
        Label("新建对话", systemImage: "square.and.pencil")
      }
    }
    ToolbarItem(placement: .topBarTrailing) {
      Button {
        Task { await store.refreshAll() }
      } label: {
        Label("刷新", systemImage: "arrow.clockwise")
      }
      .disabled(store.isLoading)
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
            .padding(.top, CDSpacing.xxl)
          }

          // 历史消息
          ForEach(store.messages) { message in
            MessageBubble(message: message, showsReasoningContent: store.showsReasoningContent)
              .id(message.id)
              .transition(
                store.isPerformingBulkLoad
                  ? .identity
                  : .asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .opacity
                  )
              )
          }

          // 实时推理输出
          if store.showsReasoningContent && !store.liveReasoningDelta.isEmpty {
            LiveBubble(
              title: "推理",
              text: store.liveReasoningDelta,
              tint: .cdPurple,
              isActive: store.isRunning
            )
            .id("live-reasoning")
          }

          // 实时 AI 输出
          if !store.liveDelta.isEmpty {
            LiveBubble(
              title: "助手",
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
        .animation(store.isPerformingBulkLoad ? nil : .easeInOut(duration: 0.2), value: store.messages.count)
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
      .onChange(of: store.showsReasoningContent) { _, _ in
        scrollToBottom(proxy)
      }
      .onChange(of: store.isPerformingBulkLoad) { _, newValue in
        if !newValue {
          // 批量加载完成，延迟一帧确保布局完成再滚动
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            scrollToBottom(proxy)
          }
        }
      }
    }
  }

  // MARK: - 滚动到底部

  private func scrollToBottom(_ proxy: ScrollViewProxy) {
    withAnimation(.easeOut(duration: 0.18)) {
      if !store.liveDelta.isEmpty {
        proxy.scrollTo("live-delta", anchor: .bottom)
      } else if store.showsReasoningContent && !store.liveReasoningDelta.isEmpty {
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
