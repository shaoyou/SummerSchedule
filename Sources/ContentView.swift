import SwiftUI

enum AppSection: String, CaseIterable, Identifiable {
    case checkIn = "每日打卡"
    case schedules = "日程管理"
    case children = "宝宝管理"
    case reports = "完成情况"

    var id: String { rawValue }
}

struct ContentView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedSection: AppSection = .checkIn

    var body: some View {
        NavigationSplitView {
            List(AppSection.allCases, selection: $selectedSection) { section in
                Label(section.rawValue, systemImage: icon(for: section))
                    .tag(section)
            }
            .navigationTitle("暑假日程")
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        store.exportData()
                    } label: {
                        Label("导出", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
        } detail: {
            switch selectedSection {
            case .checkIn:
                CheckInView()
            case .schedules:
                ScheduleManagementView()
            case .children:
                ChildManagementView()
            case .reports:
                ReportView()
            }
        }
        .alert("提示", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("好") { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private func icon(for section: AppSection) -> String {
        switch section {
        case .checkIn:
            return "checkmark.square"
        case .schedules:
            return "calendar.badge.clock"
        case .children:
            return "person.2"
        case .reports:
            return "chart.bar"
        }
    }
}
