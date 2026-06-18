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
  #if os(iOS)
  static let cdBackground = Color(uiColor: .systemGroupedBackground)
  static let cdElevated = Color(uiColor: .secondarySystemGroupedBackground)
  static let cdSurface = Color(uiColor: .secondarySystemGroupedBackground)
  static let cdSurfaceHigh = Color(uiColor: .tertiarySystemGroupedBackground)
  static let cdHighest = Color(uiColor: .tertiarySystemFill)
  static let cdMuted = Color(uiColor: .tertiaryLabel)
  static let cdBorder = Color(uiColor: .separator)
  static let cdTextPrimary = Color(uiColor: .label)
  static let cdTextSecondary = Color(uiColor: .secondaryLabel)
  #elseif os(macOS)
  static let cdBackground = Color(nsColor: .windowBackgroundColor)
  static let cdElevated = Color(nsColor: .controlBackgroundColor)
  static let cdSurface = Color(nsColor: .controlBackgroundColor)
  static let cdSurfaceHigh = Color(nsColor: .textBackgroundColor)
  static let cdHighest = Color(nsColor: .separatorColor).opacity(0.2)
  static let cdMuted = Color(nsColor: .tertiaryLabelColor)
  static let cdBorder = Color(nsColor: .separatorColor)
  static let cdTextPrimary = Color(nsColor: .labelColor)
  static let cdTextSecondary = Color(nsColor: .secondaryLabelColor)
  #else
  static let cdBackground = Color(light: "#F2F2F7", dark: "#000000")
  static let cdElevated = Color(light: "#FFFFFF", dark: "#1C1C1E")
  static let cdSurface = Color(light: "#FFFFFF", dark: "#1C1C1E")
  static let cdSurfaceHigh = Color(light: "#F9F9FB", dark: "#2C2C2E")
  static let cdHighest = Color(light: "#E5E5EA", dark: "#3A3A3C")
  static let cdMuted = Color(light: "#8E8E93", dark: "#8E8E93")
  static let cdBorder = Color(light: "#D1D1D6", dark: "#38383A")
  static let cdTextPrimary = Color(light: "#000000", dark: "#FFFFFF")
  static let cdTextSecondary = Color(light: "#3C3C43", dark: "#EBEBF5").opacity(0.6)
  #endif

  /// 品牌强调色只用于主操作，避免大面积破坏系统一致性。
  static let cdAmber = Color.accentColor
  static let cdCyan = Color.accentColor
  static let cdPurple = Color.purple
  static let cdRose = Color.red
  static let cdSuccess = Color.green
  static let cdWarning = Color.orange
  static let cdError = Color.red
  static let cdInfo = Color.blue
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
