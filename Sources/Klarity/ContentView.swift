import SwiftUI

struct ContentView: View {
    @Environment(TaskStore.self) private var store
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        @Bindable var store = store
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 200, ideal: 228, max: 280)
        } detail: {
            VStack(spacing: 0) {
                // Slim Mode Top Title Switcher (like Things 3 Slim Mode)
                if store.isSlimMode || columnVisibility == .detailOnly {
                    slimHeaderBar
                }

                ZStack(alignment: .bottom) {
                    detailContent

                    if store.selectedTaskIds.count > 1 {
                        batchActionBar
                            .padding(.bottom, 12)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }

                BottomToolbarView(activeProjectId: activeProjectId)
            }
            .background(store.selectedTheme.windowBackground)
        }
        .navigationSplitViewStyle(.balanced)
        .preferredColorScheme(store.selectedTheme.colorScheme)
        .onChange(of: store.isSlimMode) { _, slim in
            withAnimation(.easeInOut(duration: 0.22)) {
                columnVisibility = slim ? .detailOnly : .all
            }
        }
        .sheet(isPresented: $store.isSearchPresented) {
            SearchSheetView()
                .environment(store)
        }
        .sheet(isPresented: $store.isQuickEntryPresented) {
            QuickEntryModalView(
                defaultSchedule: defaultScheduleForSelection,
                defaultProjectId: activeProjectId
            )
            .environment(store)
        }
        .sheet(isPresented: $store.isTagsManagerPresented) {
            TagsManagerView()
                .environment(store)
        }
        .sheet(isPresented: $store.isSettingsPresented) {
            SettingsView()
                .environment(store)
        }
        .sheet(isPresented: $store.isWidgetCreatorPresented) {
            WidgetCreatorModalView()
                .environment(store)
        }
        .sheet(isPresented: $store.isQuickMovePresented) {
            QuickMoveModalView()
                .environment(store)
        }
    }

    // MARK: - Slim Mode Title Switcher
    private var slimHeaderBar: some View {
        HStack {
            Button {
                store.isSlimMode.toggle()
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Show Sidebar (⌘\\)")

            Spacer()

            Menu {
                Button("Inbox") { store.selection = .inbox }
                Button("Today") { store.selection = .today }
                Button("Upcoming") { store.selection = .upcoming }
                Button("Anytime") { store.selection = .anytime }
                Button("Someday") { store.selection = .someday }
                Button("Logbook") { store.selection = .logbook }
                if !store.projects.isEmpty {
                    Divider()
                    ForEach(store.projects.filter { !$0.isCompleted }) { proj in
                        Button(proj.title) { store.selection = .project(proj.id) }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(currentListTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Spacer()

            Color.clear.frame(width: 18, height: 14)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(store.selectedTheme.windowBackground)
    }

    // MARK: - Batch Multi-Select Bar
    private var batchActionBar: some View {
        HStack(spacing: 12) {
            Text("\(store.selectedTaskIds.count) selected")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.primary)

            Divider().frame(height: 14)

            Button("Complete") {
                store.batchComplete()
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(store.selectedTheme.accentColor)

            Button("Today") {
                store.batchSchedule(.today)
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color(red: 0.90, green: 0.65, blue: 0.08))

            Button("Move...") {
                store.isQuickMovePresented = true
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.primary)

            Button("Delete") {
                store.batchDelete()
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.red)

            Button {
                store.clearSelection()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(store.selectedTheme.windowBackground)
                .shadow(color: .black.opacity(0.14), radius: 12, y: 4)
        )
        .overlay(
            Capsule()
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }

    private var currentListTitle: String {
        switch store.selection ?? .today {
        case .inbox: return "Inbox"
        case .today: return "Today"
        case .upcoming: return "Upcoming"
        case .calendar: return "Calendar"
        case .anytime: return "Anytime"
        case .someday: return "Someday"
        case .logbook: return "Logbook"
        case .area(let id): return store.area(for: id)?.title ?? "Area"
        case .project(let id): return store.project(for: id)?.title ?? "Project"
        case .tag(let name): return name
        }
    }

    private var activeProjectId: UUID? {
        if case .project(let pid) = store.selection {
            return pid
        }
        return nil
    }

    private var defaultScheduleForSelection: TaskSchedule {
        switch store.selection {
        case .today: return .today
        case .anytime: return .anytime
        case .someday: return .someday
        case .upcoming:
            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
            return .upcoming(tomorrow)
        case .project, .area: return .anytime
        default: return .inbox
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch store.selection ?? .today {
        case .today:
            TodayView()
        case .calendar:
            CalendarView()
        case .project(let projectId):
            ProjectDetailView(projectId: projectId, isStandaloneWindow: false)
        default:
            StandardListView(selection: store.selection ?? .today)
        }
    }
}
