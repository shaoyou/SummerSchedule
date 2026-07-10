import SwiftUI

struct CheckInView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .center) {
                    HeaderView(title: "每日打卡", subtitle: DateFormatter.chineseDay.string(from: store.selectedDate))
                    Spacer()
                    CheckInDateControl(date: $store.selectedDate)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    ForEach(store.data.children) { child in
                        ChildCheckInCard(child: child)
                    }
                }
            }
            .padding(24)
        }
    }
}

struct CheckInDateControl: View {
    @Binding var date: Date

    private var calendar: Calendar { .app }
    private var components: DateComponents {
        calendar.dateComponents([.year, .month, .day], from: date)
    }
    private var currentYear: Int {
        calendar.component(.year, from: Date())
    }
    private var selectedYear: Int {
        components.year ?? currentYear
    }
    private var selectedMonth: Int {
        components.month ?? 1
    }
    private var selectedDay: Int {
        components.day ?? 1
    }
    private var yearRange: [Int] {
        let lower = min(currentYear - 2, selectedYear)
        let upper = max(currentYear + 2, selectedYear)
        return Array(lower...upper)
    }
    private var daysInSelectedMonth: [Int] {
        let count = calendar.range(of: .day, in: .month, for: date)?.count ?? 31
        return Array(1...count)
    }
    private var isToday: Bool {
        calendar.isDateInToday(date)
    }

    var body: some View {
        HStack(spacing: 8) {
            Text("打卡日期")
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)

            Picker("年", selection: yearBinding) {
                ForEach(yearRange, id: \.self) { year in
                    Text(verbatim: "\(year)年").tag(year)
                }
            }
            .frame(width: 118)
            .fixedSize(horizontal: true, vertical: false)

            Picker("月", selection: monthBinding) {
                ForEach(1...12, id: \.self) { month in
                    Text(verbatim: "\(month)月").tag(month)
                }
            }
            .frame(width: 82)
            .fixedSize(horizontal: true, vertical: false)

            Picker("日", selection: dayBinding) {
                ForEach(daysInSelectedMonth, id: \.self) { day in
                    Text(verbatim: "\(day)日").tag(day)
                }
            }
            .frame(width: 82)
            .fixedSize(horizontal: true, vertical: false)

            if !isToday {
                Button {
                    date = calendar.startOfDay(for: Date())
                } label: {
                    Label("今日", systemImage: "arrow.uturn.left")
                }
                .buttonStyle(.bordered)
            }
        }
        .pickerStyle(.menu)
    }

    private var yearBinding: Binding<Int> {
        Binding(
            get: { selectedYear },
            set: { update(year: $0, month: selectedMonth, day: selectedDay) }
        )
    }

    private var monthBinding: Binding<Int> {
        Binding(
            get: { selectedMonth },
            set: { update(year: selectedYear, month: $0, day: selectedDay) }
        )
    }

    private var dayBinding: Binding<Int> {
        Binding(
            get: { min(selectedDay, daysInSelectedMonth.last ?? selectedDay) },
            set: { update(year: selectedYear, month: selectedMonth, day: $0) }
        )
    }

    private func update(year: Int, month: Int, day: Int) {
        var parts = DateComponents()
        parts.calendar = calendar
        parts.year = year
        parts.month = month

        let safeDay = min(day, daysInMonth(year: year, month: month))
        parts.day = safeDay

        if let newDate = calendar.date(from: parts) {
            date = calendar.startOfDay(for: newDate)
        }
    }

    private func daysInMonth(year: Int, month: Int) -> Int {
        var parts = DateComponents()
        parts.calendar = calendar
        parts.year = year
        parts.month = month
        parts.day = 1
        guard let monthDate = calendar.date(from: parts),
              let range = calendar.range(of: .day, in: .month, for: monthDate) else {
            return 31
        }
        return range.count
    }
}

struct ChildCheckInCard: View {
    @EnvironmentObject private var store: AppStore
    let child: Child

    private var assignedSchedules: [ScheduleItem] {
        store.schedules.filter { $0.isActive && $0.isAssigned(to: child.id) }
    }

    private var record: CheckInRecord {
        store.record(for: child)
    }

    private var score: DailyScore {
        record.score(for: store.data.schedules)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(child.name)
                        .font(.title2.weight(.semibold))
                    Text(child.grade)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ScoreBadge(score: score)
            }

            Divider()

            ForEach(assignedSchedules) { schedule in
                Toggle(isOn: Binding(
                    get: { record.completedScheduleIDs.contains(schedule.id) },
                    set: { store.setCompleted($0, schedule: schedule, child: child) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(schedule.timeText)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Text(schedule.title)
                                .font(.body.weight(.medium))
                            Spacer()
                            Text("+\(schedule.points)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        if !schedule.detail.isEmpty {
                            Text(schedule.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
                .toggleStyle(.checkbox)
            }

            TextField("今天的备注", text: Binding(
                get: { record.note },
                set: { store.updateNote($0, child: child) }
            ), axis: .vertical)
            .textFieldStyle(.roundedBorder)
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct ScoreBadge: View {
    let score: DailyScore

    var body: some View {
        VStack(spacing: 2) {
            Text("\(score.percent)%")
                .font(.title2.monospacedDigit().weight(.bold))
            Text(score.level)
                .font(.caption.weight(.semibold))
            Text("\(score.earned)/\(score.possible)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(tint.opacity(0.14))
        .foregroundStyle(tint)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var tint: Color {
        switch score.percent {
        case 90...:
            return .green
        case 75..<90:
            return .blue
        case 60..<75:
            return .orange
        default:
            return .red
        }
    }
}
