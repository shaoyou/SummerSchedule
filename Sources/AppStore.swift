import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var data: AppData = .empty
    @Published var selectedDate = Date()
    @Published var errorMessage: String?

    private let repository: AppDataRepository

    init(repository: AppDataRepository) {
        self.repository = repository
    }

    var schedules: [ScheduleItem] {
        data.schedules.sorted {
            if $0.startMinutes == $1.startMinutes {
                return $0.title < $1.title
            }
            return $0.startMinutes < $1.startMinutes
        }
    }

    func childName(for id: UUID) -> String {
        data.children.first(where: { $0.id == id })?.name ?? "已删除宝宝"
    }

    func assignmentText(for assignment: Assignment) -> String {
        switch assignment {
        case .all:
            return "所有宝宝"
        case .child(let id):
            return childName(for: id)
        }
    }

    func load() async {
        do {
            data = try repository.load()
        } catch {
            errorMessage = "读取本地数据失败：\(error.localizedDescription)"
            data = .seed()
        }
    }

    func addSchedule() {
        let item = ScheduleItem(
            id: UUID(),
            title: "新日程",
            detail: "",
            category: .study,
            startMinutes: 9 * 60,
            endMinutes: 9 * 60 + 30,
            points: 10,
            assignment: .all,
            isActive: true
        )
        data.schedules.append(item)
        save()
    }

    func addSchedule(for child: Child?) {
        let item = ScheduleItem(
            id: UUID(),
            title: child.map { "\($0.name)的新日程" } ?? "新日程",
            detail: "",
            category: .study,
            startMinutes: 9 * 60,
            endMinutes: 9 * 60 + 30,
            points: 10,
            assignment: child.map { .child($0.id) } ?? .all,
            isActive: true
        )
        data.schedules.append(item)
        save()
    }

    func updateSchedule(_ item: ScheduleItem) {
        guard let index = data.schedules.firstIndex(where: { $0.id == item.id }) else { return }
        data.schedules[index] = item
        save()
    }

    func deleteSchedule(_ item: ScheduleItem) {
        data.schedules.removeAll { $0.id == item.id }
        for index in data.checkIns.indices {
            data.checkIns[index].completedScheduleIDs.remove(item.id)
        }
        save()
    }

    func addChild() {
        data.children.append(Child(id: UUID(), name: "新宝宝", grade: ""))
        save()
    }

    func updateChild(_ child: Child) {
        guard let index = data.children.firstIndex(where: { $0.id == child.id }) else { return }
        data.children[index] = child
        save()
    }

    func deleteChild(_ child: Child) {
        data.children.removeAll { $0.id == child.id }
        data.checkIns.removeAll { $0.childID == child.id }
        data.schedules.removeAll { item in
            if case .child(let id) = item.assignment {
                return id == child.id
            }
            return false
        }
        save()
    }

    func record(for child: Child, on date: Date? = nil) -> CheckInRecord {
        let day = Calendar.app.startOfDay(for: date ?? selectedDate)
        if let existing = data.checkIns.first(where: {
            $0.childID == child.id && Calendar.app.isDate($0.date, inSameDayAs: day)
        }) {
            return existing
        }
        return CheckInRecord(id: UUID(), date: day, childID: child.id, completedScheduleIDs: [], note: "")
    }

    func setCompleted(_ completed: Bool, schedule: ScheduleItem, child: Child) {
        var record = record(for: child)
        if completed {
            record.completedScheduleIDs.insert(schedule.id)
        } else {
            record.completedScheduleIDs.remove(schedule.id)
        }
        upsert(record)
    }

    func updateNote(_ note: String, child: Child) {
        var record = record(for: child)
        record.note = note
        upsert(record)
    }

    func exportData() {
        do {
            try repository.export(data)
        } catch {
            errorMessage = "导出失败：\(error.localizedDescription)"
        }
    }

    private func upsert(_ record: CheckInRecord) {
        if let index = data.checkIns.firstIndex(where: { $0.id == record.id }) {
            data.checkIns[index] = record
        } else if let index = data.checkIns.firstIndex(where: {
            $0.childID == record.childID && Calendar.app.isDate($0.date, inSameDayAs: record.date)
        }) {
            data.checkIns[index] = record
        } else {
            data.checkIns.append(record)
        }
        save()
    }

    private func save() {
        do {
            try repository.save(data)
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }
}
