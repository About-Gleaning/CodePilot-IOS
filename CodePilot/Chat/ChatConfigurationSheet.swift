import SwiftUI

// MARK: - 配置底部弹窗

/// 以底部 Sheet 形式呈现的完整配置面板。
/// 通过分段控件切换 Provider / Model / Agent / Thinking 四个配置项。
///
/// 每个配置项的选中项以琥珀色边框高亮。
/// "Apply & Close" 按钮关闭弹窗（配置已通过 Binding 实时生效）。
struct ChatConfigurationSheet: View {
  @EnvironmentObject private var store: AppStore

  @Environment(\.dismiss) private var dismiss

  @State private var selectedTab: ConfigTab = .provider

  private enum ConfigTab: String, CaseIterable {
    case provider = "Provider"
    case model = "Model"
    case agent = "Agent"
    case thinking = "Thinking"

    var systemImage: String {
      switch self {
      case .provider: return "server.rack"
      case .model: return "cpu"
      case .agent: return "hammer"
      case .thinking: return "brain.head.profile"
      }
    }
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        // 分段控件
        HStack(spacing: 0) {
          ForEach(ConfigTab.allCases, id: \.self) { tab in
            Button {
              withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = tab
              }
            } label: {
              VStack(spacing: CDSpacing.xxs) {
                Image(systemName: tab.systemImage)
                  .font(.system(size: 13))
                Text(tab.rawValue)
                  .font(.cdCaption)
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, CDSpacing.sm)
              .foregroundStyle(selectedTab == tab ? Color.cdAmber : Color.cdMuted)
              .background(
                VStack(spacing: 0) {
                  Spacer()
                  if selectedTab == tab {
                    Rectangle()
                      .fill(Color.cdAmber)
                      .frame(height: 2)
                  }
                }
              )
            }
            .buttonStyle(.plain)
          }
        }
        .padding(.horizontal, CDSpacing.lg)
        .padding(.top, CDSpacing.lg)

        Divider()
          .background(Color.cdBorder)

        // 内容区
        ScrollView {
          VStack(alignment: .leading, spacing: CDSpacing.lg) {
            switch selectedTab {
            case .provider:
              providerContent
            case .model:
              modelContent
            case .agent:
              agentContent
            case .thinking:
              thinkingContent
            }
          }
          .padding(CDSpacing.lg)
        }
      }
      .background(Color.cdBackground)
      .navigationTitle("Configuration")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Done") {
            dismiss()
          }
          .font(.cdSubhead.weight(.semibold))
          .foregroundStyle(Color.cdAmber)
        }
      }
    }
    .presentationDetents([.medium, .large])
    .presentationDragIndicator(.visible)
  }

  // MARK: - Provider 选项

  private var providerContent: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      sectionHeader("选择 Provider", "AI 服务提供商")

      if store.providerOptions.isEmpty {
        emptyHint("暂无可用 Provider，请检查后端连接")
      } else {
        ForEach(store.providerOptions) { option in
          SelectableRow(
            title: option.label,
            subtitle: option.provider,
            isSelected: store.selectedProvider == option.provider
          ) {
            store.updateProvider(option.provider)
          }
        }
      }
    }
  }

  // MARK: - Model 选项

  private var modelContent: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      sectionHeader("选择 Model", "\(store.selectedProvider) 支持的模型列表")

      if store.modelOptions.isEmpty {
        emptyHint("该 Provider 暂无可用模型")
      } else {
        ForEach(store.modelOptions, id: \.self) { model in
          SelectableRow(
            title: model,
            subtitle: nil,
            isSelected: store.selectedModel == model
          ) {
            store.updateModel(model)
          }
        }
      }
    }
  }

  // MARK: - Agent 选项

  private var agentContent: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      sectionHeader("选择 Agent", "AI 代理的角色类型")

      let agents = store.config?.agents ?? ["build"]
      ForEach(agents, id: \.self) { agent in
        SelectableRow(
          title: agent,
          subtitle: agentDescription(agent),
          isSelected: store.selectedAgent == agent
        ) {
          store.selectedAgent = agent
        }
      }
    }
  }

  // MARK: - Thinking 选项

  private var thinkingContent: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      sectionHeader("Thinking 配置", "控制模型的思考深度")

      if store.thinkingOptions.isEmpty {
        emptyHint("当前模型不支持 Thinking 配置")
      } else {
        ForEach(store.thinkingOptions, id: \.self) { option in
          SelectableRow(
            title: option,
            subtitle: nil,
            isSelected: store.selectedThinking == option
          ) {
            store.selectedThinking = option
          }
        }
      }
    }
  }

  // MARK: - 辅助视图

  private func sectionHeader(_ title: String, _ subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: CDSpacing.xxs) {
      Text(title)
        .font(.cdHeading)
        .foregroundStyle(Color.cdTextPrimary)
      Text(subtitle)
        .font(.cdCaption)
        .foregroundStyle(Color.cdTextSecondary)
    }
  }

  private func emptyHint(_ text: String) -> some View {
    HStack {
      Image(systemName: "exclamationmark.triangle")
        .foregroundStyle(Color.cdWarning)
      Text(text)
        .font(.cdBody)
        .foregroundStyle(Color.cdTextSecondary)
    }
    .padding()
    .frame(maxWidth: .infinity)
    .cdCardStyle()
  }

  private func agentDescription(_ agent: String) -> String? {
    switch agent {
    case "build": return "执行编码任务，如实现功能、修复 Bug"
    case "plan": return "规划架构方案，设计实现路线"
    case "explore": return "搜索代码库，分析代码结构"
    case "life": return "通用对话模式"
    default: return nil
    }
  }
}

// MARK: - 可选中行组件

private struct SelectableRow: View {
  let title: String
  let subtitle: String?
  let isSelected: Bool
  let action: () -> Void

  var body: some View {
    Button {
      action()
    } label: {
      HStack(spacing: CDSpacing.md) {
        VStack(alignment: .leading, spacing: 2) {
          Text(title)
            .font(.cdBody.weight(.medium))
            .foregroundStyle(isSelected ? Color.cdAmber : Color.cdTextPrimary)
          if let subtitle {
            Text(subtitle)
              .font(.cdCaption)
              .foregroundStyle(Color.cdTextSecondary)
              .lineLimit(1)
          }
        }

        Spacer()

        if isSelected {
          Image(systemName: "checkmark.circle.fill")
            .font(.system(size: 18))
            .foregroundStyle(Color.cdAmber)
        } else {
          Image(systemName: "circle")
            .font(.system(size: 18))
            .foregroundStyle(Color.cdMuted.opacity(0.4))
        }
      }
      .padding(CDSpacing.md)
      .background(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .fill(isSelected ? Color.cdAmber.opacity(0.06) : Color.cdSurface)
      )
      .overlay(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .stroke(
            isSelected ? Color.cdAmber.opacity(0.4) : Color.cdBorder,
            lineWidth: isSelected ? 1 : 0.5
          )
      )
    }
    .buttonStyle(.plain)
  }
}

// MARK: - 预览

#if DEBUG
struct ChatConfigurationSheetPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    Text("Tap to show config")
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
            ProviderOption(provider: "anthropic", label: "Anthropic", models: ["claude-sonnet-4-6", "claude-opus-4-8", "claude-haiku-4-5"], modelCapabilities: nil),
            ProviderOption(provider: "openai", label: "OpenAI", models: ["gpt-4o", "gpt-4o-mini"], modelCapabilities: nil),
          ],
          agents: ["build", "plan", "explore", "life"]
        )
      }
  }
}

#Preview("Config Sheet") {
  ChatConfigurationSheetPreview()
}
#endif
