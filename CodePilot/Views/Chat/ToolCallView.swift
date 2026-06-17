import SwiftUI

// MARK: - 工具调用卡片

/// 独立的工具调用展示组件，紧凑标题行 + 可展开的输入/输出/错误详情。
///
/// 使用示例：
/// ```swift
/// ToolCallView(part: toolPart)
/// ```
struct ToolCallView: View {
  let part: MessagePart

  @State private var isExpanded: Bool = false

  /// 工具执行状态
  private var toolStatus: ToolStatus {
    switch part.state?.status {
    case "completed": return .completed
    case "failed": return .failed
    case "running": return .running
    default: return .running
    }
  }

  private enum ToolStatus {
    case running, completed, failed

    var color: Color {
      switch self {
      case .running: return .cdWarning
      case .completed: return .cdSuccess
      case .failed: return .cdError
      }
    }

    var icon: String {
      switch self {
      case .running: return "arrow.triangle.turn.up.right.diamond"
      case .completed: return "checkmark.circle"
      case .failed: return "xmark.circle"
      }
    }

    var label: String {
      switch self {
      case .running: return "running"
      case .completed: return "done"
      case .failed: return "failed"
      }
    }
  }

  var body: some View {
    VStack(spacing: 0) {
      // 紧凑标题行
      Button {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
          isExpanded.toggle()
        }
      } label: {
        HStack(spacing: CDSpacing.sm) {
          Image(systemName: "wrench.and.screwdriver")
            .font(.system(size: 11))
            .foregroundStyle(toolStatus.color)

          Text(part.tool ?? "tool")
            .font(.cdSubhead.weight(.medium))
            .foregroundStyle(Color.cdTextPrimary)

          Spacer()

          // 状态徽章
          HStack(spacing: 3) {
            Image(systemName: toolStatus.icon)
              .font(.system(size: 9))
            Text(toolStatus.label)
              .font(.cdCaption)
          }
          .foregroundStyle(toolStatus.color)
          .padding(.horizontal, CDSpacing.sm)
          .padding(.vertical, 2)
          .background(
            Capsule()
              .fill(toolStatus.color.opacity(0.12))
          )

          Image(systemName: "chevron.down")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(Color.cdMuted)
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
        }
        .padding(.horizontal, CDSpacing.md)
        .padding(.vertical, CDSpacing.sm)
      }
      .buttonStyle(.plain)

      // 展开详情
      if isExpanded {
        Divider()
          .background(Color.cdBorder)

        VStack(alignment: .leading, spacing: CDSpacing.sm) {
          if let input = part.state?.input {
            detailSection("Input", text: input.prettyString, accent: Color.cdAmber)
          }
          if let output = part.state?.output {
            detailSection("Output", text: output.prettyString, accent: Color.cdCyan)
          }
          if let error = part.state?.error {
            detailSection("Error", text: error.prettyString, accent: Color.cdError)
          }
        }
        .padding(CDSpacing.md)
      }
    }
    .background(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .fill(Color.cdHighest.opacity(0.4))
    )
    .overlay(
      RoundedRectangle(cornerRadius: CDRadius.standard)
        .stroke(Color.cdBorder, lineWidth: 0.5)
    )
  }

  @ViewBuilder
  private func detailSection(_ label: String, text: String, accent: Color) -> some View {
    VStack(alignment: .leading, spacing: CDSpacing.xs) {
      Text(label)
        .font(.cdCaption.weight(.semibold))
        .foregroundStyle(accent)
      Text(text)
        .font(.cdCode)
        .foregroundStyle(Color.cdTextSecondary)
        .textSelection(.enabled)
        .padding(CDSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
          RoundedRectangle(cornerRadius: CDRadius.minimal)
            .fill(Color.black.opacity(0.15))
        )
    }
  }
}

// MARK: - 预览

#if DEBUG
struct ToolCallViewPreview: View {
  var body: some View {
    VStack(spacing: CDSpacing.xl) {
      // 运行中的工具
      ToolCallView(part: MessagePart(
        type: "tool",
        tool: "read_file",
        state: MessagePartState(
          status: "running",
          input: .string("{\"path\": \"/src/App.swift\"}"),
          output: nil,
          error: nil
        )
      ))
      // 完成的工具
      ToolCallView(part: MessagePart(
        type: "tool",
        tool: "bash",
        state: MessagePartState(
          status: "completed",
          input: .string("{\"command\": \"swift build\"}"),
          output: .string("Build succeeded!"),
          error: nil
        )
      ))
      // 失败的工具
      ToolCallView(part: MessagePart(
        type: "tool",
        tool: "write_file",
        state: MessagePartState(
          status: "failed",
          input: .string("{\"path\": \"/etc/hosts\"}"),
          output: nil,
          error: .string("Permission denied")
        )
      ))
    }
    .padding()
    .background(Color.cdBackground)
  }
}

#Preview("Tool Calls") {
  ToolCallViewPreview()
    .preferredColorScheme(.dark)
}
#endif
