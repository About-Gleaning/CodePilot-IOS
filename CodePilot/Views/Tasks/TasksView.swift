import SwiftUI

// MARK: - 定时任务页面

/// 移动端只提供查看和启停，避免误改 Web 端完整调度配置。
struct TasksView: View {
  @EnvironmentObject private var store: AppStore

  var onRunSessionSelected: () -> Void = {}

  @State private var pendingToggleTask: ScheduleTask?

  private var visibleRuns: [ScheduleRun] {
    var seen = Set<String>()
    return (store.activeScheduleRuns + store.recentScheduleRuns).filter { run in
      if seen.contains(run.id) {
        return false
      }
      seen.insert(run.id)
      return true
    }
  }

  private var enabledTaskCount: Int {
    store.schedules.filter(\.enabled).count
  }

  var body: some View {
    NavigationStack {
      List {
        overviewSection

        if let error = store.scheduleError {
          Section {
            ErrorStateBanner(message: error)
          }
        }

        scheduleSection
        runSection
      }
      .listStyle(.insetGrouped)
      .navigationTitle("任务")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            Task { await store.refreshSchedules() }
          } label: {
            Label("刷新", systemImage: "arrow.clockwise")
          }
          .disabled(store.isScheduleLoading)
        }
      }
      .overlay(alignment: .top) {
        if store.isScheduleLoading {
          LoadingStateView(title: "正在同步任务")
            .padding(.top, 8)
        }
      }
      .refreshable {
        await store.refreshSchedules()
      }
      .task {
        await store.refreshSchedules()
      }
      .confirmationDialog("更新定时任务状态？", isPresented: pendingToggleBinding, titleVisibility: .visible) {
        if let task = pendingToggleTask {
          if task.enabled {
            Button("关闭定时任务", role: .destructive) {
              Task {
                await store.toggleScheduleEnabled(task)
                pendingToggleTask = nil
              }
            }
          } else {
            Button("开启定时任务") {
              Task {
                await store.toggleScheduleEnabled(task)
                pendingToggleTask = nil
              }
            }
          }
        }
        Button("取消", role: .cancel) {
          pendingToggleTask = nil
        }
      } message: {
        if let task = pendingToggleTask {
          Text("任务「\(task.name)」将在后端调度中\(task.enabled ? "停止自动运行" : "恢复自动运行")。")
        }
      }
    }
  }

  private var pendingToggleBinding: Binding<Bool> {
    Binding(
      get: { pendingToggleTask != nil },
      set: { isPresented in
        if !isPresented {
          pendingToggleTask = nil
        }
      }
    )
  }

  private var overviewSection: some View {
    Section {
      HStack(spacing: CDSpacing.lg) {
        MetricValue(title: "运行中", value: String(store.activeScheduleRuns.count), icon: "play.circle.fill", color: .cdWarning)
        Divider()
        MetricValue(title: "已启用", value: "\(enabledTaskCount)/\(store.schedules.count)", icon: "calendar.badge.clock", color: .cdInfo)
      }
      .padding(.vertical, CDSpacing.xs)
    }
  }

  private var scheduleSection: some View {
    Section {
      if store.schedules.isEmpty {
        EmptyStateView(systemImage: "calendar", title: "暂无定时任务", message: "后端返回任务后会显示在这里。")
      } else {
        ForEach(store.schedules) { task in
          ScheduleTaskRow(task: task) {
            pendingToggleTask = task
          }
          .disabled(store.isScheduleLoading)
        }
      }
    } header: {
      Text("定时任务")
    } footer: {
      Text("移动端只支持查看和启停，任务内容请在完整配置端维护。")
    }
  }

  private var runSection: some View {
    Section {
      if visibleRuns.isEmpty {
        EmptyStateView(systemImage: "tray", title: "暂无运行记录", message: "定时任务执行后，最近记录会显示在这里。")
      } else {
        ForEach(visibleRuns) { run in
          ScheduleRunRow(run: run) {
            guard let sessionId = run.sessionId else { return }
            Task {
              await store.loadSession(sessionId)
              onRunSessionSelected()
            }
          }
        }
      }
    } header: {
      Text("运行记录")
    }
  }
}

private struct MetricValue: View {
  let title: String
  let value: String
  let icon: String
  let color: Color

  var body: some View {
    HStack(spacing: CDSpacing.sm) {
      Image(systemName: icon)
        .foregroundStyle(color)
      VStack(alignment: .leading, spacing: 2) {
        Text(title)
          .font(.caption)
          .foregroundStyle(Color.cdTextSecondary)
        Text(value)
          .font(.headline.monospacedDigit())
          .foregroundStyle(Color.cdTextPrimary)
      }
      Spacer()
    }
  }
}

