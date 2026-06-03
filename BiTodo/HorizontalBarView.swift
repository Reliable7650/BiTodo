import SwiftUI

struct HorizontalBarView: View {
    @ObservedObject var store: TaskStore
    let onHide: () -> Void

    private static let maxVisible = 5

    var body: some View {
        HStack(spacing: 10) {
            if store.activeTasks.isEmpty {
                Text("今日无待办")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
            } else {
                let visible = Array(store.activeTasks.prefix(Self.maxVisible))
                let overflow = max(0, store.activeTasks.count - Self.maxVisible)

                ForEach(visible) { task in
                    TaskChip(task: task) {
                        withAnimation(.easeOut(duration: 0.2)) {
                            store.completeTask(task)
                        }
                    }
                }

                if overflow > 0 {
                    Text("+\(overflow)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill(Color.primary.opacity(0.08))
                        )
                }
            }

            Divider()
                .frame(height: 14)
                .padding(.horizontal, 2)

            Button(action: onHide) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("隐藏任务条")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(.regularMaterial)
                .shadow(color: Color.black.opacity(0.15), radius: 6, x: 0, y: 2)
        )
        .fixedSize()
    }
}

private struct TaskChip: View {
    let task: TodoTask
    let onComplete: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onComplete) {
            HStack(spacing: 5) {
                Image(systemName: isHovered ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13))
                    .foregroundStyle(isHovered ? .green : .blue)
                Text(task.title)
                    .font(.system(size: 12))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .frame(maxWidth: 140, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .help("点击完成：\(task.title)")
    }
}
