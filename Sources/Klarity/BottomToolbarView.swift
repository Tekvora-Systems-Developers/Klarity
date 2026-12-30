import SwiftUI

struct BottomToolbarView: View {
    @Environment(TaskStore.self) private var store
    var activeProjectId: UUID? = nil

    @State private var showWhenPopover = false
    @State private var isAddingHeading = false
    @State private var headingTitle = ""

    private var selectedTask: TaskItem? {
        guard let id = store.selectedTaskId else { return nil }
        return store.tasks.first { $0.id == id }
    }

    var body: some View {
        VStack(spacing: 0) {
            Divider().opacity(0.35)
            HStack(spacing: 28) {
                Button {
                    store.isQuickEntryPresented = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("New To-Do Modal (⌘N)")

                if activeProjectId != nil {
                    Button {
                        headingTitle = ""
                        isAddingHeading = true
                    } label: {
                        Image(systemName: "rectangle.badge.plus")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help("New Heading")
                    .popover(isPresented: $isAddingHeading) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("New Heading")
                                .font(.headline)
                            TextField("Heading title", text: $headingTitle)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 220)
                                .onSubmit {
                                    commitHeading()
                                }
                            HStack {
                                Spacer()
                                Button("Add") {
                                    commitHeading()
                                }
                                .keyboardShortcut(.defaultAction)
                            }
                        }
                        .padding(14)
                        .background(store.selectedTheme.windowBackground)
                        .preferredColorScheme(store.selectedTheme.colorScheme)
                    }
                }

                Button {
                    if selectedTask != nil {
                        showWhenPopover = true
                    }
                } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 14, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(selectedTask == nil ? Color.secondary.opacity(0.45) : Color.secondary)
                .disabled(selectedTask == nil)
                .help("Schedule Selected To-Do")
                .popover(isPresented: $showWhenPopover) {
                    if let task = selectedTask {
                        WhenPopoverView(currentSchedule: task.schedule) { newSchedule in
                            store.setSchedule(task.id, schedule: newSchedule)
                        }
                    }
                }

                Menu {
                    if let task = selectedTask {
                        Button("Inbox") {
                            store.moveTask(task.id, toProject: nil, areaId: nil)
                        }
                        Divider()
                        ForEach(store.projects) { project in
                            Button(project.title) {
                                store.moveTask(task.id, toProject: project.id)
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(selectedTask == nil ? Color.secondary.opacity(0.45) : Color.secondary)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .disabled(selectedTask == nil)
                .help("Move Selected To-Do")

                Button {
                    store.isSearchPresented = true
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Quick Find (⌘F)")

                Button {
                    store.isTagsManagerPresented = true
                } label: {
                    Image(systemName: "tag")
                        .font(.system(size: 13.5, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Tags (⌘T)")

                Button {
                    store.isWidgetCreatorPresented = true
                } label: {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 13.5, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Desktop Widgets")

                Button {
                    store.isSettingsPresented = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13.5, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Themes & Settings (⌘,)")
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(store.selectedTheme.windowBackground)
            .focusEffectDisabled()
        }
    }

    private func commitHeading() {
        guard let pid = activeProjectId else { return }
        let trimmed = headingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.addHeading(to: pid, title: trimmed)
        isAddingHeading = false
    }
}
