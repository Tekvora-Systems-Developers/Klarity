import SwiftUI

struct ProjectDetailView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.openWindow) private var openWindow

    let projectId: UUID
    var isStandaloneWindow: Bool = false

    @State private var selectedTag: String? = nil
    @State private var isAddingHeading = false
    @State private var newHeadingTitle = ""

    private var project: ProjectItem? {
        store.projects.first { $0.id == projectId }
    }

    private var projectTasks: [TaskItem] {
        let all = store.tasks.filter { !$0.isCompleted && $0.projectId == projectId }
        let filtered: [TaskItem]
        if let selectedTag {
            filtered = all.filter { $0.tags.contains(selectedTag) }
        } else if let globalTag = store.activeTagFilter {
            filtered = all.filter { $0.tags.contains(globalTag) }
        } else {
            filtered = all
        }
        return filtered.sorted { $0.sortOrder < $1.sortOrder }
    }

    private var projectTags: [String] {
        let taskTags = store.tasks
            .filter { !$0.isCompleted && $0.projectId == projectId }
            .flatMap(\.tags)
        return Array(Set(taskTags)).sorted()
    }

    var body: some View {
        if let project {
            let projectBinding = Binding<ProjectItem>(
                get: { store.projects.first { $0.id == projectId } ?? project },
                set: { store.updateProject($0) }
            )

            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // Title Row
                        HStack(spacing: 11) {
                            PieProgressView(
                                progress: store.projectProgress(project),
                                size: 22,
                                strokeColor: Color(red: 0.16, green: 0.48, blue: 0.88)
                            )

                            TextField("Project Title", text: projectBinding.title)
                                .textFieldStyle(.plain)
                                .font(.system(size: 24, weight: .bold))

                            Menu {
                                Button("Add To-Do") {
                                    _ = store.addTask(projectId: projectId)
                                }
                                Button("Add Heading") {
                                    newHeadingTitle = ""
                                    isAddingHeading = true
                                }
                                if !isStandaloneWindow {
                                    Button("Open in New Window") {
                                        openWindow(value: projectId)
                                    }
                                }
                                Divider()
                                Button("Delete Project", role: .destructive) {
                                    store.deleteProject(projectId)
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(6)
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()

                            Spacer()

                            if !isStandaloneWindow {
                                Button {
                                    openWindow(value: projectId)
                                } label: {
                                    Image(systemName: "rectangle.on.rectangle")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help("Open Project in New Window")
                            }
                        }
                        .padding(.bottom, 8)

                        // Project Notes
                        TextField("Notes", text: projectBinding.notes, axis: .vertical)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                            .foregroundStyle(.primary.opacity(0.8))
                            .lineLimit(1...5)
                            .padding(.bottom, 14)

                        // Tag Filter Pills
                        if !projectTags.isEmpty {
                            HStack(spacing: 8) {
                                tagPill(title: "All", isSelected: selectedTag == nil) {
                                    selectedTag = nil
                                }
                                ForEach(projectTags, id: \.self) { tag in
                                    tagPill(title: tag, isSelected: selectedTag == tag) {
                                        selectedTag = (selectedTag == tag) ? nil : tag
                                    }
                                }
                            }
                            .padding(.bottom, 22)
                        }

                        // Unheaded tasks
                        let unheaded = projectTasks.filter { $0.headingId == nil }
                        if !unheaded.isEmpty {
                            VStack(spacing: 2) {
                                ForEach(unheaded) { task in
                                    TaskRowView(task: task, showParentSubtitle: false, showWhenStar: true)
                                }
                            }
                            .padding(.bottom, 18)
                        }

                        // Headings & their tasks
                        ForEach(project.headings.filter { !$0.isArchived }.sorted { $0.sortOrder < $1.sortOrder }) { heading in
                            headingSection(heading, in: project)
                        }

                        CompletedSectionView(tasks: store.completedTasks(for: .project(projectId)), showParentSubtitle: false)
                    }
                    .padding(.horizontal, 34)
                    .padding(.top, 24)
                    .padding(.bottom, 32)
                }

                if isStandaloneWindow {
                    BottomToolbarView(activeProjectId: projectId)
                }
            }
            .background(store.selectedTheme.windowBackground)
            .popover(isPresented: $isAddingHeading) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("New Heading")
                        .font(.headline)
                    TextField("Heading title", text: $newHeadingTitle)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 220)
                        .onSubmit {
                            let trimmed = newHeadingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                store.addHeading(to: projectId, title: trimmed)
                            }
                            isAddingHeading = false
                        }
                    HStack {
                        Spacer()
                        Button("Add") {
                            let trimmed = newHeadingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                store.addHeading(to: projectId, title: trimmed)
                            }
                            isAddingHeading = false
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                }
                .padding(14)
                .background(store.selectedTheme.windowBackground)
                .preferredColorScheme(store.selectedTheme.colorScheme)
            }
        } else {
            Text("Project not found")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private func headingSection(_ heading: ProjectHeading, in project: ProjectItem) -> some View {
        let items = projectTasks.filter { $0.headingId == heading.id }
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(heading.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(red: 0.16, green: 0.48, blue: 0.88))

                Spacer()

                Menu {
                    Button("Add To-Do Here") {
                        _ = store.addTask(projectId: project.id, headingId: heading.id)
                    }
                    Button("Archive Heading") {
                        store.archiveHeading(from: project.id, headingId: heading.id)
                    }
                    Divider()
                    Button("Delete Heading", role: .destructive) {
                        store.deleteHeading(from: project.id, headingId: heading.id)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 0.16, green: 0.48, blue: 0.88))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            .padding(.horizontal, 10)

            Divider()
                .opacity(0.45)
                .padding(.horizontal, 10)
                .padding(.bottom, 4)

            ForEach(items) { task in
                TaskRowView(task: task, showParentSubtitle: false, showWhenStar: true)
            }
        }
        .padding(.bottom, 22)
        .onDrop(of: [.text], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            provider.loadObject(ofClass: NSString.self) { item, _ in
                if let str = item as? String, let draggedId = UUID(uuidString: str) {
                    DispatchQueue.main.async {
                        store.moveTaskToHeading(draggedId, projectId: project.id, headingId: heading.id)
                    }
                }
            }
            return true
        }
    }

    @ViewBuilder
    private func tagPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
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
}
