import SwiftUI

struct StandardListView: View {
    @Environment(TaskStore.self) private var store
    let selection: SidebarSelection
    @State private var upcomingTagFilter: String? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                headerView
                    .padding(.bottom, 16)

                if selection == .upcoming {
                    upcomingContent
                } else if case .tag(let tagName) = selection {
                    tagGroupedContent(tagName: tagName)
                } else {
                    let items = store.filteredTasks(for: selection)
                    if items.isEmpty && store.completedTasks(for: selection).isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 2) {
                            ForEach(items) { task in
                                TaskRowView(
                                    task: task,
                                    showParentSubtitle: true,
                                    showWhenStar: selection != .today && selection != .inbox
                                )
                            }
                        }
                    }
                }

                if selection != .logbook {
                    CompletedSectionView(tasks: store.completedTasks(for: selection), showParentSubtitle: true)
                }
            }
            .padding(.horizontal, 34)
            .padding(.top, 24)
            .padding(.bottom, 32)
        }
        .background(store.selectedTheme.windowBackground)
    }

    @ViewBuilder
    private var headerView: some View {
        switch selection {
        case .inbox:
            headerRow(title: "Inbox", icon: "tray.fill", color: Color(red: 0.17, green: 0.56, blue: 0.94))
        case .upcoming:
            headerRow(title: "Upcoming", icon: "calendar", color: Color(red: 0.92, green: 0.28, blue: 0.38))
        case .anytime:
            headerRow(title: "Anytime", icon: "square.stack.3d.up.fill", color: Color(red: 0.15, green: 0.65, blue: 0.58))
        case .someday:
            headerRow(title: "Someday", icon: "archivebox.fill", color: Color(red: 0.72, green: 0.64, blue: 0.42))
        case .logbook:
            HStack {
                headerRow(title: "Logbook", icon: "checkmark.square.fill", color: Color(red: 0.24, green: 0.76, blue: 0.42))
                Spacer()
                if !store.filteredTasks(for: .logbook).isEmpty {
                    Button("Clear Completed") {
                        store.clearCompleted()
                    }
                    .font(.system(size: 12, weight: .medium))
                    .buttonStyle(.bordered)
                }
            }
        case .area(let areaId):
            let title = store.area(for: areaId)?.title ?? "Area"
            headerRow(title: title, icon: "cube", color: .secondary)
        case .tag(let tagName):
            headerRow(title: tagName, icon: "tag", color: .secondary)
        default:
            EmptyView()
        }
    }

    private func headerRow(title: String, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 21))
                .foregroundStyle(color)
            Text(title)
                .font(.system(size: 26, weight: .bold))
            Spacer()
        }
    }

    // MARK: - Upcoming View (Screenshot #1 style)
    @ViewBuilder
    private var upcomingContent: some View {
        let rawItems = store.filteredTasks(for: .upcoming)
        let upcomingTags = Array(Set(rawItems.flatMap(\.tags))).sorted()
        let items = upcomingTagFilter == nil ? rawItems : rawItems.filter { $0.tags.contains(upcomingTagFilter!) }

        if !upcomingTags.isEmpty {
            HStack(spacing: 8) {
                upcomingTagPill(title: "All", isSelected: upcomingTagFilter == nil) {
                    upcomingTagFilter = nil
                }
                ForEach(upcomingTags, id: \.self) { tag in
                    upcomingTagPill(title: tag, isSelected: upcomingTagFilter == tag) {
                        upcomingTagFilter = (upcomingTagFilter == tag) ? nil : tag
                    }
                }
            }
            .padding(.bottom, 18)
        }

        if items.isEmpty {
            emptyState
        } else {
            let grouped = Dictionary(grouping: items) { task -> Date in
                if case .upcoming(let d) = task.schedule {
                    return Calendar.current.startOfDay(for: d)
                }
                return Calendar.current.startOfDay(for: Date())
            }
            let sortedDates = grouped.keys.sorted()

            VStack(alignment: .leading, spacing: 24) {
                ForEach(sortedDates, id: \.self) { date in
                    let dayNum = Calendar.current.component(.day, from: date)
                    let dayOffset = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: date).day ?? 99
                    let dayEvents = store.showCalendarEvents ? store.events(forDayOffset: dayOffset) : []

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(dayNum)")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.primary)
                            Text(upcomingWeekdayLabel(date))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 10)

                        Divider()
                            .opacity(0.35)
                            .padding(.horizontal, 10)

                        if !dayEvents.isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                ForEach(dayEvents) { event in
                                    HStack(spacing: 7) {
                                        if let time = event.timeLabel {
                                            Text(time)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(Color(hex: event.colorHex))
                                                .frame(minWidth: 56, alignment: .leading)
                                        }
                                        Text(event.title)
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(.primary.opacity(0.75))
                                    }
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                        }

                        ForEach(grouped[date] ?? []) { task in
                            TaskRowView(task: task, showParentSubtitle: true)
                        }
                    }
                    .onDrop(of: [.text], isTargeted: nil) { providers in
                        guard let provider = providers.first else { return false }
                        provider.loadObject(ofClass: NSString.self) { item, _ in
                            if let str = item as? String, let draggedId = UUID(uuidString: str) {
                                DispatchQueue.main.async {
                                    store.setSchedule(draggedId, schedule: .upcoming(date))
                                }
                            }
                        }
                        return true
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func upcomingTagPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .white : .secondary)
                .padding(.horizontal, 11)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.secondary.opacity(0.7) : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tag Grouped View (Screenshot #5 style)
    @ViewBuilder
    private func tagGroupedContent(tagName: String) -> some View {
        let items = store.filteredTasks(for: .tag(tagName))
        if items.isEmpty {
            emptyState
        } else {
            let ungrouped = items.filter { $0.projectId == nil }
            let byProject = Dictionary(grouping: items.filter { $0.projectId != nil }) { $0.projectId! }
            let projectIds = byProject.keys.sorted {
                (store.project(for: $0)?.sortOrder ?? 0) < (store.project(for: $1)?.sortOrder ?? 0)
            }

            VStack(alignment: .leading, spacing: 22) {
                if !ungrouped.isEmpty {
                    VStack(spacing: 2) {
                        ForEach(ungrouped) { task in
                            TaskRowView(task: task, showParentSubtitle: false, showWhenStar: true)
                        }
                    }
                }

                ForEach(projectIds, id: \.self) { pid in
                    if let proj = store.project(for: pid) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                PieProgressView(progress: store.projectProgress(proj), size: 15, strokeColor: store.selectedTheme.accentColor)
                                Text(proj.title)
                                    .font(.system(size: 14, weight: .bold))
                                Spacer()
                            }
                            .padding(.horizontal, 10)

                            Divider()
                                .opacity(0.35)
                                .padding(.horizontal, 10)

                            ForEach(byProject[pid] ?? []) { task in
                                TaskRowView(task: task, showParentSubtitle: false, showWhenStar: true)
                            }
                        }
                    }
                }
            }
        }
    }

    private func upcomingWeekdayLabel(_ date: Date) -> String {
        if Calendar.current.isDateInTomorrow(date) {
            return "Tomorrow"
        }
        let fmt = DateFormatter()
        fmt.dateFormat = "EEEE"
        return fmt.string(from: date)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.tertiary)
            Text("No to-dos here")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}
