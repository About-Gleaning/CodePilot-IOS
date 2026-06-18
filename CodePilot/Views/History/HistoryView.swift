import SwiftUI

// MARK: - 历史页面

struct HistoryView: View {
  @EnvironmentObject private var store: AppStore

  var onSessionSelected: () -> Void = {}

  var body: some View {
    NavigationStack {
      Group {
        if store.sessions.isEmpty {
          EmptyStateView(
            systemImage: "clock",
            title: "暂无历史会话",
            message: "发送第一个任务后，会话会显示在这里。"
          )
          .padding()
        } else {
          List {
            Section {
              ForEach(store.sessions) { session in
                Button {
                  Task {
                    await store.loadSession(session.sessionId)
                    onSessionSelected()
                  }
                } label: {
                  HistoryCard(session: session)
                }
                .buttonStyle(.plain)
              }
            } header: {
              Text("最近会话")
            }
          }
          .listStyle(.insetGrouped)
          .refreshable {
            await store.refreshAll()
          }
        }
      }
      .background(Color.cdBackground)
      .navigationTitle("历史")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            Task { await store.refreshAll() }
          } label: {
            Label("刷新", systemImage: "arrow.clockwise")
          }
          .disabled(store.isLoading)
        }
      }
    }
  }
}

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

#Preview("历史") {
  HistoryViewNewPreview()
}
#endif
