import SwiftUI

struct TaskRowView: View {
    @Environment(TaskStore.self) private var store
    let task: TaskItem
    var showParentSubtitle: Bool = true
    var showWhenStar: Bool = false

    @State private var showWhenPopover = false
    @State private var newChecklistTitle = ""
    @State private var isHovering = false
    @FocusState private var titleFocused: Bool

    private var isSelected: Bool {
        store.selectedTaskId == task.id || store.selectedTaskIds.contains(task.id)
    }
    private var isExpanded: Bool { store.expandedTaskId == task.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isExpanded {
                expandedEditor
            } else {
                compactRow
            }
        }
        .contextMenu {
            Button(task.isCompleted ? "Mark Incomplete" : "Complete") {
                store.toggleComplete(task.id)
            }
            Divider()
            Menu("When") {
                Button("Today") { store.setSchedule(task.id, schedule: .today) }
                Button("This Evening") { store.setSchedule(task.id, schedule: .evening) }
                Button("Tomorrow") {
                    let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                    store.setSchedule(task.id, schedule: .upcoming(tomorrow))
                }
                Button("Anytime") { store.setSchedule(task.id, schedule: .anytime) }
                Button("Someday") { store.setSchedule(task.id, schedule: .someday) }
            }
            Menu("Move to") {
                Button("Inbox (No Project)") {
                    store.moveTask(task.id, toProject: nil, areaId: nil)
                }
                Divider()
                ForEach(store.projects) { project in
                    Button(project.title) {
                        store.moveTask(task.id, toProject: project.id)
                    }
                }
            }
            Divider()
            Button("Edit Details") {
                store.selectedTaskId = task.id
                store.expandedTaskId = task.id
            }
            Button("Delete", role: .destructive) {
                store.deleteTask(task.id)
            }
        }
    }

    // MARK: - Compact Row
    private var compactRow: some View {
        HStack(alignment: .top, spacing: 10) {
            checkboxButton
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let upcomingLabel = upcomingBadgeText {
                        Text(upcomingLabel)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(Color.primary.opacity(0.16), lineWidth: 1)
                            )
                    }

                    if showWhenStar && task.schedule.isTodayOrEvening && !task.isCompleted {
                        Image(systemName: task.schedule == .evening ? "moon.fill" : "star.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(task.schedule == .evening ? Color(red: 0.45, green: 0.56, blue: 0.95) : Color(red: 0.98, green: 0.78, blue: 0.18))
                    }

                    Text(task.title.isEmpty ? "New To-Do" : task.title)
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(task.isCompleted ? .secondary : (task.title.isEmpty ? .tertiary : .primary))
                        .strikethrough(task.isCompleted, color: .secondary)

                    if task.hasNotes {
                        Image(systemName: "doc.text")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }

                    if task.hasChecklist {
                        let done = task.checklist.filter(\.isCompleted).count
                        HStack(spacing: 3) {
                            Image(systemName: "checklist")
                                .font(.system(size: 10))
                            Text("\(done)/\(task.checklist.count)")
                                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        }
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.05))
                        )
                    }

                    ForEach(task.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(pastelTagForeground(tag))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 1.5)
                            .background(
                                Capsule()
                                    .fill(pastelTagBackground(tag))
                            )
                    }

                    Spacer()

                    if let reminder = task.reminderTime, !task.isCompleted {
                        HStack(spacing: 3) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 10))
                            Text(reminderShortLabel(reminder))
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(Color(red: 0.96, green: 0.68, blue: 0.12))
                    }

                    if let deadline = task.deadline, !task.isCompleted {
                        HStack(spacing: 3) {
                            Image(systemName: "flag.fill")
                                .font(.system(size: 10.5))
                            Text(deadlineLabel(deadline))
                                .font(.system(size: 11.5, weight: .medium))
                        }
                        .foregroundStyle(Color(red: 0.92, green: 0.25, blue: 0.42))
                    }

                    if isHovering || isSelected {
                        Button {
                            showWhenPopover = true
                        } label: {
                            Image(systemName: "calendar")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showWhenPopover) {
                            WhenPopoverView(
                                currentSchedule: task.schedule,
                                currentReminder: task.reminderTime,
                                onSelect: { newSchedule in
                                    store.setSchedule(task.id, schedule: newSchedule)
                                },
                                onSetReminder: { newReminder in
                                    store.setReminder(task.id, time: newReminder)
                                }
                            )
                        }
                    }
                }

                if showParentSubtitle, let subtitle = store.parentSubtitle(for: task) {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary.opacity(0.85))
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6.5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(
                    isSelected
                    ? store.selectedTheme.accentColor.opacity(0.13)
                    : (isHovering ? Color.primary.opacity(0.035) : Color.clear)
                )
        )
        .animation(.easeOut(duration: 0.14), value: isHovering)
        .animation(.easeOut(duration: 0.14), value: isSelected)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture(count: 2) {
            store.selectedTaskId = task.id
            store.expandedTaskId = task.id
        }
        .onTapGesture(count: 1) {
            if NSEvent.modifierFlags.contains(.command) {
                store.toggleMultiSelect(task.id)
            } else {
                store.selectedTaskIds.removeAll()
                store.selectedTaskId = task.id
                if store.expandedTaskId != nil && store.expandedTaskId != task.id {
                    store.expandedTaskId = nil
                }
            }
        }
        .onDrag {
            NSItemProvider(object: task.id.uuidString as NSString)
        }
        .onDrop(of: [.text], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            provider.loadObject(ofClass: NSString.self) { item, _ in
                if let str = item as? String, let draggedId = UUID(uuidString: str) {
                    DispatchQueue.main.async {
                        store.reorderTask(draggedId, before: task.id)
                    }
                }
            }
            return true
        }
    }

    // MARK: - Expanded Inline Editor
    private var expandedEditor: some View {
        let binding = Binding<TaskItem>(
            get: { store.tasks.first(where: { $0.id == task.id }) ?? task },
            set: { store.updateTask($0) }
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                checkboxButton
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 6) {
                    TextField("New To-Do", text: binding.title)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14, weight: .medium))
                        .focused($titleFocused)
                        .onAppear {
                            if task.title.isEmpty {
                                titleFocused = true
                            }
                        }

                    TextField("Notes", text: binding.notes, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1...6)

                    // Checklist sub-items
                    if !binding.wrappedValue.checklist.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(binding.checklist) { $subItem in
                                HStack(spacing: 7) {
                                    Button {
                                        subItem.isCompleted.toggle()
                                    } label: {
                                        Image(systemName: subItem.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(subItem.isCompleted ? store.selectedTheme.accentColor : Color.secondary)
                                    }
                                    .buttonStyle(.plain)

                                    TextField("Step", text: $subItem.title)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12.5))
                                        .strikethrough(subItem.isCompleted)
                                        .foregroundStyle(subItem.isCompleted ? .secondary : .primary)

                                    Button {
                                        var updated = binding.wrappedValue
                                        updated.checklist.removeAll { $0.id == subItem.id }
                                        store.updateTask(updated)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 9.5, weight: .semibold))
                                            .foregroundStyle(.tertiary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.top, 4)
                    }

                    // Add checklist step inline (supports rapid multi-item entry & multi-line paste)
                    HStack(spacing: 6) {
                        Button {
                            commitInlineChecklistItem(binding.wrappedValue)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(store.selectedTheme.accentColor)
                        }
                        .buttonStyle(.plain)

                        TextField("Add checklist item (Return for next)...", text: $newChecklistTitle)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .foregroundStyle(.primary)
                            .onSubmit {
                                commitInlineChecklistItem(binding.wrappedValue)
                            }

                        if !newChecklistTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Button("Add") {
                                commitInlineChecklistItem(binding.wrappedValue)
                            }
                            .font(.system(size: 11, weight: .semibold))
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }

                        if hasBulletLines(binding.wrappedValue.notes) {
                            Spacer()
                            Button("Bullets → Checklist") {
                                convertBulletsToChecklist(binding.wrappedValue)
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(store.selectedTheme.accentColor)
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                }
            }

            // Bottom action strip inside expanded card
            HStack(spacing: 8) {
                Button {
                    showWhenPopover = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: scheduleIcon)
                            .foregroundStyle(scheduleColor)
                        Text(scheduleLabel)
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showWhenPopover) {
                    WhenPopoverView(
                        currentSchedule: task.schedule,
                        currentReminder: task.reminderTime,
                        onSelect: { newSchedule in
                            store.setSchedule(task.id, schedule: newSchedule)
                        },
                        onSetReminder: { newReminder in
                            store.setReminder(task.id, time: newReminder)
                        }
                    )
                }

                // Tag picker
                Menu {
                    ForEach(store.availableTags, id: \.self) { tag in
                        Button {
                            var updated = binding.wrappedValue
                            if updated.tags.contains(tag) {
                                updated.tags.removeAll { $0 == tag }
                            } else {
                                updated.tags.append(tag)
                            }
                            store.updateTask(updated)
                        } label: {
                            if binding.wrappedValue.tags.contains(tag) {
                                Label(tag, systemImage: "checkmark")
                            } else {
                                Text(tag)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "tag")
                        Text(task.tags.isEmpty ? "Tags" : task.tags.joined(separator: ", "))
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer()

                // Creative "More" Menu (...)
                Menu {
                    Menu("Add Checklist Preset") {
                        Button("Packing List") {
                            appendPreset(["Passport & ID", "Chargers", "Toiletries", "Clothes"], to: binding.wrappedValue)
                        }
                        Button("Meeting Prep") {
                            appendPreset(["Review agenda", "Prepare slides", "Share pre-read"], to: binding.wrappedValue)
                        }
                        Button("Deep Work Sprint") {
                            appendPreset(["Silence notifications", "25-min focus", "Review output"], to: binding.wrappedValue)
                        }
                    }

                    Button("Convert to Project") {
                        convertToProject(binding.wrappedValue)
                    }

                    Button("Duplicate To-Do") {
                        _ = store.addTask(
                            title: binding.wrappedValue.title + " (Copy)",
                            notes: binding.wrappedValue.notes,
                            schedule: binding.wrappedValue.schedule,
                            tags: binding.wrappedValue.tags,
                            checklist: binding.wrappedValue.checklist,
                            projectId: binding.wrappedValue.projectId,
                            expandAfterAdd: false
                        )
                    }

                    Divider()

                    Button("Delete To-Do", role: .destructive) {
                        store.deleteTask(task.id)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 13.5))
                        .foregroundStyle(.secondary)
                        .padding(4)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button("Done") {
                    store.expandedTaskId = nil
                }
                .font(.system(size: 11.5, weight: .medium))
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
            }
            .padding(.leading, 26)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
                .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .padding(.vertical, 4)
    }

    // MARK: - Helpers
    private var checkboxButton: some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                store.toggleComplete(task.id)
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(
                        task.isCompleted ? Color(red: 0.20, green: 0.52, blue: 0.92) : Color.secondary.opacity(0.45),
                        lineWidth: 1.35
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(task.isCompleted ? Color(red: 0.20, green: 0.52, blue: 0.92) : Color.clear)
                    )
                    .frame(width: 15, height: 15)

                if task.isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func commitInlineChecklistItem(_ current: TaskItem) {
        let trimmed = newChecklistTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var updated = current
        let lines = trimmed
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        for line in lines {
            updated.checklist.append(ChecklistItem(title: line))
        }
        store.updateTask(updated)
        newChecklistTitle = ""
    }

    private func appendPreset(_ items: [String], to current: TaskItem) {
        var updated = current
        for item in items {
            updated.checklist.append(ChecklistItem(title: item))
        }
        store.updateTask(updated)
    }

    private func convertToProject(_ current: TaskItem) {
        let proj = store.addProject(title: current.title.isEmpty ? "New Project" : current.title, areaId: current.areaId)
        for sub in current.checklist {
            store.addTask(title: sub.title, schedule: .anytime, projectId: proj.id, expandAfterAdd: false)
        }
        store.deleteTask(current.id)
    }

    private func pastelTagBackground(_ tag: String) -> Color {
        switch tag.lowercased() {
        case "important", "urgent": return Color(red: 0.98, green: 0.85, blue: 0.87)
        case "errand", "home": return Color(red: 0.83, green: 0.94, blue: 0.86)
        case "office", "work": return Color(red: 0.84, green: 0.91, blue: 0.99)
        case "john", "olivia": return Color(red: 0.92, green: 0.87, blue: 0.98)
        default: return Color.primary.opacity(0.07)
        }
    }

    private func pastelTagForeground(_ tag: String) -> Color {
        switch tag.lowercased() {
        case "important", "urgent": return Color(red: 0.72, green: 0.20, blue: 0.30)
        case "errand", "home": return Color(red: 0.16, green: 0.50, blue: 0.28)
        case "office", "work": return Color(red: 0.14, green: 0.42, blue: 0.76)
        case "john", "olivia": return Color(red: 0.45, green: 0.24, blue: 0.70)
        default: return .secondary
        }
    }

    private func reminderShortLabel(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "h:mm a"
        return fmt.string(from: date)
    }

    private func hasBulletLines(_ text: String) -> Bool {
        text.components(separatedBy: .newlines).contains { line in
            let t = line.trimmingCharacters(in: .whitespaces)
            return t.hasPrefix("- ") || t.hasPrefix("• ") || t.hasPrefix("* ")
        }
    }

    private func convertBulletsToChecklist(_ current: TaskItem) {
        var remainingNotes: [String] = []
        var newItems: [ChecklistItem] = current.checklist
        for line in current.notes.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("• ") || trimmed.hasPrefix("* ") {
                let itemText = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                if !itemText.isEmpty {
                    newItems.append(ChecklistItem(title: itemText))
                }
            } else {
                remainingNotes.append(line)
            }
        }
        var updated = current
        updated.notes = remainingNotes.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        updated.checklist = newItems
        store.updateTask(updated)
    }

    private func deadlineLabel(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            return "today"
        }
        let fmt = DateFormatter()
        fmt.dateFormat = "M/d"
        return fmt.string(from: date)
    }

    private var upcomingBadgeText: String? {
        guard case .upcoming(let date) = task.schedule, !Calendar.current.isDateInToday(date) else {
            return nil
        }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return fmt.string(from: date)
    }

    private var scheduleLabel: String {
        switch task.schedule {
        case .inbox: return "Inbox"
        case .today: return "Today"
        case .evening: return "This Evening"
        case .upcoming(let d):
            let fmt = DateFormatter()
            fmt.dateFormat = "MMM d"
            return fmt.string(from: d)
        case .anytime: return "Anytime"
        case .someday: return "Someday"
        }
    }

    private var scheduleIcon: String {
        switch task.schedule {
        case .inbox: return "tray.fill"
        case .today: return "star.fill"
        case .evening: return "moon.fill"
        case .upcoming: return "calendar"
        case .anytime: return "square.stack.3d.up.fill"
        case .someday: return "archivebox.fill"
        }
    }

    private var scheduleColor: Color {
        switch task.schedule {
        case .inbox: return Color(red: 0.17, green: 0.56, blue: 0.94)
        case .today: return Color(red: 0.98, green: 0.78, blue: 0.18)
        case .evening: return Color(red: 0.45, green: 0.56, blue: 0.95)
        case .upcoming: return Color(red: 0.92, green: 0.28, blue: 0.38)
        case .anytime: return Color(red: 0.15, green: 0.65, blue: 0.58)
        case .someday: return Color(red: 0.72, green: 0.64, blue: 0.42)
        }
    }
}
