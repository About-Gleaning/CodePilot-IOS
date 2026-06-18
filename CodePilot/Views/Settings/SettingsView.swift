import SwiftUI

// MARK: - 设置页面

struct SettingsView: View {
  @EnvironmentObject private var store: AppStore

  @State private var isSavingBaseURL = false

  private var connectionStatus: CDConnectionStatus {
    CDConnectionStatus(statusString: store.status?.status)
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("后端地址", text: $store.baseURLText)
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()

          Button {
            isSavingBaseURL = true
            Task {
              await store.saveBaseURLAndReconnect()
              isSavingBaseURL = false
            }
          } label: {
            HStack {
              Text("保存并重连")
              Spacer()
              if isSavingBaseURL {
                ProgressView()
                  .controlSize(.small)
              }
            }
          }
          .disabled(isSavingBaseURL)

          HStack {
            StatusDot(status: connectionStatus)
            Text("连接状态")
            Spacer()
            Text(connectionStatus.displayText)
              .foregroundStyle(connectionStatus.color)
          }
        } header: {
          Text("连接")
        } footer: {
          Text("真机调试时不要使用 127.0.0.1 或 localhost，请填写 Mac 的 Wi-Fi IP。")
        }

        if let error = store.errorMessage {
          Section {
            ErrorStateBanner(message: error) {
              store.errorMessage = nil
            }
          }
        }

        Section {
          Toggle(isOn: $store.showsReasoningContent) {
            VStack(alignment: .leading, spacing: 2) {
              Text("显示推理内容")
              Text("控制对话中的 Thinking 和实时推理内容是否可见。")
                .font(.caption)
                .foregroundStyle(Color.cdTextSecondary)
            }
          }
        } header: {
          Text("显示")
        }

        Section {
          InfoRowView(icon: "circle.dashed", title: "会话状态", value: store.status?.status ?? "—", valueColor: connectionStatus.color)
          InfoRowView(icon: "folder", title: "工作区", value: store.config?.workspacePath ?? "—")
          InfoRowView(icon: "house", title: "主目录", value: store.config?.codepilotHome ?? "—")
          InfoRowView(icon: "dot.radiowaves.left.and.right", title: "流状态", value: store.streamState)
        } header: {
          Text("工作区")
        }
      }
      .navigationTitle("设置")
    }
  }
}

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

#Preview("设置") {
  SettingsViewNewPreview()
}
#endif
