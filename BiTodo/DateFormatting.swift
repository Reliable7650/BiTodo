import Foundation

enum ChineseDateFormatter {
    private static let calendar = Calendar(identifier: .gregorian)

    static func format(_ date: Date) -> String {
        let components = calendar.dateComponents([.month, .day], from: date)
        return "\(components.month!)月\(components.day!)日"
    }

    static func mdLine(for task: TodoTask) -> String {
        let created = format(task.createdDate)
        var line = "\(created)创建\(task.title)"
        if let completed = task.completedDate {
            line += "（\(format(completed))完成该任务）"
        }
        return line
    }
}
