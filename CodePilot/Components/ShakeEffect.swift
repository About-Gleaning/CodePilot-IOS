import SwiftUI

// MARK: - 抖动动画修饰器

/// 水平抖动效果 — 用于错误提示的视觉反馈。
///
/// 使用示例：
/// ```swift
/// Text("Connection failed")
///   .shakeEffect(trigger: errorCount)
/// ```
struct ShakeEffect: ViewModifier {
  let trigger: Int

  @State private var shakeOffset: CGFloat = 0

  func body(content: Content) -> some View {
    content
      .offset(x: shakeOffset)
      .onChange(of: trigger) { _, _ in
        performShake()
      }
  }

  private func performShake() {
    let shakeDistance: CGFloat = 5
    let duration: TimeInterval = 0.05
    let count = 6

    withAnimation(.linear(duration: duration).repeatCount(count, autoreverses: true)) {
      shakeOffset = shakeDistance
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + duration * Double(count)) {
      withAnimation(.easeOut(duration: 0.1)) {
        shakeOffset = 0
      }
    }
  }
}

extension View {
  /// 触发水平抖动动画
  /// - Parameter trigger: 变化时触发抖动（如错误计数）
  func shakeEffect(trigger: Int) -> some View {
    modifier(ShakeEffect(trigger: trigger))
  }
}

// MARK: - 弹性入场动画修饰器

/// 带延迟的从底部弹性滑入动画。
/// 用于列表项的序列入场效果。
struct StaggeredEntryModifier: ViewModifier {
  let index: Int
  let baseDelay: Double

  @State private var isVisible: Bool = false

  func body(content: Content) -> some View {
    content
      .opacity(isVisible ? 1 : 0)
      .offset(y: isVisible ? 0 : 20)
      .onAppear {
        withAnimation(
          .spring(response: 0.4, dampingFraction: 0.8)
          .delay(baseDelay * Double(index))
        ) {
          isVisible = true
        }
      }
  }
}

extension View {
  /// 序列化弹性入场（带延迟）
  /// - Parameters:
  ///   - index: 元素索引（决定延迟量）
  ///   - baseDelay: 每个元素的基础延迟（默认 0.05 秒）
  func staggeredEntry(index: Int, baseDelay: Double = 0.05) -> some View {
    modifier(StaggeredEntryModifier(index: index, baseDelay: baseDelay))
  }
}

// MARK: - 预览

#if DEBUG
struct ShakeEffectPreview: View {
  @State private var shakeCount = 0
  @State private var demoVisible = false

  var body: some View {
    VStack(spacing: CDSpacing.xxxl) {
      // 抖动效果预览
      VStack(spacing: CDSpacing.lg) {
        Text("抖动效果").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)

        Text("⚠️ Connection Failed")
          .font(.cdBody)
          .foregroundStyle(Color.cdError)
          .padding()
          .cdCardStyle()
          .shakeEffect(trigger: shakeCount)

        Button("触发抖动") {
          shakeCount += 1
        }
        .buttonStyle(.bordered)
      }

      // 序列入场效果预览
      VStack(spacing: CDSpacing.md) {
        Text("序列入场").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)

        ForEach(0..<4, id: \.self) { i in
          Text("卡片 #\(i + 1)")
            .padding()
            .frame(maxWidth: .infinity)
            .cdCardStyle()
            .staggeredEntry(index: i, baseDelay: 0.15)
        }
      }
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Animations") {
  ShakeEffectPreview()
    .preferredColorScheme(.dark)
}
#endif
