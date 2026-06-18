import SwiftUI

// MARK: - 通用状态视图

/// 页面级空状态，用于列表、对话和任务页的无数据场景。
struct EmptyStateView: View {
  let systemImage: String
  let title: String
  let message: String

  var body: some View {
    ContentUnavailableView(title, systemImage: systemImage, description: Text(message))
      .foregroundStyle(Color.cdTextSecondary)
      .frame(maxWidth: .infinity, minHeight: 220)
  }
}

/// 可关闭的错误提示条。错误内容来自后端时只展示可读摘要，避免泄露原始响应细节。
struct ErrorStateBanner: View {
  let message: String
  var onDismiss: (() -> Void)?

  var body: some View {
    HStack(alignment: .top, spacing: CDSpacing.sm) {
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(Color.cdError)

      Text(message)
        .font(.subheadline)
        .foregroundStyle(Color.cdTextPrimary)
        .lineLimit(3)

      Spacer(minLength: CDSpacing.sm)

      if let onDismiss {
        Button(action: onDismiss) {
          Image(systemName: "xmark")
            .font(.caption.weight(.semibold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.cdTextSecondary)
      }
    }
    .padding(CDSpacing.md)
    .background(Color.cdError.opacity(0.08), in: RoundedRectangle(cornerRadius: CDRadius.standard))
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .stroke(Color.cdError.opacity(0.16), lineWidth: 1)
    )
  }
}

struct LoadingStateView: View {
  let title: String

  var body: some View {
    HStack(spacing: CDSpacing.sm) {
      ProgressView()
        .controlSize(.small)
      Text(title)
        .font(.subheadline)
        .foregroundStyle(Color.cdTextSecondary)
    }
    .padding(.horizontal, CDSpacing.md)
    .padding(.vertical, CDSpacing.sm)
    .background(.regularMaterial, in: Capsule())
  }
}

struct InfoRowView: View {
  let icon: String
  let title: String
  let value: String
  var valueColor: Color = .cdTextSecondary

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: CDSpacing.md) {
      Image(systemName: icon)
        .foregroundStyle(Color.cdTextSecondary)
        .frame(width: 22)

      Text(title)
        .foregroundStyle(Color.cdTextPrimary)

      Spacer(minLength: CDSpacing.md)

      Text(value)
        .foregroundStyle(valueColor)
        .multilineTextAlignment(.trailing)
        .lineLimit(2)
        .truncationMode(.middle)
    }
  }
}
