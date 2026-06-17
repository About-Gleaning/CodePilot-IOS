import SwiftUI

// MARK: - 历史页面（重构版）

/// 卡片化的会话历史列表。
/// - 使用 `ScrollView` + `LazyVStack` 替代原生 `List`，以获得完全控制的卡片样式。
/// - 每张卡片左侧有状态色条，底部有元数据行。
/// - 入场动画：从底部依次弹簧进入。
struct HistoryView: View {
  @EnvironmentObject private var store: AppStore

  /// 会话被选中后（加载完成后）的回调，用于切换到 Chat 标签页
  var onSessionSelected: () -> Void = {}

  var body: some View {
    NavigationStack {
      ScrollView {
        LazyVStack(spacing: CDSpacing.md) {
          if store.sessions.isEmpty {
            emptyState
          } else {
            ForEach(Array(store.sessions.enumerated()), id: \.element.id) { index, session in
              HistoryCard(
                session: session,
                onTap: {
                  Task {
                    await store.loadSession(session.sessionId)
                    onSessionSelected()
                  }
                }
              )
              .transition(
                .asymmetric(
                  insertion: .move(edge: .bottom)
                    .combined(with: .opacity)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8)
                      .delay(Double(index) * 0.05)),
                  removal: .opacity
                )
              )
            }
          }
        }
        .padding(.horizontal, CDSpacing.lg)
        .padding(.vertical, CDSpacing.lg)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.sessions.count)
      }
      .background(Color.cdBackground)
      .navigationTitle("History")
      .navigationBarTitleDisplayMode(.large)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            Task { await store.refreshAll() }
          } label: {
            Image(systemName: "arrow.clockwise")
              .font(.system(size: 14))
          }
          .foregroundStyle(Color.cdTextSecondary)
        }
      }
    }
  }

  // MARK: - 空状态

  private var emptyState: some View {
    VStack(spacing: CDSpacing.md) {
      Spacer()
        .frame(height: 80)

      Image(systemName: "clock.badge.questionmark")
        .font(.system(size: 40))
        .foregroundStyle(Color.cdMuted)

      Text("暂无历史会话")
        .font(.cdHeading)
        .foregroundStyle(Color.cdTextPrimary)

      Text("发送第一个任务后，会话将在这里显示")
        .font(.cdBody)
        .foregroundStyle(Color.cdTextSecondary)
        .multilineTextAlignment(.center)

      Spacer()
    }
    .frame(maxWidth: .infinity)
    .padding()
  }
}

// MARK: - 预览

#if DEBUG
struct HistoryViewNewPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    HistoryView(onSessionSelected: {})
      .environmentObject(store)
      .task {
        store.sessions = [
          SessionSummary(
            sessionId: "s-1",
            title: "Refactor Networking Layer",
            preview: "用户请求重构网络层的错误处理逻辑...",
            status: "COMPLETED",
            agentName: "build",
            model: "claude-sonnet-4-6",
            updatedAt: "2 分钟前"
          ),
          SessionSummary(
            sessionId: "s-2",
            title: nil,
            preview: "帮我分析这个项目的整体架构",
            status: "RUNNING",
            agentName: "explore",
            model: "claude-haiku-4-5",
            updatedAt: "刚刚"
          ),
        ]
      }
  }
}

#Preview("History View") {
  HistoryViewNewPreview()
    .preferredColorScheme(.dark)
}
#endif
