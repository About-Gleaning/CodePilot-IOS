import SwiftUI

// MARK: - 历史会话行

struct HistoryCard: View {
  let session: SessionSummary

  private var status: CDConnectionStatus {
    CDConnectionStatus(statusString: session.status)
  }

  var body: some View {
    HStack(alignment: .top, spacing: CDSpacing.md) {
      Image(systemName: statusIcon)
        .foregroundStyle(status.color)
        .frame(width: 24)

      VStack(alignment: .leading, spacing: CDSpacing.xs) {
        Text(title)
          .font(.body.weight(.semibold))
          .foregroundStyle(Color.cdTextPrimary)
          .lineLimit(2)

        Text(session.preview)
          .font(.subheadline)
          .foregroundStyle(Color.cdTextSecondary)
          .lineLimit(2)

        HStack(spacing: CDSpacing.xs) {
          Text(session.agentName)
          if let model = session.model, !model.isEmpty {
            Text("·")
            Text(model)
              .lineLimit(1)
              .truncationMode(.middle)
          }
          Text("·")
          Text(session.updatedAt)
        }
        .font(.caption)
        .foregroundStyle(Color.cdMuted)
      }

      Spacer(minLength: CDSpacing.sm)

      Image(systemName: "chevron.right")
        .font(.caption.weight(.semibold))
        .foregroundStyle(Color.cdMuted)
        .padding(.top, 3)
    }
    .padding(.vertical, CDSpacing.xs)
    .contentShape(Rectangle())
  }

  private var title: String {
    if let title = session.title, !title.isEmpty {
      return title
    }
    return session.preview
  }

  private var statusIcon: String {
    switch session.status {
    case "COMPLETED": return "checkmark.circle.fill"
    case "RUNNING", "STOPPING": return "play.circle.fill"
    case "FAILED", "CANCELLED": return "xmark.circle.fill"
    default: return "circle"
    }
  }
}

#if DEBUG
#Preview("历史行") {
  List {
    HistoryCard(
      session: SessionSummary(
        sessionId: "s-1",
        title: "Refactor Networking Layer",
        preview: "用户请求重构网络层的错误处理逻辑...",
        status: "COMPLETED",
        agentName: "build",
        model: "claude-sonnet-4-6",
        updatedAt: "2 分钟前"
      )
    )
  }
}
#endif
