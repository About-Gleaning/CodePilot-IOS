import SwiftUI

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
      HStack(spacing: CDSpacing.md) {
        StatusDot(status: status)

        VStack(alignment: .leading, spacing: 2) {
          Text(configurationTitle)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.cdTextPrimary)
            .lineLimit(1)
            .truncationMode(.middle)

          Text(configurationSubtitle)
            .font(.caption)
            .foregroundStyle(Color.cdTextSecondary)
            .lineLimit(1)
            .truncationMode(.middle)
        }

        Spacer()

        Image(systemName: "slider.horizontal.3")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(Color.cdTextSecondary)
      }
      .padding(.horizontal, CDSpacing.lg)
      .padding(.vertical, CDSpacing.md)
      .background(Color.cdElevated)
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

  private var configurationTitle: String {
    let provider = store.selectedProvider.isEmpty ? "未选择 Provider" : store.selectedProvider
    let model = store.selectedModel.isEmpty ? "未选择模型" : store.selectedModel
    return "\(provider) · \(model)"
  }

  private var configurationSubtitle: String {
    var parts = ["状态 \(status.displayText)"]
    if !store.selectedAgent.isEmpty {
      parts.append("Agent \(store.selectedAgent)")
    }
    if !store.selectedThinking.isEmpty {
      parts.append("Thinking \(store.selectedThinking)")
    }
    return parts.joined(separator: " · ")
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
