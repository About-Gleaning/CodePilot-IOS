import SwiftUI

// MARK: - 紧凑配置条

/// 替换原来臃肿的配置 Picker 区域，显示为一条紧凑的配置摘要。
/// 点击整条 → 弹出配置弹窗。
///
/// 布局：
/// ```
/// [● StatusBadge] | Provider / Model     [Agent: build] [Thinking]
/// ```
struct ChatConfigurationBar: View {
  @EnvironmentObject private var store: AppStore

  @State private var showConfigSheet: Bool = false

  private var status: CDConnectionStatus {
    CDConnectionStatus(statusString: store.status?.status)
  }

  var body: some View {
    Button {
      showConfigSheet = true
    } label: {
      HStack(spacing: CDSpacing.sm) {
        // 左侧：状态徽章
        StatusBadge(status: status)

        // 分隔线
        Rectangle()
          .fill(Color.cdBorder)
          .frame(width: 1, height: 18)

        // 中部：Provider / Model
        HStack(spacing: CDSpacing.xxs) {
          Text(store.selectedProvider.isEmpty ? "—" : store.selectedProvider)
            .font(.cdSubhead.weight(.medium))
            .foregroundStyle(Color.cdTextPrimary)
          Text("/")
            .foregroundStyle(Color.cdMuted)
          Text(store.selectedModel.isEmpty ? "—" : store.selectedModel)
            .font(.cdSubhead)
            .foregroundStyle(Color.cdTextSecondary)
        }

        Spacer()

        // 右侧：Agent 标签 + Thinking 标签
        AgentTag(name: store.selectedAgent.isEmpty ? "—" : store.selectedAgent)

        if !store.selectedThinking.isEmpty {
          HStack(spacing: CDSpacing.xxs) {
            Image(systemName: "brain")
              .font(.system(size: 8))
            Text(store.selectedThinking)
              .font(.cdCaption.weight(.medium))
          }
          .foregroundStyle(Color.cdPurple)
          .padding(.horizontal, CDSpacing.sm)
          .padding(.vertical, CDSpacing.xxs)
          .background(
            Capsule()
              .fill(Color.cdPurple.opacity(0.12))
          )
          .overlay(
            Capsule()
              .stroke(Color.cdPurple.opacity(0.2), lineWidth: 0.5)
          )
        }

        // 箭头（提示可点击）
        Image(systemName: "chevron.down")
          .font(.system(size: 9, weight: .bold))
          .foregroundStyle(Color.cdMuted)
      }
      .padding(.horizontal, CDSpacing.lg)
      .padding(.vertical, CDSpacing.sm)
      .background(
        Rectangle()
          .fill(Color.cdElevated)
      )
      .overlay(alignment: .top) {
        Rectangle()
          .fill(Color.cdBorder)
          .frame(height: 0.5)
      }
    }
    .buttonStyle(.plain)
    .sheet(isPresented: $showConfigSheet) {
      ChatConfigurationSheet()
    }
  }
}

// MARK: - 预览

#if DEBUG
struct ChatConfigurationBarPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    VStack {
      ChatConfigurationBar()
      Spacer()
    }
    .background(Color.cdBackground)
    .environmentObject(store)
    .task {
      store.selectedProvider = "anthropic"
      store.selectedModel = "claude-sonnet-4-6"
      store.selectedAgent = "build"
      store.selectedThinking = "high"
    }
  }
}

#Preview("Config Bar") {
  ChatConfigurationBarPreview()
    .preferredColorScheme(.dark)
}
#endif
