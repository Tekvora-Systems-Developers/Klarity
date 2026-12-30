import SwiftUI

struct SearchSheetView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var isFocused: Bool

    private var matchingProjects: [ProjectItem] {
        guard !query.isEmpty else { return [] }
        return store.projects.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    private var matchingTasks: [TaskItem] {
        guard !query.isEmpty else { return Array(store.tasks.filter { !$0.isCompleted }.prefix(8)) }
        return store.tasks.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.notes.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                TextField("Quick Find tasks or projects...", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .focused($isFocused)
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(14)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if !matchingProjects.isEmpty {
                        Text("Projects")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.top, 8)

                        ForEach(matchingProjects) { project in
                            Button {
                                store.selection = .project(project.id)
                                dismiss()
                            } label: {
                                HStack(spacing: 8) {
                                    PieProgressView(progress: store.projectProgress(project), size: 13)
                                    Text(project.title)
                                        .font(.system(size: 13, weight: .medium))
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(query.isEmpty ? "Recent To-Dos" : "To-Dos")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.top, 8)

                    ForEach(matchingTasks) { task in
                        Button {
                            jumpToTask(task)
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: task.isCompleted ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 12))
                                    .foregroundStyle(task.isCompleted ? Color.accentColor : Color.secondary)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(task.title)
                                        .font(.system(size: 13))
                                        .foregroundStyle(.primary)
                                    if let sub = store.parentSubtitle(for: task) {
                                        Text(sub)
                                            .font(.system(size: 11))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .frame(width: 440, height: 360)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
        .onAppear {
            isFocused = true
        }
    }

    private func jumpToTask(_ task: TaskItem) {
        store.selectedTaskId = task.id
        store.expandedTaskId = task.id
        if let pid = task.projectId {
            store.selection = .project(pid)
        } else if task.schedule.isTodayOrEvening {
            store.selection = .today
        } else if task.isCompleted {
            store.selection = .logbook
        } else if task.schedule == .someday {
            store.selection = .someday
        } else if task.schedule == .anytime {
            store.selection = .anytime
        } else {
            store.selection = .inbox
        }
    }
}
