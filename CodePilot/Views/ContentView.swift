import SwiftUI
#if os(iOS)
import UIKit
#endif

struct ContentView: View {
  @EnvironmentObject private var store: AppStore

  var body: some View {
    TabView {
      ChatView()
        .tabItem {
          Label("Chat", systemImage: "message")
        }

      HistoryView()
        .tabItem {
          Label("History", systemImage: "clock")
        }

      EventsView()
        .tabItem {
          Label("Events", systemImage: "dot.radiowaves.left.and.right")
        }

      SettingsView()
        .tabItem {
          Label("Settings", systemImage: "gearshape")
        }
    }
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

struct ChatView: View {
  @EnvironmentObject private var store: AppStore
  @FocusState private var promptFocused: Bool

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        configurationBar
        Divider()
        messageList
        Divider()
        composer
      }
      .navigationTitle("CodePilot")
      .toolbar {
        #if os(iOS)
        ToolbarItem(placement: .topBarLeading) {
          Button {
            store.newSession()
          } label: {
            Label("New", systemImage: "plus")
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          refreshButton
        }
        #else
        ToolbarItem {
          Button {
            store.newSession()
          } label: {
            Label("New", systemImage: "plus")
          }
        }
        ToolbarItem {
          refreshButton
        }
        #endif
      }
    }
  }

  private var refreshButton: some View {
    Button {
      Task { await store.refreshAll() }
    } label: {
      Label("Refresh", systemImage: "arrow.clockwise")
    }
  }

  private var configurationBar: some View {
    VStack(spacing: 10) {
      if let error = store.errorMessage {
        Text(error)
          .font(.footnote)
          .foregroundStyle(.red)
          .frame(maxWidth: .infinity, alignment: .leading)
      }

      HStack {
        Picker("Provider", selection: Binding(
          get: { store.selectedProvider },
          set: { store.updateProvider($0) }
        )) {
          ForEach(store.providerOptions) { provider in
            Text(provider.label).tag(provider.provider)
          }
        }
        .pickerStyle(.menu)

        Picker("Model", selection: Binding(
          get: { store.selectedModel },
          set: { store.updateModel($0) }
        )) {
          ForEach(store.modelOptions, id: \.self) { model in
            Text(model).tag(model)
          }
        }
        .pickerStyle(.menu)
      }

      HStack {
        Picker("Agent", selection: $store.selectedAgent) {
          ForEach(store.config?.agents ?? ["build"], id: \.self) { agent in
            Text(agent).tag(agent)
          }
        }
        .pickerStyle(.segmented)

        if !store.thinkingOptions.isEmpty {
          Picker("Thinking", selection: $store.selectedThinking) {
            ForEach(store.thinkingOptions, id: \.self) { option in
              Text(option).tag(option)
            }
          }
          .pickerStyle(.menu)
        }
      }

      HStack {
        statusBadge
        Text(store.streamState)
          .font(.caption)
          .foregroundStyle(.secondary)
        Spacer()
        if store.isRunning {
          Button(role: .destructive) {
            Task { await store.stop() }
          } label: {
            Label("Stop", systemImage: "stop.fill")
          }
          .buttonStyle(.bordered)
        }
      }
    }
    .padding()
    .background(secondaryBackgroundColor)
  }

  private var statusBadge: some View {
    Text(store.status?.status ?? "DISCONNECTED")
      .font(.caption.weight(.semibold))
      .padding(.horizontal, 10)
      .padding(.vertical, 5)
      .background(statusColor.opacity(0.14), in: Capsule())
      .foregroundStyle(statusColor)
  }

  private var statusColor: Color {
    switch store.status?.status {
    case "RUNNING", "STOPPING":
      return .orange
    case "COMPLETED":
      return .green
    case "FAILED", "CANCELLED":
      return .red
    case "WAITING_HUMAN":
      return .purple
    default:
      return .secondary
    }
  }

  private var messageList: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 14) {
          if store.messages.isEmpty && store.liveDelta.isEmpty {
            ContentUnavailableView(
              "Ready",
              systemImage: "sparkles",
              description: Text("选择模型后发送任务，实时输出会出现在这里。")
            )
            .padding(.top, 80)
          }

          ForEach(store.messages) { message in
            MessageBubble(message: message)
              .id(message.id)
          }

          if !store.liveReasoningDelta.isEmpty {
            LiveBubble(title: "Reasoning", text: store.liveReasoningDelta, tint: .purple)
              .id("live-reasoning")
          }

          if !store.liveDelta.isEmpty {
            LiveBubble(title: "Assistant", text: store.liveDelta, tint: .blue)
              .id("live-delta")
          }
        }
        .padding()
      }
      .onChange(of: store.messages.count) { _, _ in
        scrollToBottom(proxy)
      }
      .onChange(of: store.liveDelta) { _, _ in
        scrollToBottom(proxy)
      }
    }
  }

  private var composer: some View {
    VStack(spacing: 10) {
      TextEditor(text: $store.prompt)
        .focused($promptFocused)
        .frame(minHeight: 72, maxHeight: 120)
        .padding(8)
        .background(secondaryBackgroundColor, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
          RoundedRectangle(cornerRadius: 8)
            .stroke(separatorColor, lineWidth: 0.5)
        )

      HStack {
        Text(store.config?.workspacePath ?? store.baseURLText)
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)

        Spacer()

        Button {
          Task { await store.sendPrompt() }
          promptFocused = false
        } label: {
          Label("Send", systemImage: "paperplane.fill")
        }
        .buttonStyle(.borderedProminent)
        .disabled(!store.canSend || store.isRunning)
      }
    }
    .padding()
    .background(.background)
  }

  private func scrollToBottom(_ proxy: ScrollViewProxy) {
    withAnimation(.easeOut(duration: 0.18)) {
      if !store.liveDelta.isEmpty {
        proxy.scrollTo("live-delta", anchor: .bottom)
      } else if let last = store.messages.last {
        proxy.scrollTo(last.id, anchor: .bottom)
      }
    }
  }
}

