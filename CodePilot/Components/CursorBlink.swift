import SwiftUI

// MARK: - 闪烁光标修饰器

/// 在视图末尾添加一个闪烁的光标字符 `|`
///
/// 典型用法（配合 AnimatedText）：
/// ```swift
/// Text(displayedText)
///   .cursorBlink(isActive: isStreaming)
/// ```
struct CursorBlink: ViewModifier {
  let isActive: Bool
  let color: Color

  @State private var opacity: Double = 1.0

  func body(content: Content) -> some View {
    HStack(spacing: 0) {
      content
      if isActive {
        Text("|")
          .foregroundStyle(color)
          .opacity(opacity)
          .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
              opacity = 0.0
            }
          }
      }
    }
  }
}

extension View {
  /// 在视图末尾添加闪烁光标
  /// - Parameters:
  ///   - isActive: 是否显示光标并闪烁
  ///   - color: 光标颜色（默认青色）
  func cursorBlink(isActive: Bool, color: Color = .cdCyan) -> some View {
    modifier(CursorBlink(isActive: isActive, color: color))
  }
}

// MARK: - 预览

#if DEBUG
struct CursorBlinkPreview: View {
  var body: some View {
    VStack(spacing: 20) {
      Text("正在输出")
        .font(.cdBody)
        .foregroundStyle(Color.cdCyan)
        .cursorBlink(isActive: true)

      Text("已完成")
        .font(.cdBody)
        .foregroundStyle(Color.cdTextPrimary)
        .cursorBlink(isActive: false)
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Cursor") {
  CursorBlinkPreview()
    .preferredColorScheme(.dark)
}
#endif
