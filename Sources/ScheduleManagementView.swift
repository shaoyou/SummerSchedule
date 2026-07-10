import SwiftUI

struct ScheduleManagementView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selection: ScheduleItem.ID?
    @State private var childFilter = "all"

    private var filteredSchedules: [ScheduleItem] {
        guard childFilter != "all", let childID = UUID(uuidString: childFilter) else {
            return store.schedules
        }
        return store.schedules.filter { $0.isAssigned(to: childID) }
    }

    private var selectedChild: Child? {
        guard let id = UUID(uuidString: childFilter) else { return nil }
        return store.data.children.first { $0.id == id }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HeaderView(title: "日程管理", subtitle: "可以给所有宝宝设置通用日程，也可以给某个宝宝设置专属日程")
                Spacer()
                Picker("宝宝", selection: $childFilter) {
                    Text("全部日程").tag("all")
                    ForEach(store.data.children) { child in
                        Text(child.name).tag(child.id.uuidString)
                    }
                }
                .frame(width: 160)
                Button {
                    store.addSchedule(for: selectedChild)
                    selection = store.schedules.last?.id
                } label: {
                    Label("新建日程", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(24)

            Table(filteredSchedules, selection: $selection) {
                TableColumn("时间") { item in
                    Text(item.timeText)
                        .font(.body.monospacedDigit())
                }
                .width(110)
                TableColumn("事项") { item in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .fontWeight(.medium)
                        Text(item.detail)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                TableColumn("分类") { item in
                    Text(item.category.rawValue)
                }
                .width(80)
                TableColumn("分值") { item in
                    Text(String(item.points))
                }
                .width(60)
                TableColumn("适用宝宝") { item in
                    Text(store.assignmentText(for: item.assignment))
                }
                .width(90)
                TableColumn("状态") { item in
                    Text(item.isActive ? "启用" : "停用")
                        .foregroundStyle(item.isActive ? .green : .secondary)
                }
                .width(70)
            }
            .frame(minHeight: 260)

            if let selected = selectedItem {
                ScheduleEditor(item: selected)
                    .id(selected.id)
                    .padding(24)
                    .background(Color(nsColor: .windowBackgroundColor))
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "calendar")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("选择一个日程进行编辑")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                    .frame(maxWidth: .infinity, minHeight: 220)
            }
        }
    }

    private var selectedItem: ScheduleItem? {
        guard let selection else { return nil }
        return store.data.schedules.first { $0.id == selection }
    }
}

struct ScheduleEditor: View {
    @EnvironmentObject private var store: AppStore
    @State private var draft: ScheduleItem

    init(item: ScheduleItem) {
        _draft = State(initialValue: item)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("编辑日程")
                    .font(.headline)
                Spacer()
                Toggle("启用", isOn: $draft.isActive)
                    .toggleStyle(.switch)
            }

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                GridRow {
                    Text("事项")
                    TextField("事项名称", text: $draft.title)
                    Text("分类")
                    Picker("分类", selection: $draft.category) {
                        ForEach(ScheduleCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .labelsHidden()
                }

                GridRow {
                    Text("开始")
                    TimeMinutePicker(minutes: $draft.startMinutes)
                    Text("结束")
                    TimeMinutePicker(minutes: $draft.endMinutes)
                }

                GridRow {
                    Text("分值")
                    Stepper(value: $draft.points, in: 1...30) {
                        Text("\(draft.points) 分")
                            .monospacedDigit()
                    }
                    Text("对象")
                    Picker("对象", selection: assignmentBinding) {
                        Text("所有宝宝").tag("all")
                        ForEach(store.data.children) { child in
                            Text(child.name).tag(child.id.uuidString)
                        }
                    }
                    .labelsHidden()
                }

                GridRow {
                    Text("说明")
                    TextField("孩子能看懂的执行标准", text: $draft.detail, axis: .vertical)
                        .gridCellColumns(3)
                }
            }

            HStack {
                Button(role: .destructive) {
                    store.deleteSchedule(draft)
                } label: {
                    Label("删除", systemImage: "trash")
                }
                Spacer()
                Button("保存修改") {
                    normalizeTimes()
                    store.updateSchedule(draft)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var assignmentBinding: Binding<String> {
        Binding(
            get: {
                switch draft.assignment {
                case .all:
                    return "all"
                case .child(let id):
                    return id.uuidString
                }
            },
            set: { value in
                if value == "all" {
                    draft.assignment = .all
                } else if let id = UUID(uuidString: value) {
                    draft.assignment = .child(id)
                }
            }
        )
    }

    private func normalizeTimes() {
        draft.startMinutes = max(0, min(23 * 60 + 59, draft.startMinutes))
        draft.endMinutes = max(draft.startMinutes + 5, min(24 * 60 - 1, draft.endMinutes))
    }
}

struct TimeMinutePicker: View {
    @Binding var minutes: Int

    var body: some View {
        HStack(spacing: 6) {
            Stepper(value: hour, in: 0...23) {
                Text(String(format: "%02d", minutes / 60))
                    .font(.body.monospacedDigit())
                    .frame(width: 28, alignment: .trailing)
            }
            Text(":")
            Stepper(value: minute, in: 0...59, step: 5) {
                Text(String(format: "%02d", minutes % 60))
                    .font(.body.monospacedDigit())
                    .frame(width: 28, alignment: .trailing)
            }
        }
    }

    private var hour: Binding<Int> {
        Binding(
            get: { minutes / 60 },
            set: { minutes = $0 * 60 + minutes % 60 }
        )
    }

    private var minute: Binding<Int> {
        Binding(
            get: { minutes % 60 },
            set: { minutes = (minutes / 60) * 60 + $0 }
        )
    }
}
