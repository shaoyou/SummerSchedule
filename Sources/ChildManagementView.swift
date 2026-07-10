import SwiftUI

struct ChildManagementView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selection: Child.ID?

    private var selectedChild: Child? {
        guard let selection else { return nil }
        return store.data.children.first { $0.id == selection }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HeaderView(title: "宝宝管理", subtitle: "新增宝宝后，可以在日程管理中给 TA 设置专属日程")
                Spacer()
                Button {
                    store.addChild()
                    selection = store.data.children.last?.id
                } label: {
                    Label("新建宝宝", systemImage: "person.badge.plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(24)

            Table(store.data.children, selection: $selection) {
                TableColumn("姓名") { child in
                    Text(child.name)
                        .fontWeight(.medium)
                }
                TableColumn("年级/备注") { child in
                    Text(child.grade.isEmpty ? "未填写" : child.grade)
                        .foregroundStyle(child.grade.isEmpty ? .secondary : .primary)
                }
                TableColumn("专属日程") { child in
                    Text("\(exclusiveScheduleCount(for: child)) 项")
                        .monospacedDigit()
                }
                .width(100)
            }
            .frame(minHeight: 260)

            if let selectedChild {
                ChildEditor(child: selectedChild)
                    .id(selectedChild.id)
                    .padding(24)
                    .background(Color(nsColor: .windowBackgroundColor))
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "person.2")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("选择一个宝宝进行编辑")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 220)
            }
        }
    }

    private func exclusiveScheduleCount(for child: Child) -> Int {
        store.data.schedules.filter {
            if case .child(let id) = $0.assignment {
                return id == child.id
            }
            return false
        }.count
    }
}

struct ChildEditor: View {
    @EnvironmentObject private var store: AppStore
    @State private var draft: Child
    @State private var showingDeleteConfirmation = false

    init(child: Child) {
        _draft = State(initialValue: child)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("编辑宝宝")
                .font(.headline)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                GridRow {
                    Text("姓名")
                    TextField("宝宝姓名", text: $draft.name)
                    Text("年级/备注")
                    TextField("例如：准六年级", text: $draft.grade)
                }
            }

            HStack {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("删除宝宝", systemImage: "trash")
                }
                Spacer()
                Button("保存修改") {
                    draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    if draft.name.isEmpty {
                        draft.name = "未命名宝宝"
                    }
                    store.updateChild(draft)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .confirmationDialog("删除宝宝会同时删除 TA 的打卡记录和专属日程，通用日程会保留。", isPresented: $showingDeleteConfirmation) {
            Button("删除 \(draft.name)", role: .destructive) {
                store.deleteChild(draft)
            }
            Button("取消", role: .cancel) {}
        }
    }
}