private struct ScheduleTaskRow: View {
  let task: ScheduleTask
  let onToggle: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: CDSpacing.sm) {
      HStack(alignment: .top, spacing: CDSpacing.md) {
        VStack(alignment: .leading, spacing: CDSpacing.xs) {
          HStack(spacing: CDSpacing.sm) {
            Text(task.enabled ? "已启用" : "已关闭")
              .cdBadgeStyle(color: task.enabled ? .cdSuccess : .cdMuted)
            Text(task.agentName)
              .font(.caption)
              .foregroundStyle(Color.cdTextSecondary)
          }

          Text(task.name)
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.cdTextPrimary)
            .lineLimit(2)

          Text(formatScheduleTrigger(task.trigger))
            .font(.subheadline)
            .foregroundStyle(Color.cdTextSecondary)
            .lineLimit(2)
        }

        Spacer()

        Button(action: onToggle) {
          Label(task.enabled ? "关闭" : "开启", systemImage: task.enabled ? "pause.fill" : "play.fill")
            .labelStyle(.iconOnly)
            .frame(width: 36, height: 36)
            .background(Color.cdSurfaceHigh, in: Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(task.enabled ? Color.cdWarning : Color.cdSuccess)
        .accessibilityLabel(task.enabled ? "关闭定时任务" : "开启定时任务")
      }

      VStack(alignment: .leading, spacing: CDSpacing.xs) {
        metaRow(icon: "clock", label: "下次", value: task.nextRunAt.map(formatScheduleDate) ?? "-")
        metaRow(icon: "folder", label: "目录", value: task.workingDir)
        metaRow(icon: "cpu", label: "模型", value: "\(task.provider) · \(task.model)")
      }
    }
    .padding(.vertical, CDSpacing.xs)
  }

  private func metaRow(icon: String, label: String, value: String) -> some View {
    Label {
      Text("\(label)：\(value)")
        .lineLimit(1)
        .truncationMode(.middle)
    } icon: {
      Image(systemName: icon)
    }
    .font(.caption)
    .foregroundStyle(Color.cdMuted)
  }
}

private struct ScheduleRunRow: View {
  let run: ScheduleRun
  let onTap: () -> Void

  private var statusColor: Color {
    switch run.status {
    case "completed":
      return .cdSuccess
    case "running", "pending":
      return .cdWarning
    case "failed", "timeout", "interrupted":
      return .cdError
    default:
      return .cdMuted
    }
  }

  var body: some View {
    Button(action: onTap) {
      HStack(alignment: .top, spacing: CDSpacing.md) {
        Image(systemName: run.sessionId == nil ? "circle" : "doc.text")
          .foregroundStyle(statusColor)
          .frame(width: 22)

        VStack(alignment: .leading, spacing: CDSpacing.xs) {
          HStack(spacing: CDSpacing.sm) {
            Text(run.status)
              .cdBadgeStyle(color: statusColor)
            Text(run.taskName)
              .font(.body.weight(.semibold))
              .foregroundStyle(Color.cdTextPrimary)
              .lineLimit(1)
          }

          Text(formatScheduleDate(run.finishedAt ?? run.startedAt ?? run.scheduledAt))
            .font(.caption)
            .foregroundStyle(Color.cdTextSecondary)

          if let summary = run.summary, !summary.isEmpty {
            Text(summary)
              .font(.subheadline)
              .foregroundStyle(Color.cdTextSecondary)
              .lineLimit(2)
          } else if let error = run.error, !error.isEmpty {
            Text(error)
              .font(.subheadline)
              .foregroundStyle(Color.cdError)
              .lineLimit(2)
          }
        }

        Spacer()

        if run.sessionId != nil {
          Image(systemName: "chevron.right")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.cdMuted)
        }
      }
      .padding(.vertical, CDSpacing.xs)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(run.sessionId == nil)
    .opacity(run.sessionId == nil ? 0.65 : 1)
  }
}

private let scheduleWeekdays = [
  1: "周一",
  2: "周二",
  3: "周三",
  4: "周四",
  5: "周五",
  6: "周六",
  7: "周日",
]

private func formatScheduleTrigger(_ trigger: ScheduleTrigger) -> String {
  switch trigger.kind {
  case "once":
    return "单次 \(trigger.runAt.map(formatScheduleDate) ?? "-")"
  case "interval":
    return "每 \(trigger.intervalSeconds.map(String.init) ?? "-") 秒"
  case "weekly":
    let weekday = scheduleWeekdays[trigger.dayOfWeek ?? 0] ?? "-"
    return "每\(weekday) \(trigger.timeOfDay ?? "-")\(trigger.timezone.map { " \($0)" } ?? "")"
  case "daily":
    return "每日 \(trigger.timeOfDay ?? "-")\(trigger.timezone.map { " \($0)" } ?? "")"
  default:
    return trigger.kind
  }
}

private func formatScheduleDate(_ value: String) -> String {
  if let date = ISO8601DateFormatter.cdSchedule.date(from: value) ?? ISO8601DateFormatter.cdScheduleFractional.date(from: value) {
    return date.formatted(date: .abbreviated, time: .shortened)
  }
  return value
}

private extension ISO8601DateFormatter {
  static let cdSchedule: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()

  static let cdScheduleFractional: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
  }()
}
