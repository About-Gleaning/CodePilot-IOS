import SwiftUI

// MARK: - 工作区状态卡片

/// 显示当前后端工作区信息：
/// - 会话状态
/// - 工作区路径
/// - CodePilot 主目录
struct SettingsWorkspaceCard: View {
  @EnvironmentObject private var store: AppStore

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.lg) {
      Text("Workspace")
        .font(.cdCaption)
        .foregroundStyle(Color.cdMuted)
        .textCase(.uppercase)

      VStack(spacing: 0) {
        workspaceRow(
          icon: "circle.dashed",
          label: "Status",
          value: store.status?.status ?? "—",
          valueColor: statusColor
        )
        Divider()
          .background(Color.cdBorder)
          .padding(.leading, 40)

        workspaceRow(
          icon: "folder",
          label: "Workspace",
          value: store.config?.workspacePath ?? "—"
        )
        Divider()
          .background(Color.cdBorder)
          .padding(.leading, 40)

        workspaceRow(
          icon: "house",
          label: "Home",
          value: store.config?.codepilotHome ?? "—"
        )
      }
      .background(
        RoundedRectangle(cornerRadius: CDRadius.medium)
          .fill(Color.cdSurface)
      )
      .overlay(
        RoundedRectangle(cornerRadius: CDRadius.medium)
          .stroke(Color.cdBorder, lineWidth: 0.5)
      )
    }
  }

  private var statusColor: Color {
    CDConnectionStatus(statusString: store.status?.status).color
  }

  private func workspaceRow(
    icon: String,
    label: String,
    value: String,
    valueColor: Color? = nil
  ) -> some View {
    HStack(spacing: CDSpacing.md) {
      Image(systemName: icon)
        .font(.system(size: 13))
        .foregroundStyle(Color.cdCyan)
        .frame(width: 20)

      Text(label)
        .font(.cdSubhead)
        .foregroundStyle(Color.cdTextSecondary)
        .frame(width: 80, alignment: .leading)

      Text(value)
        .font(.cdCode)
        .foregroundStyle(valueColor ?? Color.cdTextPrimary)
        .lineLimit(1)

      Spacer()
    }
    .padding(.horizontal, CDSpacing.lg)
    .padding(.vertical, CDSpacing.md)
  }
}

// MARK: - 预览

#if DEBUG
struct SettingsWorkspaceCardPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    SettingsWorkspaceCard()
      .environmentObject(store)
      .padding()
      .background(Color.cdBackground)
      .task {
        store.status = StatusResponse(
          workspaceId: "ws-abc",
          workspacePath: "/Users/dev/CodePilot",
          sessionId: "s-xyz",
          status: "RUNNING",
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

#Preview("Workspace Card") {
  SettingsWorkspaceCardPreview()
    .preferredColorScheme(.dark)
}
#endif
