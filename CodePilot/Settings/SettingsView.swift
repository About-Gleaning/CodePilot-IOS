import SwiftUI

// MARK: - 设置页面（重构版）

/// 分组卡片式设置页面，替代原来的 `Form`。
/// 两张卡片：
/// - Connection：后端 URL + 连接状态
/// - Workspace：会话状态 + 工作区路径
struct SettingsView: View {
  @EnvironmentObject private var store: AppStore

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: CDSpacing.xl) {
          SettingsConnectionCard()
          SettingsWorkspaceCard()
        }
        .padding(.horizontal, CDSpacing.lg)
        .padding(.vertical, CDSpacing.lg)
      }
      .background(Color.cdBackground)
      .navigationTitle("Settings")
      .navigationBarTitleDisplayMode(.large)
    }
  }
}

// MARK: - 预览

#if DEBUG
struct SettingsViewNewPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    SettingsView()
      .environmentObject(store)
      .task {
        store.status = StatusResponse(
          workspaceId: "ws-abc",
          workspacePath: "/Users/dev/CodePilot",
          sessionId: "s-xyz",
          status: "IDLE",
          agentName: "build",
          provider: "anthropic",
          model: "claude-sonnet-4-6",
          thinkingEnabled: true,
          thinkingValue: "high"
        )
        store.config = ConfigResponse(
          workspaceId: "ws-preview",
          workspacePath: "/Users/dev/CodePilot",
          codepilotHome: "/Users/dev/.codepilot",
          activatedProviders: [],
          agents: []
        )
      }
  }
}

#Preview("Settings View") {
  SettingsViewNewPreview()
    .preferredColorScheme(.dark)
}
#endif
