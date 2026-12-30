import SwiftUI

struct SidebarView: View {
    @Environment(TaskStore.self) private var store
    @State private var isAddingList = false
    @State private var newListTitle = ""
    @State private var newListIsArea = false
    @State private var newListAreaId: UUID? = nil

    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    smartListRow(.inbox, title: "Inbox", icon: "tray.fill", color: Color(red: 0.17, green: 0.56, blue: 0.94), count: store.inboxCount)
                    smartListRow(.today, title: "Today", icon: "star.fill", color: Color(red: 0.98, green: 0.78, blue: 0.18), count: store.todayTotalCount, badgeCount: store.eveningCount)
                    smartListRow(.upcoming, title: "Upcoming", icon: "calendar", color: Color(red: 0.92, green: 0.28, blue: 0.38))
                    smartListRow(.calendar, title: "Calendar", icon: "calendar.badge.clock", color: Color(red: 0.24, green: 0.52, blue: 0.94))
                    smartListRow(.anytime, title: "Anytime", icon: "square.stack.3d.up.fill", color: Color(red: 0.15, green: 0.65, blue: 0.58))
                    smartListRow(.someday, title: "Someday", icon: "archivebox.fill", color: Color(red: 0.72, green: 0.64, blue: 0.42))
                        .padding(.bottom, 10)

                    smartListRow(.logbook, title: "Logbook", icon: "checkmark.square.fill", color: Color(red: 0.24, green: 0.76, blue: 0.42))
                        .padding(.bottom, 14)

                    // Standalone projects (if any)
                    if !store.standaloneProjects.isEmpty {
                        ForEach(store.standaloneProjects) { project in
                            projectRow(project)
                        }
                        .padding(.bottom, 10)
                    }

                    // Areas & their projects
                    ForEach(store.areas.sorted { $0.sortOrder < $1.sortOrder }) { area in
                        areaSection(area)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }

            Divider()
                .opacity(0.45)

            // Bottom Sidebar Bar
            HStack {
                Menu {
                    Button {
                        newListIsArea = false
                        newListAreaId = store.areas.first?.id
                        newListTitle = ""
                        isAddingList = true
                    } label: {
                        Label("New Project", systemImage: "circle.lefthalf.filled")
                    }

                    Button {
                        newListIsArea = true
                        newListTitle = ""
                        isAddingList = true
                    } label: {
                        Label("New Area", systemImage: "cube")
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                        Text("New List")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 5)
                    .padding(.horizontal, 6)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer()

                Menu {
                    Button {
                        store.isTagsManagerPresented = true
                    } label: {
                        Label("Manage Tags...", systemImage: "tag")
                    }
                    Button {
                        store.isWidgetCreatorPresented = true
                    } label: {
                        Label("Create Desktop Widget...", systemImage: "macwindow.on.rectangle")
                    }
                    Button {
                        store.isSettingsPresented = true
                    } label: {
                        Label("Themes & Settings...", systemImage: "gearshape")
                    }
                    Divider()
                    if store.activeTagFilter != nil {
                        Button("Clear Tag Filter") {
                            store.activeTagFilter = nil
                        }
                    }
                    ForEach(store.availableTags, id: \.self) { tag in
                        Button {
                            store.activeTagFilter = (store.activeTagFilter == tag) ? nil : tag
                        } label: {
                            if store.activeTagFilter == tag {
                                Label(tag, systemImage: "checkmark")
                            } else {
                                Text(tag)
                            }
                        }
                    }
                    Divider()
                    Button("Reset Sample Data") {
                        store.resetToSampleData()
                    }
                } label: {
                    Image(systemName: store.activeTagFilter == nil ? "slider.horizontal.3" : "line.3.horizontal.decrease.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(store.activeTagFilter == nil ? Color.secondary : Color.accentColor)
                        .padding(5)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Filter by Tag or Reset Data")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
        }
        .background(store.selectedTheme.sidebarBackground)
        .focusEffectDisabled()
        .sheet(isPresented: $isAddingList) {
            newListSheet
        }
    }

    @ViewBuilder
    private func smartListRow(
        _ target: SidebarSelection,
        title: String,
        icon: String,
        color: Color,
        count: Int = 0,
        badgeCount: Int = 0
    ) -> some View {
        let isSelected = store.selection == target
        Button {
            store.selection = target
        } label: {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(color)
                    .frame(width: 18, alignment: .center)

                Text(title)
                    .font(.system(size: 13.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(.primary)

                Spacer()

                if badgeCount > 0 {
                    Text("\(badgeCount)")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Color(red: 0.92, green: 0.25, blue: 0.42)))
                }

                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isSelected ? Color.primary.opacity(0.08) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
    }

    @ViewBuilder
    private func areaSection(_ area: AreaItem) -> some View {
        let isSelected = store.selection == .area(area.id)
        VStack(alignment: .leading, spacing: 1) {
            Button {
                store.selection = .area(area.id)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "cube")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(.secondary)
                        .frame(width: 18, alignment: .center)

                    Text(area.title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.primary)

                    Spacer()
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? Color.primary.opacity(0.08) : Color.clear)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 8)

            ForEach(store.projects(in: area)) { project in
                projectRow(project)
            }
        }
    }

    @ViewBuilder
    private func projectRow(_ project: ProjectItem) -> some View {
        let isSelected = store.selection == .project(project.id)
        let progress = store.projectProgress(project)
        Button {
            store.selection = .project(project.id)
        } label: {
            HStack(spacing: 9) {
                PieProgressView(
                    progress: progress,
                    size: 14,
                    strokeColor: isSelected ? Color(red: 0.16, green: 0.48, blue: 0.88) : Color.secondary.opacity(0.65)
                )
                .frame(width: 18, alignment: .center)

                Text(project.title)
                    .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer()
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isSelected ? Color.primary.opacity(0.08) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Delete Project", role: .destructive) {
                store.deleteProject(project.id)
            }
        }
    }

    private var newListSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(newListIsArea ? "New Area" : "New Project")
                .font(.headline)

            TextField(newListIsArea ? "Area name (e.g. Finance)" : "Project name", text: $newListTitle)
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)

            if !newListIsArea && !store.areas.isEmpty {
                Picker("Area", selection: $newListAreaId) {
                    Text("None").tag(UUID?.none)
                    ForEach(store.areas) { area in
                        Text(area.title).tag(UUID?.some(area.id))
                    }
                }
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    isAddingList = false
                }
                Button("Create") {
                    let trimmed = newListTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    if newListIsArea {
                        _ = store.addArea(title: trimmed)
                    } else {
                        _ = store.addProject(title: trimmed, areaId: newListAreaId)
                    }
                    isAddingList = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }
}
