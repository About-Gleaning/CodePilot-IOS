import SwiftUI

// MARK: - 对话配置

struct ChatConfigurationSheet: View {
  @EnvironmentObject private var store: AppStore
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Form {
        Section {
          Picker("Provider", selection: providerBinding) {
            if store.providerOptions.isEmpty {
              Text("暂无可用 Provider").tag("")
            } else {
              ForEach(store.providerOptions) { option in
                Text(option.label).tag(option.provider)
              }
            }
          }

          Picker("模型", selection: modelBinding) {
            if store.modelOptions.isEmpty {
              Text("暂无可用模型").tag("")
            } else {
              ForEach(store.modelOptions, id: \.self) { model in
                Text(model).tag(model)
              }
            }
          }

          Picker("Agent", selection: $store.selectedAgent) {
            ForEach(agentOptions, id: \.self) { agent in
              Text(agentDisplayName(agent)).tag(agent)
            }
          }
        } header: {
          Text("运行配置")
        } footer: {
          Text("这些配置会用于下一次发送的任务。")
        }

        Section {
          if store.thinkingOptions.isEmpty {
            Label("当前模型不支持 Thinking 配置", systemImage: "brain.head.profile")
              .foregroundStyle(Color.cdTextSecondary)
          } else {
            Picker("Thinking", selection: $store.selectedThinking) {
              ForEach(store.thinkingOptions, id: \.self) { option in
                Text(option).tag(option)
              }
            }
          }
        } footer: {
          Text("Thinking 选项由后端模型能力返回，移动端只负责选择。")
        }

        Section {
          InfoRowView(
            icon: "circle.dashed",
            title: "会话状态",
            value: store.status?.status ?? "未连接",
            valueColor: CDConnectionStatus(statusString: store.status?.status).color
          )
          InfoRowView(icon: "dot.radiowaves.left.and.right", title: "流状态", value: store.streamState)
        }
      }
      .navigationTitle("对话配置")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("完成") {
            dismiss()
          }
          .fontWeight(.semibold)
        }
      }
    }
    .presentationDetents([.medium, .large])
    .presentationDragIndicator(.visible)
  }

  private var providerBinding: Binding<String> {
    Binding(
      get: { store.selectedProvider },
      set: { store.updateProvider($0) }
    )
  }

  private var modelBinding: Binding<String> {
    Binding(
      get: { store.selectedModel },
      set: { store.updateModel($0) }
    )
  }

  private var agentOptions: [String] {
    let agents = store.config?.agents ?? []
    return agents.isEmpty ? ["build"] : agents
  }

  private func agentDisplayName(_ agent: String) -> String {
    switch agent {
    case "build": return "build · 编码执行"
    case "plan": return "plan · 方案规划"
    case "explore": return "explore · 代码探索"
    case "life": return "life · 通用对话"
    default: return agent
    }
  }
}

#if DEBUG
struct ChatConfigurationSheetPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    Text("配置")
      .sheet(isPresented: .constant(true)) {
        ChatConfigurationSheet()
          .environmentObject(store)
      }
      .task {
        store.selectedProvider = "anthropic"
        store.selectedModel = "claude-sonnet-4-6"
        store.selectedAgent = "build"
        store.selectedThinking = "high"
        store.config = ConfigResponse(
          workspaceId: "ws-preview",
          workspacePath: "/Users/dev/project",
          codepilotHome: "/Users/dev/.codepilot",
          activatedProviders: [
            ProviderOption(provider: "anthropic", label: "Anthropic", models: ["claude-sonnet-4-6", "claude-opus-4-8"], modelCapabilities: nil),
            ProviderOption(provider: "openai", label: "OpenAI", models: ["gpt-4o", "gpt-4o-mini"], modelCapabilities: nil),
          ],
          agents: ["build", "plan", "explore", "life"]
        )
      }
  }
}

#Preview("配置") {
  ChatConfigurationSheetPreview()
}
#endif
