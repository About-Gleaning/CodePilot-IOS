import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - Hex Color Initializer

extension Color {
  /// 通过十六进制字符串创建颜色（支持 `#RGB`、`#RRGGBB`、`#RRGGBBAA` 格式）
  init(hex: String) {
    var sanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    if sanitized.hasPrefix("#") {
      sanitized.removeFirst()
    }

    let scanner = Scanner(string: sanitized)
    var hexValue: UInt64 = 0
    scanner.scanHexInt64(&hexValue)

    let r, g, b, a: Double
    switch sanitized.count {
    case 6:
      r = Double((hexValue & 0xFF0000) >> 16) / 255.0
      g = Double((hexValue & 0x00FF00) >> 8) / 255.0
      b = Double(hexValue & 0x0000FF) / 255.0
      a = 1.0
    case 8:
      r = Double((hexValue & 0xFF000000) >> 24) / 255.0
      g = Double((hexValue & 0x00FF0000) >> 16) / 255.0
      b = Double((hexValue & 0x0000FF00) >> 8) / 255.0
      a = Double(hexValue & 0x000000FF) / 255.0
    default:
      r = 0; g = 0; b = 0; a = 1
    }

    self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
  }

  /// 深色/浅色模式自适应颜色
  /// - Parameters:
  ///   - light: 浅色模式下的十六进制颜色值
  ///   - dark: 深色模式下的十六进制颜色值
  init(light: String, dark: String) {
    #if os(iOS)
    self.init(uiColor: UIColor { traitCollection in
      switch traitCollection.userInterfaceStyle {
      case .dark:
        return UIColor(Color(hex: dark))
      default:
        return UIColor(Color(hex: light))
      }
    })
    #elseif os(macOS)
    self.init(nsColor: NSColor { appearance in
      switch appearance.name {
      case .darkAqua, .vibrantDark, .accessibilityHighContrastDarkAqua, .accessibilityHighContrastVibrantDark:
        return NSColor(Color(hex: dark))
      default:
        return NSColor(Color(hex: light))
      }
    })
    #else
    self = Color(hex: light)
    #endif
  }
}

// MARK: - CodePilot 设计色彩系统

extension Color {
  // ============================================================
  // 基础背景色阶 — 从最深到最亮，构建视觉层级
  // ============================================================

  /// 最底层背景（TabBar 区域等）— 深色: #0D0D0F, 浅色: #FAFAF8
  static let cdBackground = Color(light: "#FAFAF8", dark: "#0D0D0F")

  /// 主页面背景 — 深色: #161618, 浅色: #F5F5F0
  static let cdElevated = Color(light: "#F5F5F0", dark: "#161618")

  /// 卡片/气泡表面 — 深色: #1C1C1E, 浅色: #EFEFEA
  static let cdSurface = Color(light: "#EFEFEA", dark: "#1C1C1E")

  /// 浮起的卡片、消息气泡 — 深色: #252528, 浅色: #E8E8E2
  static let cdSurfaceHigh = Color(light: "#E8E8E2", dark: "#252528")

  /// 悬浮/按压状态最高层级 — 深色: #2C2C30, 浅色: #DDDDD8
  static let cdHighest = Color(light: "#DDDDD8", dark: "#2C2C30")

  // ============================================================
  // 角色语义色 — 暖色系 = 用户/输入，冷色系 = AI/输出，紫色 = 思考
  // ============================================================

  /// 用户/人类交互 — 温暖的琥珀色：深色: #FFB347, 浅色: #D48920
  static let cdAmber = Color(light: "#D48920", dark: "#FFB347")

  /// AI 助手输出 — 清新的青色：深色: #00D4AA, 浅色: #009E7D
  static let cdCyan = Color(light: "#009E7D", dark: "#00D4AA")

  /// 推理/思考过程 — 深紫罗兰：深色: #A78BFA, 浅色: #7C5CBF
  static let cdPurple = Color(light: "#7C5CBF", dark: "#A78BFA")

