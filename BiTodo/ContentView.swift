import SwiftUI

enum TaskViewMode: Hashable {
    case active
    case completed
}

struct ContentView: View {
    @EnvironmentObject var store: TaskStore
    @FocusState private var isInputFocused: Bool
    @State private var viewMode: TaskViewMode = .active

    private func handleDrop(sourceID: String, targetTask: TodoTask) {
        let active = store.activeTasks
        guard let sourceIndex = active.firstIndex(where: { $0.id.uuidString == sourceID }),
              let targetIndex = active.firstIndex(where: { $0.id == targetTask.id }),
              sourceIndex != targetIndex else { return }
        let dest = sourceIndex < targetIndex ? targetIndex + 1 : targetIndex
        store.moveActiveTask(from: IndexSet([sourceIndex]), to: dest)
    }

    @ViewBuilder
    private var activeListView: some View {
        if store.activeTasks.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text("暂无待办事项")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 100)
            .padding()
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.activeTasks) { task in
                        TaskRow(
                            task: task,
                            onComplete: {
                                withAnimation(.easeOut(duration: 0.3)) {
                                    store.completeTask(task)
                                }
                            },
                            onUpdate: { newTitle in
                                store.updateTaskTitle(task, newTitle: newTitle)
                            },
                            onDelete: {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    store.deleteTask(task)
                                }
                            },
                            onMove: { sourceID in
                                handleDrop(sourceID: sourceID, targetTask: task)
                            }
                        )
                        Divider().padding(.leading, 44)
                    }
                }
            }
            .frame(maxHeight: 240)
        }
    }

    @ViewBuilder
    private var completedListView: some View {
        if store.completedTasks.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text("暂无已完成任务")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 100)
            .padding()
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.completedTasks) { task in
                        CompletedTaskRow(
                            task: task,
                            onRestore: {
                                withAnimation(.easeOut(duration: 0.25)) {
                                    store.restoreTask(task)
                                }
                            },
                            onDelete: {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    store.deleteTask(task)
                                }
                            }
                        )
                        Divider().padding(.leading, 44)
                    }
                }
            }
            .frame(maxHeight: 240)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $viewMode) {
                Text("进行中 \(store.activeTasks.count)").tag(TaskViewMode.active)
                Text("已完成 \(store.completedTasks.count)").tag(TaskViewMode.completed)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 8)

            Divider()

            switch viewMode {
            case .active:
                activeListView
            case .completed:
                completedListView
            }

            Divider()

            HStack(spacing: 8) {
                TextField("添加新任务...", text: $store.newTaskTitle)
                    .textFieldStyle(.plain)
                    .focused($isInputFocused)
                    .onSubmit {
                        store.addTask()
                    }

                Button(action: { store.addTask() }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
                .disabled(store.newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            VStack(spacing: 8) {
                Toggle(isOn: $store.barVisible) {
                    HStack(spacing: 6) {
                        Image(systemName: "rectangle.topthird.inset.filled")
                            .foregroundStyle(.secondary)
                        Text("显示常驻任务条")
                    }
                    .font(.system(size: 12))
                }
                .toggleStyle(.switch)
                .controlSize(.mini)

                Toggle(isOn: $store.launchAtLogin) {
                    HStack(spacing: 6) {
                        Image(systemName: "power")
                            .foregroundStyle(.secondary)
                        Text("开机自启动")
                    }
                    .font(.system(size: 12))
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            Divider()

            Button(action: { NSApplication.shared.terminate(nil) }) {
                Text("退出 BiTodo")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .padding(.vertical, 6)
        }
        .frame(width: 300)
    }
}

struct TaskRow: View {
    let task: TodoTask
    let onComplete: () -> Void
    let onUpdate: (String) -> Void
    let onDelete: () -> Void
    let onMove: (String) -> Void

    @State private var draftTitle: String
    @State private var isDropTargeted: Bool = false
    @FocusState private var isFocused: Bool

    init(task: TodoTask,
         onComplete: @escaping () -> Void,
         onUpdate: @escaping (String) -> Void,
         onDelete: @escaping () -> Void,
         onMove: @escaping (String) -> Void) {
        self.task = task
        self.onComplete = onComplete
        self.onUpdate = onUpdate
        self.onDelete = onDelete
        self.onMove = onMove
        self._draftTitle = State(initialValue: task.title)
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .frame(width: 14, height: 30)
                .contentShape(Rectangle())
                .help("长按拖拽排序")
                .draggable(task.id.uuidString) {
                    DragPreview(title: task.title)
                }

            Button(action: onComplete) {
                Image(systemName: "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(.blue)
            }
            .buttonStyle(.plain)
            .help("标记完成")

            VStack(alignment: .leading, spacing: 2) {
                TextField("任务名称", text: $draftTitle)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .focused($isFocused)
                    .onSubmit { commit() }

                Text(ChineseDateFormatter.format(task.createdDate) + "创建")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 4)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.red.opacity(0.75))
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("删除任务")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            isDropTargeted ? Color.accentColor.opacity(0.12) : Color.clear
        )
        .dropDestination(for: String.self) { items, _ in
            guard let droppedID = items.first else { return false }
            onMove(droppedID)
            return true
        } isTargeted: { isDropTargeted = $0 }
        .onChange(of: isFocused) { _, focused in
            if !focused { commit() }
        }
        .onChange(of: task.title) { _, newValue in
            if !isFocused { draftTitle = newValue }
        }
    }

    private func commit() {
        let trimmed = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            draftTitle = task.title
            return
        }
        if trimmed != task.title {
            onUpdate(trimmed)
        }
    }
}

private struct DragPreview: View {
    let title: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle")
                .font(.system(size: 14))
                .foregroundStyle(.blue)
            Text(title)
                .font(.body)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6))
    }
}

struct CompletedTaskRow: View {
    let task: TodoTask
    let onRestore: () -> Void
    let onDelete: () -> Void

    @State private var hoverRestore = false

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onRestore) {
                Image(systemName: hoverRestore ? "arrow.uturn.backward.circle" : "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(hoverRestore ? .orange : .green)
            }
            .buttonStyle(.plain)
            .onHover { hoverRestore = $0 }
            .help("恢复为未完成")

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.body)
                    .strikethrough()
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    Text(ChineseDateFormatter.format(task.createdDate) + "创建")
                    if let completed = task.completedDate {
                        Text("·")
                        Text(ChineseDateFormatter.format(completed) + "完成")
                            .foregroundStyle(Color.green.opacity(0.75))
                    }
                }
                .font(.caption2)
                .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 4)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.red.opacity(0.75))
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("彻底删除")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
