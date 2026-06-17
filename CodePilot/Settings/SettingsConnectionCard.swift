import SwiftUI

// MARK: - 连接配置卡片

/// 后端连接配置卡片：
/// - Base URL 输入框 + 内联保存按钮
/// - 连接状态指示器
struct SettingsConnectionCard: View {
  @EnvironmentObject private var store: AppStore

  @State private var isSaving: Bool = false

  private var connectionStatus: CDConnectionStatus {
    CDConnectionStatus(statusString: store.status?.status)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.lg) {
      // 标题
      Text("Connection")
        .font(.cdCaption)
        .foregroundStyle(Color.cdMuted)
        .textCase(.uppercase)

      VStack(spacing: CDSpacing.md) {
        // URL 输入行
        HStack(spacing: CDSpacing.sm) {
          Image(systemName: "link")
            .font(.system(size: 14))
            .foregroundStyle(Color.cdCyan)
            .frame(width: 20)

          TextField("Backend URL", text: $store.baseURLText)
            .font(.cdCode)
            .foregroundStyle(Color.cdTextPrimary)
            #if os(iOS)
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            #endif
            .autocorrectionDisabled()

          Button {
            isSaving = true
            Task {
              await store.saveBaseURLAndReconnect()
              isSaving = false
            }
          } label: {
            if isSaving {
              ProgressView()
                .controlSize(.small)
            } else {
              Text("Save")
                .font(.cdCaption.weight(.semibold))
            }
          }
          .foregroundStyle(Color.cdAmber)
          .padding(.horizontal, CDSpacing.md)
          .padding(.vertical, CDSpacing.xs)
          .background(
            Capsule()
              .fill(Color.cdAmber.opacity(0.12))
          )
          .overlay(
            Capsule()
              .stroke(Color.cdAmber.opacity(0.25), lineWidth: 0.5)
          )
          .disabled(isSaving)
        }
        .padding(CDSpacing.md)
        .background(
          RoundedRectangle(cornerRadius: CDRadius.standard)
            .fill(Color.cdSurfaceHigh)
        )

        // 状态指示行
        HStack(spacing: CDSpacing.sm) {
          StatusDot(status: connectionStatus)
          Text("连接状态：")
            .font(.cdSubhead)
            .foregroundStyle(Color.cdTextSecondary)
          StatusBadge(status: connectionStatus)
        }
        .padding(.horizontal, CDSpacing.md)
        .padding(.bottom, CDSpacing.sm)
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
}

// MARK: - 预览

#if DEBUG
struct SettingsConnectionCardPreview: View {
  @StateObject private var store = AppStore()

  var body: some View {
    SettingsConnectionCard()
      .environmentObject(store)
      .padding()
      .background(Color.cdBackground)
  }
}

#Preview("Connection Card") {
  SettingsConnectionCardPreview()
    .preferredColorScheme(.dark)
}
#endif
