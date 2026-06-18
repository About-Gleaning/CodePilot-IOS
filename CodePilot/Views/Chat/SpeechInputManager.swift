import AVFoundation
import Combine
import Speech

// MARK: - 语音输入管理

/// 封装 iOS 系统语音识别能力，避免录音和识别生命周期散落在 SwiftUI 视图中。
@MainActor
final class SpeechInputManager: ObservableObject {
  @Published private(set) var isRecording = false
  @Published private(set) var liveTranscript = ""
  @Published var errorMessage: String?

  private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
  private let audioEngine = AVAudioEngine()
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var committedTranscript = ""
  private var hasAudioTap = false
  private var shouldStopAfterStart = false

  var canRecord: Bool {
    recognizer?.isAvailable == true
  }

  func startRecording() async {
    guard !isRecording else {
      return
    }

    shouldStopAfterStart = false
    errorMessage = nil
    liveTranscript = ""
    committedTranscript = ""

    guard await requestPermissions() else {
      return
    }
    guard !shouldStopAfterStart else {
      return
    }

    guard let recognizer, recognizer.isAvailable else {
      errorMessage = "当前语音识别不可用"
      return
    }

    cleanupAudio()

    let audioSession = AVAudioSession.sharedInstance()
    do {
      try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
      try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
    } catch {
      errorMessage = "无法启动麦克风"
      return
    }

    let request = SFSpeechAudioBufferRecognitionRequest()
    request.shouldReportPartialResults = true
    if recognizer.supportsOnDeviceRecognition {
      // 优先使用设备端识别，避免为了输入框转文字把音频交给后端处理。
      request.requiresOnDeviceRecognition = true
    }
    recognitionRequest = request

    let inputNode = audioEngine.inputNode
    let format = inputNode.outputFormat(forBus: 0)
    if hasAudioTap {
      inputNode.removeTap(onBus: 0)
      hasAudioTap = false
    }
    inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
      request?.append(buffer)
    }
    hasAudioTap = true

    audioEngine.prepare()
    do {
      try audioEngine.start()
      isRecording = true
      if shouldStopAfterStart {
        _ = stopRecording()
      }
    } catch {
      cleanupAudio()
      errorMessage = "录音启动失败"
      return
    }

    recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
      Task { @MainActor in
        guard let self else {
          return
        }
        if let transcript = result?.bestTranscription.formattedString {
          self.liveTranscript = transcript
          if result?.isFinal == true {
            self.committedTranscript = transcript
          }
        }
        if error != nil {
          self.stopRecording()
        }
      }
    }
  }

  @discardableResult
  func stopRecording() -> String {
    if !isRecording {
      shouldStopAfterStart = true
      cleanupAudio()
      return ""
    }
    let finalText = committedTranscript.isEmpty ? liveTranscript : committedTranscript
    cleanupAudio()
    return finalText.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private func requestPermissions() async -> Bool {
    let speechStatus = await withCheckedContinuation { continuation in
      SFSpeechRecognizer.requestAuthorization { status in
        continuation.resume(returning: status)
      }
    }
    guard speechStatus == .authorized else {
      errorMessage = "请在系统设置中允许语音识别权限"
      return false
    }

    let microphoneGranted = await withCheckedContinuation { continuation in
      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        continuation.resume(returning: granted)
      }
    }
    guard microphoneGranted else {
      errorMessage = "请在系统设置中允许麦克风权限"
      return false
    }
    return true
  }

  private func cleanupAudio() {
    if audioEngine.isRunning {
      audioEngine.stop()
    }
    if hasAudioTap {
      audioEngine.inputNode.removeTap(onBus: 0)
      hasAudioTap = false
    }
    recognitionRequest?.endAudio()
    recognitionTask?.cancel()
    recognitionRequest = nil
    recognitionTask = nil
    isRecording = false
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }
}
