import SwiftUI

// MARK: - 连接状态枚举

/// CodePilot 会话状态，用于驱动状态徽章的颜色与动画
enum CDConnectionStatus: Equatable {
  case connected
  case running
  case completed
  case failed
  case waitingHuman
  case disconnected

  /// 从后端状态字符串映射
  init(statusString: String?) {
    guard let status = statusString else {
      self = .disconnected
      return
    }
    switch status {
    case "RUNNING", "STOPPING":
      self = .running
    case "COMPLETED":
      self = .completed
    case "FAILED", "CANCELLED":
      self = .failed
    case "WAITING_HUMAN":
      self = .waitingHuman
    case "IDLE":
      self = .connected
    default:
      self = .disconnected
    }
  }

  var displayText: String {
    switch self {
    case .connected: return "CONNECTED"
    case .running: return "RUNNING"
    case .completed: return "COMPLETED"
    case .failed: return "FAILED"
    case .waitingHuman: return "WAITING"
    case .disconnected: return "OFFLINE"
    }
  }

  var color: Color {
    switch self {
    case .connected: return .cdSuccess
    case .running: return .cdWarning
    case .completed: return .cdSuccess
    case .failed: return .cdError
    case .waitingHuman: return .cdPurple
    case .disconnected: return .cdMuted
    }
  }

  var shouldPulse: Bool {
    self == .running || self == .waitingHuman
  }
}

// MARK: - 状态徽章视图

/// 带脉冲动画胶囊形状态指示器
///
/// 示例用法：
/// ```swift
/// StatusBadge(status: .running)
/// StatusBadge(statusString: store.status?.status)
/// ```
struct StatusBadge: View {
  let status: CDConnectionStatus

  init(status: CDConnectionStatus) {
    self.status = status
  }

  init(statusString: String?) {
    self.status = CDConnectionStatus(statusString: statusString)
  }

  var body: some View {
    HStack(spacing: CDSpacing.xs) {
      // 脉冲圆点
      Circle()
        .fill(status.color)
        .frame(width: 7, height: 7)
        .phaseAnimator(
          [false, true],
          trigger: status,
          content: { view, phase in
            view
              .scaleEffect(status.shouldPulse && phase ? 1.5 : 1.0)
              .opacity(status.shouldPulse && !phase ? 0.5 : 1.0)
          },
          animation: { phase in
            if status.shouldPulse {
              return .easeInOut(duration: 1.2).repeatForever(autoreverses: true)
            } else {
              return .easeInOut(duration: 0.3)
            }
          }
        )

      // 状态文本
      Text(status.displayText)
        .font(.cdCaption.weight(.semibold))
        .foregroundStyle(status.color)
    }
    .padding(.horizontal, CDSpacing.sm)
    .padding(.vertical, CDSpacing.xxs)
    .background(
      Capsule()
        .fill(status.color.opacity(0.12))
    )
    .overlay(
      Capsule()
        .stroke(status.color.opacity(0.25), lineWidth: 0.5)
    )
  }
}

// MARK: - 简洁版状态徽章（仅圆点 + 脉冲，无文字）

struct StatusDot: View {
  let status: CDConnectionStatus

  var body: some View {
    Circle()
      .fill(status.color)
      .frame(width: 8, height: 8)
      .phaseAnimator(
        [false, true],
        trigger: status,
        content: { view, phase in
          view
            .scaleEffect(status.shouldPulse && phase ? 1.6 : 1.0)
            .opacity(status.shouldPulse && !phase ? 0.4 : 1.0)
        },
        animation: { phase in
          if status.shouldPulse {
            return .easeInOut(duration: 1.2).repeatForever(autoreverses: true)
          } else {
            return .easeInOut(duration: 0.3)
          }
        }
      )
  }
}

// MARK: - 预览

#if DEBUG
struct StatusBadgePreview: View {
  var body: some View {
    VStack(spacing: CDSpacing.lg) {
      ForEach([
        CDConnectionStatus.connected,
        CDConnectionStatus.running,
        CDConnectionStatus.completed,
        CDConnectionStatus.failed,
        CDConnectionStatus.waitingHuman,
        CDConnectionStatus.disconnected,
      ], id: \.displayText) { status in
        HStack(spacing: CDSpacing.xl) {
          StatusBadge(status: status)
          StatusDot(status: status)
        }
      }
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Status Badges") {
  StatusBadgePreview()
    .preferredColorScheme(.dark)
}
#endif
