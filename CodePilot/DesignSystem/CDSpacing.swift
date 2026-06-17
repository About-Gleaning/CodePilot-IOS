import CoreGraphics

// MARK: - CodePilot 间距体系
//
// 基于 4pt 网格系统，从 2pt 到 32pt 共 8 个层级。
// 命名规则：xxs → xs → sm → md → lg → xl → xxl → xxxl

enum CDSpacing {
  /// 2pt — 图标与文本之间的微小间隙
  static let xxs: CGFloat = 2

  /// 4pt — 紧密分组内的元素间距
  static let xs: CGFloat = 4

  /// 8pt — 相关内容之间的标准间距
  static let sm: CGFloat = 8

  /// 12pt — 内部元素默认间距
  static let md: CGFloat = 12

  /// 16pt — 组件内边距
  static let lg: CGFloat = 16

  /// 20pt — 区块之间的间距
  static let xl: CGFloat = 20

  /// 24pt — 页面级边距
  static let xxl: CGFloat = 24

  /// 32pt — 大区块间距
  static let xxxl: CGFloat = 32
}

// MARK: - CodePilot 圆角体系

enum CDRadius {
  /// 4pt — 小标签、徽章
  static let minimal: CGFloat = 4

  /// 8pt — 卡片、气泡、输入框
  static let standard: CGFloat = 8

  /// 12pt — 模态框、大卡片
  static let medium: CGFloat = 12

  /// 16pt — 底部面板、分组背景
  static let large: CGFloat = 16

  /// 999pt — 药丸形标签（实质是无限大圆角）
  static let pill: CGFloat = 999
}

// MARK: - 阴影体系

/// 阴影预设数据，通过 ViewModifier 应用到视图
enum CDShadow {
  /// 轻微阴影 — y:1 blur:2
  static let sm: (y: CGFloat, blur: CGFloat) = (1, 2)

  /// 标准阴影 — y:2 blur:4
  static let md: (y: CGFloat, blur: CGFloat) = (2, 4)

  /// 加深阴影 — y:4 blur:8
  static let lg: (y: CGFloat, blur: CGFloat) = (4, 8)
}

// MARK: - 图标尺寸

enum CDIconSize {
  /// 小图标 — 12pt（用于内联标签）
  static let small: CGFloat = 12

  /// 标准图标 — 16pt（列表行、标签）
  static let standard: CGFloat = 16

  /// 中图标 — 20pt（卡片头部）
  static let medium: CGFloat = 20

  /// 大图标 — 28pt（空状态主图标）
  static let large: CGFloat = 28
}
