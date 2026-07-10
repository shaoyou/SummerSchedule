import AppKit
import Foundation

protocol AppDataRepository {
    func load() throws -> AppData
    func save(_ data: AppData) throws
    func export(_ data: AppData) throws
}

final class LocalJSONRepository: AppDataRepository {
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init() {
        encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func load() throws -> AppData {
        let url = try dataURL()
        guard FileManager.default.fileExists(atPath: url.path) else {
            let seed = AppData.seed()
            try save(seed)
            return seed
        }
        let data = try Data(contentsOf: url)
        return try decoder.decode(AppData.self, from: data)
    }

    func save(_ data: AppData) throws {
        let url = try dataURL()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoded = try encoder.encode(data)
        try encoded.write(to: url, options: [.atomic])
    }

    func export(_ data: AppData) throws {
        let panel = NSSavePanel()
        panel.title = "导出日程数据"
        panel.nameFieldStringValue = "暑假日程打卡导出.json"
        panel.allowedContentTypes = [.json]

        guard panel.runModal() == .OK, let url = panel.url else { return }
        let encoded = try encoder.encode(data)
        try encoded.write(to: url, options: [.atomic])

        let csvURL = url.deletingPathExtension().appendingPathExtension("csv")
        try makeCSV(data).write(to: csvURL, atomically: true, encoding: .utf8)
    }

    private func dataURL() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return base.appendingPathComponent("SummerSchedule", isDirectory: true)
            .appendingPathComponent("data.json")
    }

    private func makeCSV(_ data: AppData) -> String {
        var rows = ["日期,孩子,年级,完成数,总项数,得分,总分,评分,备注"]
        let schedules = data.schedules.filter(\.isActive)

        for record in data.checkIns.sorted(by: { $0.date < $1.date }) {
            guard let child = data.children.first(where: { $0.id == record.childID }) else { continue }
            let assigned = schedules.filter { $0.isAssigned(to: child.id) }
            let completed = assigned.filter { record.completedScheduleIDs.contains($0.id) }
            let score = record.score(for: data.schedules)
            rows.append([
                DateFormatter.day.string(from: record.date),
                child.name,
                child.grade,
                String(completed.count),
                String(assigned.count),
                String(score.earned),
                String(score.possible),
                "\(score.percent)% \(score.level)",
                record.note
            ].map(Self.csvEscape).joined(separator: ","))
        }

        return rows.joined(separator: "\n")
    }

    private static func csvEscape(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}

extension DateFormatter {
    static let day: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = .app
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let chineseDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = .app
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }()
}
