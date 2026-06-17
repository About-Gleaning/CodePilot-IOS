import SwiftUI

// MARK: - Agent 标签

/// 胶囊形 Agent 标签，显示当前选用的 Agent 名称
///
/// 使用示例：
/// ```swift
/// AgentTag(name: "build")
/// AgentTag(name: store.selectedAgent)
/// ```
struct AgentTag: View {
  let name: String
  var dimmed: Bool = false

  var body: some View {
    HStack(spacing: CDSpacing.xxs) {
      Image(systemName: "cpu")
        .font(.system(size: 9))
      Text(name)
        .font(.cdCaption.weight(.medium))
    }
    .padding(.horizontal, CDSpacing.sm)
    .padding(.vertical, CDSpacing.xxs)
    .foregroundStyle(dimmed ? Color.cdMuted : Color.cdCyan)
    .background(
      Capsule()
        .fill((dimmed ? Color.cdMuted : Color.cdCyan).opacity(0.12))
    )
    .overlay(
      Capsule()
        .stroke((dimmed ? Color.cdMuted : Color.cdCyan).opacity(0.25), lineWidth: 0.5)
    )
  }
}

// MARK: - 预览

#if DEBUG
struct AgentTagPreview: View {
  var body: some View {
    HStack(spacing: CDSpacing.md) {
      AgentTag(name: "build")
      AgentTag(name: "plan")
      AgentTag(name: "explore")
      AgentTag(name: "disabled", dimmed: true)
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Agent Tags") {
  AgentTagPreview()
    .preferredColorScheme(.dark)
}
#endif
