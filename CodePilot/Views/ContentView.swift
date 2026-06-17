import SwiftUI

// MARK: - Tab 枚举

enum CDTab: Int, CaseIterable {
  case chat = 0
  case history
  case settings

  var systemImage: String {
    switch self {
    case .chat: return "message"
    case .history: return "clock"
    case .settings: return "gearshape"
    }
  }

  var label: String {
    switch self {
    case .chat: return "Chat"
    case .history: return "History"
    case .settings: return "Settings"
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

      SettingsView()
        .tabItem {
          Label(CDTab.settings.label, systemImage: CDTab.settings.systemImage)
        }
        .tag(CDTab.settings)
    }
    .tint(Color.cdAmber)
    .overlay(alignment: .top) {
      if store.isLoading {
        ProgressView()
          .padding(10)
          .background(.thinMaterial, in: Capsule())
          .padding(.top, 8)
      }
    }
  }
}