struct MessageBubble: View {
  let message: MessageRecord

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(message.role == "user" ? "User" : "Assistant")
          .font(.caption.weight(.semibold))
        if let agent = message.info?.agent {
          Text(agent)
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        Spacer()
      }

      ForEach(Array(message.parts.enumerated()), id: \.offset) { _, part in
        partView(part)
      }
    }
    .padding(12)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(message.role == "user" ? Color.blue.opacity(0.10) : secondaryBackgroundColor, in: RoundedRectangle(cornerRadius: 8))
  }

  @ViewBuilder
  private func partView(_ part: MessagePart) -> some View {
    switch part.type {
    case "text", "reasoning":
      if let text = part.text, !text.isEmpty {
        Text(text)
          .font(.body)
          .textSelection(.enabled)
      }
    case "tool":
      DisclosureGroup {
        VStack(alignment: .leading, spacing: 8) {
          if let input = part.state?.input {
            Text("Input")
              .font(.caption.weight(.semibold))
            Text(input.prettyString)
              .font(.system(.caption, design: .monospaced))
              .textSelection(.enabled)
          }
          if let output = part.state?.output {
            Text("Output")
              .font(.caption.weight(.semibold))
            Text(output.prettyString)
              .font(.system(.caption, design: .monospaced))
              .textSelection(.enabled)
          }
          if let error = part.state?.error {
            Text("Error")
              .font(.caption.weight(.semibold))
            Text(error.prettyString)
              .font(.system(.caption, design: .monospaced))
              .foregroundStyle(.red)
              .textSelection(.enabled)
          }
        }
        .padding(.top, 6)
      } label: {
        HStack {
          Image(systemName: "wrench.and.screwdriver")
          Text(part.tool ?? "tool")
          Spacer()
          Text(part.state?.status ?? "running")
            .foregroundStyle(.secondary)
        }
        .font(.subheadline)
      }
    default:
      EmptyView()
    }
  }
}

struct LiveBubble: View {
  let title: String
  let text: String
  let tint: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        ProgressView()
          .controlSize(.small)
        Text(title)
          .font(.caption.weight(.semibold))
      }
      Text(text)
        .textSelection(.enabled)
    }
    .padding(12)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
  }
}

struct HistoryView: View {
  @EnvironmentObject private var store: AppStore

  var body: some View {
    NavigationStack {
      List(store.sessions) { session in
        Button {
          Task { await store.loadSession(session.sessionId) }
        } label: {
          VStack(alignment: .leading, spacing: 6) {
            Text(session.title?.isEmpty == false ? session.title! : session.preview)
              .font(.headline)
              .lineLimit(2)
            Text("\(session.status) · \(session.agentName) · \(session.model ?? "-")")
              .font(.caption)
              .foregroundStyle(.secondary)
            Text(session.updatedAt)
              .font(.caption2)
              .foregroundStyle(.secondary)
          }
          .padding(.vertical, 4)
        }
      }
      .navigationTitle("History")
      .toolbar {
        Button {
          Task { await store.refreshAll() }
        } label: {
          Label("Refresh", systemImage: "arrow.clockwise")
        }
      }
    }
  }
}

struct EventsView: View {
  @EnvironmentObject private var store: AppStore

  var body: some View {
    NavigationStack {
      List(store.events.reversed()) { event in
        VStack(alignment: .leading, spacing: 6) {
          HStack {
            Text(event.eventType)
              .font(.subheadline.weight(.semibold))
            Spacer()
            Text("#\(event.seq)")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          Text(event.data["status"]?.prettyString ?? event.data["message"]?.prettyString ?? event.createdAt)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(3)
        }
        .padding(.vertical, 4)
      }
      .navigationTitle("Events")
    }
  }
}

struct SettingsView: View {
  @EnvironmentObject private var store: AppStore

  var body: some View {
    NavigationStack {
      Form {
        Section("Backend") {
          TextField("Base URL", text: $store.baseURLText)
            #if os(iOS)
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            #endif
            .autocorrectionDisabled()
          Button("Save and reconnect") {
            Task { await store.saveBaseURLAndReconnect() }
          }
        }

        Section("Workspace") {
          LabeledContent("Status", value: store.status?.status ?? "-")
          LabeledContent("Workspace", value: store.config?.workspacePath ?? "-")
          LabeledContent("Home", value: store.config?.codepilotHome ?? "-")
        }
      }
      .navigationTitle("Settings")
    }
  }
}

private var secondaryBackgroundColor: Color {
  #if os(iOS)
  return Color(uiColor: .secondarySystemBackground)
  #else
  return Color.gray.opacity(0.12)
  #endif
}

private var separatorColor: Color {
  #if os(iOS)
  return Color(uiColor: .separator)
  #else
  return Color.gray.opacity(0.35)
  #endif
}
