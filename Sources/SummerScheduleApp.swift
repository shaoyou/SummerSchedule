import SwiftUI

@main
struct SummerScheduleApp: App {
    @StateObject private var store = AppStore(repository: LocalJSONRepository())

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 1100, minHeight: 720)
                .task {
                    await store.load()
                }
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(after: .saveItem) {
                Button("导出数据...") {
                    store.exportData()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }
        }
    }
}
