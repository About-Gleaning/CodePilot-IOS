import SwiftUI

// MARK: - CodePilot 字体层级系统
//
// 设计理念：
// - 大标题使用 SF Pro Rounded（赋予温暖、友好的开发工具调性）
// - 正文使用 SF Pro（标准可读性）
// - 代码使用 SF Mono（开发者熟悉等宽感）
// - 建立清晰的字重与字号层级，避免滥用粗体

extension Font {
  // ============================================================
  // 展示字体
  // ============================================================

  /// 导航大标题 — 28pt Bold Rounded
  static let cdLargeTitle: Font = {
    #if os(iOS)
    return .system(.largeTitle, design: .rounded).bold()
    #else
    return .system(.title, design: .rounded).bold()
    #endif
  }()

  /// 页面标题（历史、设置等）— 20pt Semibold
  static let cdTitle = Font.system(.title3, design: .default).weight(.semibold)

  // ============================================================
  // 正文层级
  // ============================================================

  /// 内容标题 / 卡片标题 — 16pt Semibold
  static let cdHeading = Font.system(.body, design: .default).weight(.semibold)

  /// 消息正文 / 配置标签 — 15pt Regular
  static let cdBody = Font.system(.subheadline, design: .default)

  /// 辅助信息 / Agent 名称 — 13pt Regular
  static let cdSubhead = Font.system(.footnote, design: .default)

  /// 时间戳 / 统计信息 — 12pt Regular
  static let cdCaption = Font.system(.caption, design: .default)

  // ============================================================
  // 等宽字体（代码专用）
  // ============================================================

  /// 代码块 / 工具输入输出 — 13pt Mono
  static let cdCode = Font.system(.caption, design: .monospaced)

  /// SSE 原始数据 / 事件细节 — 11pt Mono
  static let cdCodeSmall: Font = {
    #if os(iOS)
    return .system(size: 11, weight: .regular, design: .monospaced)
    #else
    return .system(.caption2, design: .monospaced)
    #endif
  }()

  // ============================================================
  // 数字 / 数据专用
  // ============================================================

  /// 等宽数字（用于序列号、时间戳等）— 13pt
  static let cdNumeric = Font.system(.caption, design: .monospaced).monospacedDigit()
}

// MARK: - 行高辅助修饰器

struct CDLineHeightModifier: ViewModifier {
  let lineHeight: CGFloat

  func body(content: Content) -> some View {
    content
      .lineSpacing(lineHeight - Font.cdBody.lineHeight)
      .padding(.vertical, (lineHeight - Font.cdBody.lineHeight) / 2)
  }
}

extension View {
  /// 设置自定义行高（近似值，SwiftUI 不支持精确行高）
  func cdLineHeight(_ height: CGFloat) -> some View {
    modifier(CDLineHeightModifier(lineHeight: height))
  }
}

// MARK: - 行高辅助

extension Font {
  /// 获取当前字体的近似行高（供 CDLineHeightModifier 使用）
  var lineHeight: CGFloat {
    #if os(iOS)
    return UIFont.preferredFont(forTextStyle: .body).lineHeight
    #else
    return 18
    #endif
  }
}

// MARK: - 预览辅助

#if DEBUG

struct CDFontPreview: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        fontSection("展示字体") {
          fontSample("cdLargeTitle", font: .cdLargeTitle, text: "CodePilot")
          fontSample("cdTitle", font: .cdTitle, text: "History · Settings")
        }
        fontSection("正文层级") {
          fontSample("cdHeading", font: .cdHeading, text: "Session Title / Card Heading")
          fontSample("cdBody", font: .cdBody, text: "消息正文内容，用于主要的对话交流文字。这是默认的阅读字号。")
          fontSample("cdSubhead", font: .cdSubhead, text: "辅助信息 · Agent 名称 · Model 标识")
          fontSample("cdCaption", font: .cdCaption, text: "2026-06-17 14:32:15 · seq #42")
        }
        fontSection("等宽字体") {
          fontSample("cdCode", font: .cdCode, text: "let store = AppStore() // 代码块与工具输入输出")
          fontSample("cdCodeSmall", font: .cdCodeSmall, text: "{\"eventType\": \"llm_delta\", \"seq\": 42}")
        }
      }
      .padding()
    }
    .background(Color.cdBackground)
  }

  @ViewBuilder
  private func fontSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.headline)
        .foregroundStyle(Color.cdTextPrimary)
      VStack(alignment: .leading, spacing: 10) {
        content()
      }
    }
  }

  private func fontSample(_ name: String, font: Font, text: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(name)
        .font(.cdCaption)
        .foregroundStyle(Color.cdMuted)
      Text(text)
        .font(font)
        .foregroundStyle(Color.cdTextPrimary)
    }
  }
}

#Preview("Fonts") {
  CDFontPreview()
}
#endif
