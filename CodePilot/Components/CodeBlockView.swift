import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - 代码块视图

/// 带有语法高亮风格的代码块显示组件。
/// 深色背景 + 左侧彩色强调线 + 等宽字体 + 文本可选中。
///
/// 使用示例：
/// ```swift
/// CodeBlockView(text: jsonString, language: "json", accentColor: .cdCyan)
/// ```
struct CodeBlockView: View {
  let text: String
  var language: String? = nil
  var accentColor: Color = .cdCyan
  var maxHeight: CGFloat? = 200

  @State private var isExpanded: Bool = false

  var body: some View {
    VStack(spacing: 0) {
      // 顶部语言标签栏
      HStack {
        if let language {
          Text(language)
            .font(.cdCodeSmall)
            .foregroundStyle(accentColor)
            .padding(.horizontal, CDSpacing.sm)
            .padding(.vertical, CDSpacing.xxs)
            .background(
              RoundedRectangle(cornerRadius: CDRadius.minimal)
                .fill(accentColor.opacity(0.12))
            )
        }
        Spacer()
        Button {
          #if os(iOS)
          UIPasteboard.general.string = text
          #else
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(text, forType: .string)
          #endif
        } label: {
          Image(systemName: "doc.on.doc")
            .font(.system(size: 11))
            .foregroundStyle(Color.cdMuted)
        }
        .buttonStyle(.plain)
      }
      .padding(.horizontal, CDSpacing.md)
      .padding(.vertical, CDSpacing.sm)
      .background(Color.black.opacity(0.2))

      // 代码内容
      ScrollView(.vertical) {
        Text(text)
          .font(.cdCode)
          .foregroundStyle(Color.cdTextPrimary)
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(CDSpacing.md)
      }
      .frame(maxHeight: maxHeight)
    }
    .background(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .fill(Color.cdBackground)
    )
    .overlay(alignment: .leading) {
      // 左侧强调线
      RoundedRectangle(cornerRadius: 2)
        .fill(accentColor)
        .frame(width: 3)
        .padding(.vertical, CDRadius.standard)
        .padding(.leading, 1)
    }
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .stroke(Color.cdBorder, lineWidth: 0.5)
    )
  }
}

// MARK: - 预览

#if DEBUG
struct CodeBlockViewPreview: View {
  private let sampleJSON = """
{
  "tool": "read_file",
  "input": {
    "path": "/src/App.swift",
    "offset": 0,
    "limit": 50
  },
  "status": "completed"
}
"""

  private let sampleSwift = """
import SwiftUI

@main
struct CodePilotApp: App {
  @StateObject private var store = AppStore()

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environmentObject(store)
    }
  }
}
"""

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: CDSpacing.xl) {
        Text("代码块组件").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)

        CodeBlockView(text: sampleJSON, language: "json", accentColor: .cdCyan)

        CodeBlockView(text: sampleSwift, language: "swift", accentColor: .cdPurple)
      }
      .padding()
    }
    .background(Color.cdBackground)
  }
}

#Preview("Code Block") {
  CodeBlockViewPreview()
    .preferredColorScheme(.dark)
}
#endif
