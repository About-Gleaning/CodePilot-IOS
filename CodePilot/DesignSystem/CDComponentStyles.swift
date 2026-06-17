import SwiftUI

// MARK: - 卡片样式

/// 标准卡片外观 — 背景填充 + 圆角 + 细边框
struct CDCardStyle: ViewModifier {
  let elevation: CDCardElevation

  enum CDCardElevation {
    case base       // cdSurface 背景
    case elevated   // cdSurfaceHigh 背景
    case highest    // cdHighest 背景

    var background: Color {
      switch self {
      case .base: return .cdSurface
      case .elevated: return .cdSurfaceHigh
      case .highest: return .cdHighest
      }
    }
  }

  func body(content: Content) -> some View {
    content
      .background(elevation.background, in: RoundedRectangle(cornerRadius: CDRadius.standard))
      .overlay(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .stroke(Color.cdBorder, lineWidth: 0.5)
      )
  }
}

extension View {
  /// 应用 CodePilot 卡片样式
  /// - Parameter elevation: 卡片层级（默认 `.base`）
  func cdCardStyle(elevation: CDCardStyle.CDCardElevation = .base) -> some View {
    modifier(CDCardStyle(elevation: elevation))
  }
}

// MARK: - 消息气泡样式

/// 消息气泡的外观修饰器
/// - 用户消息：右对齐，左侧琥珀色强调边框
/// - AI 消息：左对齐，左侧青色强调边框
struct CDBubbleStyle: ViewModifier {
  let role: CDBubbleRole

  enum CDBubbleRole {
    case user
    case assistant
    case reasoning  // 推理气泡（紫色）
    case live       // 实时流式气泡
  }

  var accentColor: Color {
    switch role {
    case .user: return .cdAmber
    case .assistant: return .cdCyan
    case .reasoning: return .cdPurple
    case .live: return .cdCyan
    }
  }

  var backgroundColor: Color {
    switch role {
    case .user: return .cdSurfaceHigh
    case .assistant: return .cdSurface
    case .reasoning: return .cdSurface
    case .live: return .cdSurface
    }
  }

  func body(content: Content) -> some View {
    content
      .padding(CDSpacing.md)
      .background(backgroundColor, in: RoundedRectangle(cornerRadius: CDRadius.standard))
      .overlay(
        RoundedRectangle(cornerRadius: CDRadius.standard)
          .stroke(accentColor.opacity(0.3), lineWidth: 1)
      )
      .overlay(alignment: .leading) {
        // 左侧强调色条
        RoundedRectangle(cornerRadius: 2)
          .fill(accentColor)
          .frame(width: 3)
          .padding(.vertical, CDRadius.standard)
          .padding(.leading, 1)
      }
  }
}

extension View {
  /// 应用消息气泡样式
  func cdBubbleStyle(role: CDBubbleStyle.CDBubbleRole) -> some View {
    modifier(CDBubbleStyle(role: role))
  }
}

// MARK: - 阴影修饰器

struct CDShadowModifier: ViewModifier {
  let y: CGFloat
  let blur: CGFloat

  func body(content: Content) -> some View {
    content
      .shadow(color: .black.opacity(0.15), radius: blur / 2, x: 0, y: y)
  }
}

extension View {
  /// 应用 CodePilot 标准投影
  /// - Parameter level: 阴影层级（默认 `.md`）
  func cdShadow(_ level: (y: CGFloat, blur: CGFloat) = CDShadow.md) -> some View {
    modifier(CDShadowModifier(y: level.y, blur: level.blur))
  }
}

// MARK: - 标签/徽章样式

/// 胶囊形状态标签
struct CDBadgeStyle: ViewModifier {
  let color: Color

  func body(content: Content) -> some View {
    content
      .font(.cdCaption.weight(.semibold))
      .padding(.horizontal, CDSpacing.sm)
      .padding(.vertical, CDSpacing.xxs)
      .background(color.opacity(0.15), in: Capsule())
      .foregroundStyle(color)
  }
}

extension View {
  /// 应用胶囊形标签样式
  func cdBadgeStyle(color: Color) -> some View {
    modifier(CDBadgeStyle(color: color))
  }
}

// MARK: - 内联代码样式

struct CDInlineCodeStyle: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(.cdCode)
      .padding(.horizontal, CDSpacing.xs)
      .padding(.vertical, 1)
      .background(Color.cdHighest, in: RoundedRectangle(cornerRadius: CDRadius.minimal))
      .foregroundStyle(Color.cdCyan)
  }
}

extension View {
  /// 应用内联代码样式（用于消息中的短代码片段）
  func cdInlineCodeStyle() -> some View {
    modifier(CDInlineCodeStyle())
  }
}

// MARK: - 预览

#if DEBUG
struct CDComponentStylesPreview: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: CDSpacing.xl) {
        // 卡片预览
        VStack(alignment: .leading, spacing: CDSpacing.sm) {
          Text("卡片样式").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)
          Text("Base Elevation Card")
            .padding(CDSpacing.lg)
            .frame(maxWidth: .infinity)
            .cdCardStyle(elevation: .base)
          Text("Elevated Card")
            .padding(CDSpacing.lg)
            .frame(maxWidth: .infinity)
            .cdCardStyle(elevation: .elevated)
        }

        // 气泡预览
        VStack(alignment: .leading, spacing: CDSpacing.sm) {
          Text("消息气泡").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)
          Text("这是一条用户消息")
            .frame(maxWidth: .infinity, alignment: .trailing)
            .cdBubbleStyle(role: .user)
          Text("这是 AI 助手的回复消息")
            .frame(maxWidth: .infinity, alignment: .leading)
            .cdBubbleStyle(role: .assistant)
          Text("这是推理思考过程...")
            .frame(maxWidth: .infinity, alignment: .leading)
            .cdBubbleStyle(role: .reasoning)
        }

        // 标签预览
        VStack(alignment: .leading, spacing: CDSpacing.sm) {
          Text("状态标签").font(.cdHeading).foregroundStyle(Color.cdTextPrimary)
          HStack {
            Text("CONNECTED").cdBadgeStyle(color: .cdSuccess)
            Text("RUNNING").cdBadgeStyle(color: .cdWarning)
            Text("FAILED").cdBadgeStyle(color: .cdError)
            Text("DISCONNECTED").cdBadgeStyle(color: .cdMuted)
          }
        }
      }
      .padding()
    }
    .background(Color.cdBackground)
  }
}

#Preview("Styles") {
  CDComponentStylesPreview()
    .preferredColorScheme(.dark)
}
#endif
