import Foundation
import ServiceManagement
import SwiftUI

@MainActor
class TaskStore: ObservableObject {
    @Published var tasks: [TodoTask] = []
    @Published var newTaskTitle: String = ""

    @Published var barVisible: Bool {
        didSet { UserDefaults.standard.set(barVisible, forKey: Self.barVisibleKey) }
    }

    @Published var launchAtLogin: Bool {
        didSet {
            guard !suppressLaunchAtLoginSideEffect else { return }
            applyLaunchAtLogin(launchAtLogin)
        }
    }

    private var suppressLaunchAtLoginSideEffect: Bool = false
    private static let barVisibleKey = "BiTodo.barVisible"

    private let fileURL: URL

    init() {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let directoryURL = documentsURL.appendingPathComponent("BiTodo", isDirectory: true)
        self.fileURL = directoryURL.appendingPathComponent("tasks.md")
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let storedVisible = UserDefaults.standard.object(forKey: Self.barVisibleKey) as? Bool ?? true
        self.barVisible = storedVisible
        self.launchAtLogin = SMAppService.mainApp.status == .enabled

        loadTasks()
    }

    func loadTasks() {
        guard let content = try? String(contentsOf: fileURL, encoding: .utf8) else {
            tasks = []
            return
        }
        let lines = content.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        tasks = lines.compactMap { parseLine($0) }
    }

    func addTask() {
        let title = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let task = TodoTask(id: UUID(), title: title, createdDate: Date(), completedDate: nil)
        tasks.append(task)
        newTaskTitle = ""
        saveToFile()
    }

    func completeTask(_ task: TodoTask) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[index].completedDate = Date()
        saveToFile()
    }

    func updateTaskTitle(_ task: TodoTask, newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        guard tasks[index].title != trimmed else { return }
        tasks[index].title = trimmed
        saveToFile()
    }

    func deleteTask(_ task: TodoTask) {
        tasks.removeAll { $0.id == task.id }
        saveToFile()
    }

    func moveActiveTask(from source: IndexSet, to destination: Int) {
        var reordered = activeTasks
        reordered.move(fromOffsets: source, toOffset: destination)

        var iterator = reordered.makeIterator()
        var rebuilt: [TodoTask] = []
        rebuilt.reserveCapacity(tasks.count)
        for task in tasks {
            if task.isCompleted {
                rebuilt.append(task)
            } else if let next = iterator.next() {
                rebuilt.append(next)
            }
        }
        tasks = rebuilt
        saveToFile()
    }

    var activeTasks: [TodoTask] {
        tasks.filter { !$0.isCompleted }
    }

    var completedTasks: [TodoTask] {
        tasks.filter { $0.isCompleted }
            .sorted { ($0.completedDate ?? .distantPast) > ($1.completedDate ?? .distantPast) }
    }

    func restoreTask(_ task: TodoTask) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[index].completedDate = nil
        saveToFile()
    }

    private func saveToFile() {
        let lines = tasks.map { ChineseDateFormatter.mdLine(for: $0) }
        let content = lines.joined(separator: "\n") + "\n"
        try? content.write(to: fileURL, atomically: true, encoding: .utf8)
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            let service = SMAppService.mainApp
            switch (enabled, service.status) {
            case (true, .enabled), (false, .notRegistered), (false, .notFound):
                return
            case (true, _):
                try service.register()
            case (false, _):
                try service.unregister()
            }
        } catch {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                let actual = SMAppService.mainApp.status == .enabled
                if self.launchAtLogin != actual {
                    self.suppressLaunchAtLoginSideEffect = true
                    self.launchAtLogin = actual
                    self.suppressLaunchAtLoginSideEffect = false
                }
            }
        }
    }

    private func parseLine(_ line: String) -> TodoTask? {
        let pattern = #"^(\d{1,2})月(\d{1,2})日创建(.+?)(?:（(\d{1,2})月(\d{1,2})日完成该任务）)?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }

        let nsLine = line as NSString
        guard let createMonth = Int(nsLine.substring(with: match.range(at: 1))),
              let createDay = Int(nsLine.substring(with: match.range(at: 2))) else { return nil }
        let title = nsLine.substring(with: match.range(at: 3))

        let calendar = Calendar(identifier: .gregorian)
        let year = calendar.component(.year, from: Date())
        let createComponents = DateComponents(year: year, month: createMonth, day: createDay)
        let createdDate = calendar.date(from: createComponents) ?? Date()

        var completedDate: Date? = nil
        if match.range(at: 4).location != NSNotFound,
           let compMonth = Int(nsLine.substring(with: match.range(at: 4))),
           let compDay = Int(nsLine.substring(with: match.range(at: 5))) {
            let compComponents = DateComponents(year: year, month: compMonth, day: compDay)
            completedDate = calendar.date(from: compComponents)
        }

        return TodoTask(id: UUID(), title: title, createdDate: createdDate, completedDate: completedDate)
    }
}