  /// 错误 / 危险操作 — 玫瑰红：深色: #FB7185, 浅色: #D6455A
  static let cdRose = Color(light: "#D6455A", dark: "#FB7185")

  // ============================================================
  // 功能语义色 — 状态反馈
  // ============================================================

  /// 成功 / 已完成 — 翠绿：深色: #34D399, 浅色: #059669
  static let cdSuccess = Color(light: "#059669", dark: "#34D399")

  /// 警告 / 运行中 — 金黄：深色: #FBBF24, 浅色: #D97706
  static let cdWarning = Color(light: "#D97706", dark: "#FBBF24")

  /// 失败 / 错误 — 红色：深色: #F87171, 浅色: #DC2626
  static let cdError = Color(light: "#DC2626", dark: "#F87171")

  /// 信息 / 中性 — 蓝色：深色: #60A5FA, 浅色: #2563EB
  static let cdInfo = Color(light: "#2563EB", dark: "#60A5FA")

  // ============================================================
  // 文本与边框 — 灰度层次
  // ============================================================

  /// 次要标签 / 占位符 — 深色: #71717A, 浅色: #A1A1AA
  static let cdMuted = Color(light: "#A1A1AA", dark: "#71717A")

  /// 分隔线 / 边框 — 深色: #27272A, 浅色: #D4D4D8
  static let cdBorder = Color(light: "#D4D4D8", dark: "#27272A")

  /// 主文本色 — 深色: #F5F5F0, 浅色: #1A1A1A
  static let cdTextPrimary = Color(light: "#1A1A1A", dark: "#F5F5F0")

  /// 次文本色 — 深色: #A0A0A8, 浅色: #6B6B76
  static let cdTextSecondary = Color(light: "#6B6B76", dark: "#A0A0A8")
}

// MARK: - 预览辅助

#if DEBUG
struct CDColorPreview: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Group {
          colorSection("背景色阶") {
            colorSwatch("cdBackground", .cdBackground)
            colorSwatch("cdElevated", .cdElevated)
            colorSwatch("cdSurface", .cdSurface)
            colorSwatch("cdSurfaceHigh", .cdSurfaceHigh)
            colorSwatch("cdHighest", .cdHighest)
          }
          colorSection("角色语义色") {
            colorSwatch("cdAmber", .cdAmber)
            colorSwatch("cdCyan", .cdCyan)
            colorSwatch("cdPurple", .cdPurple)
            colorSwatch("cdRose", .cdRose)
          }
          colorSection("功能语义色") {
            colorSwatch("cdSuccess", .cdSuccess)
            colorSwatch("cdWarning", .cdWarning)
            colorSwatch("cdError", .cdError)
            colorSwatch("cdInfo", .cdInfo)
          }
          colorSection("文本与边框") {
            colorSwatch("cdMuted", .cdMuted)
            colorSwatch("cdBorder", .cdBorder)
            colorSwatch("cdTextPrimary", .cdTextPrimary)
            colorSwatch("cdTextSecondary", .cdTextSecondary)
          }
        }
      }
      .padding()
    }
    .background(Color.cdBackground)
  }

  @ViewBuilder
  private func colorSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.headline)
        .foregroundStyle(Color.cdTextPrimary)
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
        content()
      }
    }
  }

  private func colorSwatch(_ name: String, _ color: Color) -> some View {
    VStack(spacing: 4) {
      RoundedRectangle(cornerRadius: 8)
        .fill(color)
        .frame(height: 44)
        .overlay(
          RoundedRectangle(cornerRadius: 8)
            .stroke(Color.cdBorder, lineWidth: 0.5)
        )
      Text(name)
        .font(.caption2)
        .foregroundStyle(Color.cdTextSecondary)
    }
  }
}

#Preview("Colors Light") {
  CDColorPreview()
    .preferredColorScheme(.light)
}

#Preview("Colors Dark") {
  CDColorPreview()
    .preferredColorScheme(.dark)
}
#endif
