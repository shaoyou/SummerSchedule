import Foundation

struct Child: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var grade: String
}

enum ScheduleCategory: String, Codable, CaseIterable, Identifiable {
    case morning = "晨间"
    case study = "学习"
    case reading = "阅读"
    case rest = "休息"
    case project = "兴趣"
    case exercise = "运动"
    case chore = "家务"
    case review = "复盘"
    case sleep = "睡眠"

    var id: String { rawValue }
}

enum Assignment: Codable, Hashable {
    case all
    case child(UUID)

    var label: String {
        switch self {
        case .all:
            return "所有宝宝"
        case .child:
            return "指定宝宝"
        }
    }
}

struct ScheduleItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var detail: String
    var category: ScheduleCategory
    var startMinutes: Int
    var endMinutes: Int
    var points: Int
    var assignment: Assignment
    var isActive: Bool

    var timeText: String {
        "\(Self.format(minutes: startMinutes))-\(Self.format(minutes: endMinutes))"
    }

    static func format(minutes: Int) -> String {
        let hour = max(0, min(23, minutes / 60))
        let minute = max(0, min(59, minutes % 60))
        return String(format: "%02d:%02d", hour, minute)
    }
}

struct CheckInRecord: Identifiable, Codable, Hashable {
    let id: UUID
    var date: Date
    var childID: UUID
    var completedScheduleIDs: Set<UUID>
    var note: String

    func score(for schedules: [ScheduleItem]) -> DailyScore {
        let assigned = schedules.filter { item in
            item.isActive && item.isAssigned(to: childID)
        }
        let possible = assigned.reduce(0) { $0 + max(0, $1.points) }
        let earned = assigned.reduce(0) { partial, item in
            partial + (completedScheduleIDs.contains(item.id) ? max(0, item.points) : 0)
        }
        return DailyScore(earned: earned, possible: possible)
    }
}

struct DailyScore: Hashable {
    let earned: Int
    let possible: Int

    var percent: Int {
        guard possible > 0 else { return 0 }
        return Int((Double(earned) / Double(possible) * 100).rounded())
    }

    var level: String {
        switch percent {
        case 90...:
            return "优秀"
        case 75..<90:
            return "良好"
        case 60..<75:
            return "达标"
        default:
            return "加油"
        }
    }
}

struct AppData: Codable {
    var children: [Child]
    var schedules: [ScheduleItem]
    var checkIns: [CheckInRecord]

    static let empty = AppData(children: [], schedules: [], checkIns: [])

    static func seed() -> AppData {
        let older = Child(id: UUID(), name: "大宝", grade: "准六年级")
        let younger = Child(id: UUID(), name: "二宝", grade: "准三年级")

        return AppData(
            children: [older, younger],
            schedules: [
                ScheduleItem(id: UUID(), title: "起床洗漱整理", detail: "8:30 前完成起床、洗漱、整理床铺", category: .morning, startMinutes: 8 * 60, endMinutes: 8 * 60 + 30, points: 8, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "早餐与英语听读", detail: "六年级 15-20 分钟，三年级 10-15 分钟", category: .study, startMinutes: 8 * 60 + 30, endMinutes: 9 * 60, points: 8, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "数学", detail: "六年级计算+应用题/错题，三年级口算+基础题", category: .study, startMinutes: 9 * 60, endMinutes: 9 * 60 + 45, points: 12, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "语文", detail: "阅读理解、字词、朗读或看图写话", category: .study, startMinutes: 9 * 60 + 55, endMinutes: 10 * 60 + 35, points: 12, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "练字/阅读", detail: "练字、摘抄或纸质书阅读", category: .reading, startMinutes: 10 * 60 + 45, endMinutes: 11 * 60 + 15, points: 8, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "午间安静充电", detail: "可以躺着、听故事、闭眼、看纸质书，不看屏幕", category: .rest, startMinutes: 12 * 60, endMinutes: 14 * 60, points: 8, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "兴趣/项目", detail: "科学、编程、手工、画画、拼搭或实验", category: .project, startMinutes: 14 * 60, endMinutes: 15 * 60, points: 10, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "户外运动", detail: "球类、游泳、跳绳、骑车等，目标 1 小时以上", category: .exercise, startMinutes: 15 * 60 + 30, endMinutes: 17 * 60 + 30, points: 14, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "晚饭与家务", detail: "洗碗、倒垃圾、摆碗筷、收玩具或叠衣服", category: .chore, startMinutes: 18 * 60, endMinutes: 19 * 60, points: 8, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "晚间阅读", detail: "六年级 30-40 分钟，三年级 20-30 分钟", category: .reading, startMinutes: 19 * 60 + 30, endMinutes: 20 * 60 + 10, points: 10, assignment: .all, isActive: true),
                ScheduleItem(id: UUID(), title: "每日复盘", detail: "六年级整理错题/明日计划，三年级讲一件今天的事", category: .review, startMinutes: 20 * 60 + 10, endMinutes: 20 * 60 + 30, points: 8, assignment: .all, isActive: true)
            ],
            checkIns: []
        )
    }
}

extension ScheduleItem {
    func isAssigned(to childID: UUID) -> Bool {
        switch assignment {
        case .all:
            return true
        case .child(let id):
            return id == childID
        }
    }
}

extension Calendar {
    static let app = Calendar(identifier: .gregorian)
}
