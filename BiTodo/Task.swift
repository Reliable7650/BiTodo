import Foundation

struct TodoTask: Identifiable, Equatable {
    let id: UUID
    var title: String
    var createdDate: Date
    var completedDate: Date?

    var isCompleted: Bool { completedDate != nil }
}
