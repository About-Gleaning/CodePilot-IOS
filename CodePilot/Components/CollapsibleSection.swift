import SwiftUI

// MARK: - 通用可折叠区域

/// 带标题行 + 展开/收起的通用容器组件。
/// 点击标题行切换展开状态，箭头图标伴随弹簧动画旋转。
///
/// 使用示例：
/// ```swift
/// CollapsibleSection(
///   isExpanded: $showReasoning,
///   header: { CollapsibleHeader(title: "Thinking", accentColor: .cdPurple) }
/// ) {
///   Text("推理内容...")
/// }
/// ```
struct CollapsibleSection<Header: View, Content: View>: View {
  @Binding var isExpanded: Bool
  @ViewBuilder let header: () -> Header
  @ViewBuilder let content: () -> Content

  private let animation: Animation = .spring(response: 0.35, dampingFraction: 0.85)

  var body: some View {
    VStack(spacing: 0) {
      // 标题行 — 整行可点击
      Button {
        withAnimation(animation) {
          isExpanded.toggle()
        }
      } label: {
        header()
      }
      .buttonStyle(.plain)

      // 内容区 — 带高度动画
      if isExpanded {
        content()
          .transition(
            .asymmetric(
              insertion: .opacity.combined(with: .move(edge: .top)),
              removal: .opacity.combined(with: .move(edge: .top))
            )
          )
      }
    }
  }
}

// MARK: - 标准折叠标题行

/// 可折叠区域的标准标题行：左侧图标/文字 + 右侧展开箭头
struct CollapsibleHeader: View {
  let title: String
  var systemImage: String = "brain.head.profile"
  var accentColor: Color = .cdPurple
  var subtitle: String?
  var isExpanded: Bool = false
  var isLoading: Bool = false

  var body: some View {
    HStack(spacing: CDSpacing.sm) {
      // 左侧：图标
      Image(systemName: systemImage)
        .font(.system(size: 13))
        .foregroundStyle(accentColor)
        .frame(width: 20)

      // 标题
      Text(title)
        .font(.cdSubhead.weight(.semibold))
        .foregroundStyle(accentColor)

      // 子标题（可选）
      if let subtitle {
        Text(subtitle)
          .font(.cdCaption)
          .foregroundStyle(Color.cdMuted)
      }

      // 流式加载指示器
      if isLoading {
        ProgressView()
          .controlSize(.small)
          .tint(accentColor)
      }

      Spacer()

      // 折叠箭头（旋转动画）
      Image(systemName: "chevron.down")
        .font(.system(size: 10, weight: .bold))
        .foregroundStyle(Color.cdMuted)
        .rotationEffect(.degrees(isExpanded ? 180 : 0))
    }
    .padding(.vertical, CDSpacing.xs)
  }
}

// MARK: - 预览

#if DEBUG
struct CollapsibleSectionPreview: View {
  @State private var sectionsExpanded = [true, false, false]

  var body: some View {
    VStack(spacing: 0) {
      ForEach(0..<3, id: \.self) { index in
        CollapsibleSection(
          isExpanded: $sectionsExpanded[index],
          header: {
            CollapsibleHeader(
              title: ["推理过程", "工具调用", "上下文压缩"][index],
              systemImage: ["brain.head.profile", "wrench.and.screwdriver", "rectangle.compress.vertical"][index],
              accentColor: [Color.cdPurple, Color.cdCyan, Color.cdWarning][index],
              subtitle: index == 0 ? "展开查看详情" : nil,
              isExpanded: sectionsExpanded[index],
              isLoading: index == 0 && sectionsExpanded[index]
            )
            .padding(.horizontal, CDSpacing.md)
          }
        ) {
          VStack(alignment: .leading, spacing: CDSpacing.sm) {
            Divider().background(Color.cdBorder)
            Text("这是 \(["推理", "工具", "压缩"][index]) 的详细内容区域。")
              .font(.cdBody)
              .foregroundStyle(Color.cdTextPrimary)
              .padding(.horizontal, CDSpacing.md)
              .padding(.bottom, CDSpacing.md)
          }
        }
        Divider().background(Color.cdBorder)
      }
    }
    .cdCardStyle()
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Collapsible") {
  CollapsibleSectionPreview()
    .preferredColorScheme(.dark)
}
#endif
