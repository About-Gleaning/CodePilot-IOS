import SwiftUI

struct ChatComposer: View {
  @Binding var prompt: String
  let canSend: Bool
  let isRunning: Bool
  var workspacePath: String?
  var onSend: () -> Void

  @StateObject private var speechInput = SpeechInputManager()
  @FocusState private var isFocused: Bool
  @State private var isPressingVoiceButton = false

  var body: some View {
    VStack(spacing: CDSpacing.xs) {
      inputPanel

      if speechInput.isRecording || !speechInput.liveTranscript.isEmpty {
        HStack(spacing: CDSpacing.xs) {
          Image(systemName: speechInput.isRecording ? "waveform" : "text.quote")
            .font(.system(size: 10, weight: .semibold))
          Text(speechInput.isRecording ? "正在听写：\(speechInput.liveTranscript)" : "已识别：\(speechInput.liveTranscript)")
            .font(.cdCaption)
            .lineLimit(1)
        }
        .foregroundStyle(speechInput.isRecording ? Color.accentColor : Color.cdMuted)
        .frame(maxWidth: .infinity, alignment: .leading)
      }

      if let error = speechInput.errorMessage {
        Label(error, systemImage: "exclamationmark.triangle.fill")
          .font(.caption)
          .foregroundStyle(Color.cdError)
          .lineLimit(2)
          .frame(maxWidth: .infinity, alignment: .leading)
      }

    }
    .padding(.horizontal, CDSpacing.md)
    .padding(.top, CDSpacing.sm)
    .padding(.bottom, CDSpacing.md)
    .background(
      Rectangle()
        .fill(Color.cdBackground)
        .overlay(alignment: .top) {
          Rectangle()
            .fill(Color.cdBorder.opacity(0.7))
            .frame(height: 0.5)
        }
    )
  }

  private var inputPanel: some View {
    VStack(spacing: CDSpacing.sm) {
      editor

      HStack(spacing: CDSpacing.sm) {
        workspaceLabel
        Spacer(minLength: CDSpacing.sm)
        voiceButton
        sendButton
      }
    }
    .padding(CDSpacing.sm)
    .background(
      RoundedRectangle(cornerRadius: CDRadius.large)
        .fill(Color.cdElevated)
    )
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.large)
        .stroke(panelBorderColor, lineWidth: isFocused || speechInput.isRecording ? 1 : 0.5)
    )
    .cdShadow(isFocused ? CDShadow.md : CDShadow.sm)
    .animation(.easeInOut(duration: 0.18), value: isFocused || speechInput.isRecording)
  }

  private var editor: some View {
    ZStack(alignment: .topLeading) {
      TextEditor(text: $prompt)
        .focused($isFocused)
        .font(.cdBody)
        .foregroundStyle(Color.cdTextPrimary)
        .frame(height: 74)
        .scrollContentBackground(.hidden)
        .padding(.horizontal, CDSpacing.xs)
        .padding(.vertical, CDSpacing.xxs)

      if prompt.isEmpty {
        Text("输入任务，或按住麦克风说给 CodePilot")
          .font(.cdBody)
          .foregroundStyle(Color.cdMuted)
          .padding(.horizontal, CDSpacing.sm)
          .padding(.top, 10)
          .allowsHitTesting(false)
      }
    }
    .background(Color.cdSurfaceHigh, in: RoundedRectangle(cornerRadius: CDRadius.medium))
  }

  @ViewBuilder
  private var workspaceLabel: some View {
    if let path = workspacePath {
      Label(path, systemImage: "folder")
        .font(.cdCaption)
        .foregroundStyle(Color.cdMuted)
        .lineLimit(1)
        .truncationMode(.middle)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  private var sendButton: some View {
    Button {
      isFocused = false
      onSend()
    } label: {
      Label("发送任务", systemImage: "paperplane.fill")
        .labelStyle(.iconOnly)
        .font(.system(size: 15, weight: .semibold))
        .foregroundStyle(canSend && !isRunning ? .white : Color.cdTextSecondary)
        .frame(width: 38, height: 34)
        .background(
          Capsule()
            .fill(canSend && !isRunning ? Color.accentColor : Color.cdHighest)
        )
    }
    .disabled(!canSend || isRunning)
    .accessibilityLabel(isRunning ? "任务运行中" : "发送任务")
  }

  private var voiceButton: some View {
    Image(systemName: speechInput.isRecording ? "mic.fill" : "mic")
      .font(.system(size: 14, weight: .semibold))
      .foregroundStyle(speechInput.isRecording ? .white : Color.cdTextSecondary)
      .frame(width: 34, height: 34)
      .background(
        Circle()
          .fill(speechInput.isRecording ? Color.accentColor : Color.cdSurfaceHigh)
      )
      .overlay(
        Circle().stroke(speechInput.isRecording ? Color.accentColor.opacity(0.4) : Color.cdBorder, lineWidth: 0.5)
      )
      .opacity(isRunning ? 0.45 : 1.0)
      .contentShape(Circle())
      .accessibilityLabel("按住语音输入")
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { _ in
            guard !isRunning, !isPressingVoiceButton else {
              return
            }
            isPressingVoiceButton = true
            isFocused = false
            Task {
              await speechInput.startRecording()
            }
          }
          .onEnded { _ in
            guard isPressingVoiceButton else {
              return
            }
            isPressingVoiceButton = false
            appendTranscript(speechInput.stopRecording())
          }
      )
      .animation(.spring(response: 0.22, dampingFraction: 0.7), value: speechInput.isRecording)
  }

  private var panelBorderColor: Color {
    if speechInput.isRecording {
      return Color.accentColor.opacity(0.75)
    }
    if isFocused {
      return Color.accentColor.opacity(0.5)
    }
    return Color.cdBorder
  }

  private func appendTranscript(_ transcript: String) {
    guard !transcript.isEmpty else {
      return
    }
    let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
    prompt = trimmedPrompt.isEmpty ? transcript : "\(trimmedPrompt) \(transcript)"
  }
}


// MARK: - 预览

#if DEBUG
struct ChatComposerPreview: View {
  @State private var prompt = ""

  var body: some View {
    VStack {
      Spacer()
      ChatComposer(
        prompt: $prompt,
        canSend: !prompt.isEmpty,
        isRunning: false,
        workspacePath: "/Users/dev/project",
        onSend: { print("Send: \(prompt)") }
      )
    }
    .background(Color.cdBackground)
  }
}

#Preview("Composer") {
  ChatComposerPreview()
    .preferredColorScheme(.dark)
}
#endif
