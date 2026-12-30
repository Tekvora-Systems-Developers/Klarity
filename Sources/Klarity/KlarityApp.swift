import SwiftUI

@main
struct KlarityApp: App {
    @State private var store = TaskStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .frame(minWidth: 740, minHeight: 500)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 920, height: 640)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New To-Do") {
                    store.isQuickEntryPresented = true
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("New Project") {
                    _ = store.addProject(title: "New Project", areaId: store.areas.first?.id)
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            }

            CommandGroup(after: .textEditing) {
                Button("Quick Find") {
                    store.isSearchPresented = true
                }
                .keyboardShortcut("f", modifiers: .command)

                Button("Manage Tags") {
                    store.isTagsManagerPresented = true
                }
                .keyboardShortcut("t", modifiers: .command)

                Button("Create Desktop Widget") {
                    store.isWidgetCreatorPresented = true
                }
                .keyboardShortcut("w", modifiers: [.command, .shift])

                Button("Quick Move") {
                    if !store.activeBatchIds.isEmpty {
                        store.isQuickMovePresented = true
                    }
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Button("Toggle Slim Mode") {
                    store.isSlimMode.toggle()
                }
                .keyboardShortcut("\\", modifiers: .command)
            }

            CommandGroup(replacing: .appSettings) {
                Button("Settings & Themes...") {
                    store.isSettingsPresented = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }

        // Standalone Project Windows
        WindowGroup("Project", for: UUID.self) { $projectId in
            if let projectId {
                ProjectDetailView(projectId: projectId, isStandaloneWindow: true)
                    .environment(store)
                    .frame(minWidth: 420, minHeight: 480)
                    .navigationTitle(store.project(for: projectId)?.title ?? "Project")
            }
        }
        .defaultSize(width: 480, height: 620)

        // Interactive Desktop Widgets
        WindowGroup("Desktop Widget", id: "desktop-widget", for: UUID.self) { $widgetId in
            if let widgetId {
                DesktopWidgetView(widgetId: widgetId)
                    .environment(store)
            }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
