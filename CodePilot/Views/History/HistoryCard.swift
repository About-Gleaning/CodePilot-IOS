import SwiftUI

// MARK: - 历史会话卡片

/// 单张历史会话卡片：
/// - 左侧 3px 状态色条（绿=完成、橙=运行中、红=失败、灰=空闲）
/// - 标题 + 预览（最多 2 行）
/// - 底部元数据行（Agent · Model · 相对时间）
struct HistoryCard: View {
  let session: SessionSummary
  let onTap: () -> Void

  private var statusColor: Color {
    switch session.status {
    case "COMPLETED": return .cdSuccess
    case "RUNNING", "STOPPING": return .cdWarning
    case "FAILED", "CANCELLED": return .cdError
    default: return .cdMuted
    }
  }

  private var statusIcon: String {
    switch session.status {
    case "COMPLETED": return "checkmark.circle.fill"
    case "RUNNING", "STOPPING": return "arrow.triangle.turn.up.right.diamond.fill"
    case "FAILED", "CANCELLED": return "xmark.circle.fill"
    default: return "circle"
    }
  }

  var body: some View {
    Button {
      onTap()
    } label: {
      HStack(spacing: 0) {
        // 左侧状态色条
        RoundedRectangle(cornerRadius: 2)
          .fill(statusColor)
          .frame(width: 3)
          .padding(.vertical, CDSpacing.lg)

        // 卡片内容
        VStack(alignment: .leading, spacing: CDSpacing.sm) {
          // 标题行
          HStack(spacing: CDSpacing.sm) {
            Image(systemName: statusIcon)
              .font(.system(size: 12))
              .foregroundStyle(statusColor)

            Text(session.title?.isEmpty == false ? session.title! : session.preview)
              .font(.cdHeading)
              .foregroundStyle(Color.cdTextPrimary)
              .lineLimit(2)

            Spacer()
          }

          // 预览文字
          if session.title?.isEmpty == false {
            Text(session.preview)
              .font(.cdBody)
              .foregroundStyle(Color.cdTextSecondary)
              .lineLimit(2)
          }

          // 底部元数据
          HStack(spacing: CDSpacing.sm) {
            HStack(spacing: CDSpacing.xxs) {
              Image(systemName: "hammer")
                .font(.system(size: 9))
              Text(session.agentName)
            }
            .foregroundStyle(Color.cdCyan)

            Text("·")
              .foregroundStyle(Color.cdMuted)

            if let model = session.model {
              Text(model)
                .foregroundStyle(Color.cdMuted)
            }

            Spacer()

            Text(session.updatedAt)
              .foregroundStyle(Color.cdMuted)
          }
          .font(.cdCaption)
        }
        .padding(CDSpacing.lg)
      }
      .background(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .fill(Color.cdSurface)
      )
      .overlay(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .stroke(Color.cdBorder, lineWidth: 0.5)
      )
    }
    .buttonStyle(.plain)
  }
}

// MARK: - 预览

#if DEBUG
struct HistoryCardPreview: View {
  var body: some View {
    VStack(spacing: CDSpacing.lg) {
      HistoryCard(
        session: SessionSummary(
          sessionId: "s-1",
          title: "Refactor Networking Layer",
          preview: "用户请求重构网络层的错误处理逻辑...",
          status: "COMPLETED",
          agentName: "build",
          model: "claude-sonnet-4-6",
          updatedAt: "2 分钟前"
        ),
        onTap: {}
      )
      HistoryCard(
        session: SessionSummary(
          sessionId: "s-2",
          title: nil,
          preview: "帮我分析这个项目的整体架构和模块依赖关系",
          status: "RUNNING",
          agentName: "explore",
          model: "claude-haiku-4-5",
          updatedAt: "刚刚"
        ),
        onTap: {}
      )
      HistoryCard(
        session: SessionSummary(
          sessionId: "s-3",
          title: "Fix Build Error",
          preview: "编译失败，需要排查 Swift 类型不匹配问题",
          status: "FAILED",
          agentName: "build",
          model: "gpt-4o",
          updatedAt: "1 小时前"
        ),
        onTap: {}
      )
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("History Cards") {
  HistoryCardPreview()
    .preferredColorScheme(.dark)
}
#endif
