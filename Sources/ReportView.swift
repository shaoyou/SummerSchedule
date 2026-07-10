import SwiftUI

struct ReportView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HeaderView(title: "完成情况", subtitle: "按日期查看两个孩子各自完成结果")

                ForEach(store.data.children) { child in
                    ChildReportSection(child: child)
                }
            }
            .padding(24)
        }
    }
}

struct ChildReportSection: View {
    @EnvironmentObject private var store: AppStore
    let child: Child

    private var records: [CheckInRecord] {
        store.data.checkIns
            .filter { $0.childID == child.id }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(child.name)
                    .font(.title3.weight(.semibold))
                Text(child.grade)
                    .foregroundStyle(.secondary)
            }

            if records.isEmpty {
                Text("还没有打卡记录")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                VStack(spacing: 8) {
                    ForEach(records) { record in
                        ReportRow(child: child, record: record)
                    }
                }
            }
        }
    }
}

struct ReportRow: View {
    @EnvironmentObject private var store: AppStore
    let child: Child
    let record: CheckInRecord

    private var assignedSchedules: [ScheduleItem] {
        store.schedules.filter { $0.isActive && $0.isAssigned(to: child.id) }
    }

    private var completed: [ScheduleItem] {
        assignedSchedules.filter { record.completedScheduleIDs.contains($0.id) }
    }

    private var score: DailyScore {
        record.score(for: store.data.schedules)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(DateFormatter.day.string(from: record.date))
                    .font(.headline.monospacedDigit())
                Spacer()
                Text("\(completed.count)/\(assignedSchedules.count) 项")
                    .foregroundStyle(.secondary)
                ScoreBadge(score: score)
            }

            FlowTags(items: completed.map(\.title), emptyText: "当天暂无完成项")

            if !record.note.isEmpty {
                Text(record.note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct FlowTags: View {
    let items: [String]
    let emptyText: String

    var body: some View {
        if items.isEmpty {
            Text(emptyText)
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            Text(items.joined(separator: "、"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
    }
}

struct HeaderView: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.largeTitle.weight(.bold))
            Text(subtitle)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}
