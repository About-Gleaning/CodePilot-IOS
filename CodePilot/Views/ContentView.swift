import SwiftUI

// MARK: - Tab 枚举

enum CDTab: Int, CaseIterable {
  case chat = 0
  case history
  case tasks
  case settings

  var systemImage: String {
    switch self {
    case .chat: return "message"
    case .history: return "clock"
    case .tasks: return "calendar.badge.clock"
    case .settings: return "gearshape"
    }
  }

  var label: String {
    switch self {
    case .chat: return "对话"
    case .history: return "历史"
    case .tasks: return "任务"
    case .settings: return "设置"
    }
  }
}

// MARK: - 根视图

/// CodePilot 主界面 — TabView 壳。
/// 三个标签页：Chat、History、Settings。
///
/// 各页面实现文件：
/// - Views/Chat/ChatView.swift
/// - Views/History/HistoryView.swift
/// - Views/Settings/SettingsView.swift
struct ContentView: View {
  @EnvironmentObject private var store: AppStore
  @State private var selectedTab: CDTab = .chat

  var body: some View {
    TabView(selection: $selectedTab) {
      ChatView()
        .tabItem {
          Label(CDTab.chat.label, systemImage: CDTab.chat.systemImage)
        }
        .tag(CDTab.chat)

      HistoryView(onSessionSelected: {
        selectedTab = .chat
      })
        .tabItem {
          Label(CDTab.history.label, systemImage: CDTab.history.systemImage)
        }
        .tag(CDTab.history)

      TasksView(onRunSessionSelected: {
        selectedTab = .chat
      })
        .tabItem {
          Label(CDTab.tasks.label, systemImage: CDTab.tasks.systemImage)
        }
        .tag(CDTab.tasks)

      SettingsView()
        .tabItem {
          Label(CDTab.settings.label, systemImage: CDTab.settings.systemImage)
        }
        .tag(CDTab.settings)
    }
    .tint(.accentColor)
    .overlay(alignment: .top) {
      if store.isLoading {
        LoadingStateView(title: "正在同步")
          .padding(.top, 8)
      }
    }
  }
}
