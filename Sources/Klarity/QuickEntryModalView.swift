import SwiftUI

struct QuickEntryModalView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var defaultSchedule: TaskSchedule = .today
    var defaultProjectId: UUID? = nil

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var checklist: [ChecklistItem] = []
    @State private var newStepTitle: String = ""
    @State private var focusedStepId: UUID? = nil
    @State private var selectedTags: [String] = []
    @State private var selectedSchedule: TaskSchedule = .today
    @State private var deadline: Date? = nil
    @State private var reminderTime: Date? = nil
    @State private var priority: String? = nil

    // Natural language date input & popovers
    @State private var dateQuery: String = ""
    @State private var isEditingDate: Bool = false
    @State private var showDeadlinePicker: Bool = false
    @State private var showBulkChecklistInput: Bool = false
    @State private var bulkChecklistText: String = ""

    @FocusState private var titleFocused: Bool
    @FocusState private var newStepFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Top Header with X Close Button
            HStack {
                Text("New To-Do")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                // Creative "More" Menu (...)
                Menu {
                    Menu("Checklist Presets") {
                        Button("Packing List") {
                            appendPreset(["Passport & ID", "Chargers & adapters", "Toiletries", "Medications", "Clothes"])
                        }
                        Button("Meeting Prep") {
                            appendPreset(["Review agenda", "Prepare slides", "Share pre-read doc", "Test audio/video"])
                        }
                        Button("Deep Work Session") {
                            appendPreset(["Silence notifications", "Define single goal", "25-min focus sprint", "Log outcome"])
                        }
                        Button("Errands Run") {
                            appendPreset(["Groceries", "Pharmacy pickup", "Post office", "Fuel up"])
                        }
                    }

                    Menu("Priority") {
                        Button("None") { priority = nil }
                        Button("Low") { priority = "Low" }
                        Button("Medium") { priority = "Medium" }
                        Button("High") { priority = "High" }
                        Button("Urgent") { priority = "Urgent" }
                    }

                    Divider()

                    Button("Paste Multiple Steps...") {
                        showBulkChecklistInput.toggle()
                    }

                    if !checklist.isEmpty {
                        Button("Clear Checklist", role: .destructive) {
                            checklist.removeAll()
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 14))
                        Text("More")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
                .help("Cancel (Esc)")
            }

            Divider().opacity(0.4)

            // Title & Notes Row
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(Color.secondary.opacity(0.4), lineWidth: 1.5)
                    .frame(width: 17, height: 17)
                    .padding(.top, 3)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        TextField("What needs to be done?", text: $title)
                            .textFieldStyle(.plain)
                            .font(.system(size: 16, weight: .medium))
                            .focused($titleFocused)

                        if let priority {
                            Text(priority)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(priorityColor(priority))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(priorityColor(priority).opacity(0.14))
                                )
                        }
                    }

                    TextField("Notes (supports *italic* and - bullet lists)", text: $notes, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5))
                        .foregroundStyle(.primary.opacity(0.85))
                        .lineLimit(2...5)
                }
            }

            // Interactive Multi-Item Checklist
            VStack(alignment: .leading, spacing: 6) {
                if !checklist.isEmpty {
                    HStack {
                        let doneCount = checklist.filter(\.isCompleted).count
                        Text("CHECKLIST (\(doneCount)/\(checklist.count))")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.leading, 29)

                    VStack(spacing: 0) {
                        ForEach($checklist) { $item in
                            Divider().opacity(0.35)
                            HStack(spacing: 10) {
                                Button {
                                    item.isCompleted.toggle()
                                } label: {
                                    if item.isCompleted {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 13.5))
                                            .foregroundStyle(store.selectedTheme.accentColor)
                                    } else {
                                        Circle()
                                            .stroke(store.selectedTheme.accentColor, lineWidth: 1.5)
                                            .frame(width: 13, height: 13)
                                    }
                                }
                                .buttonStyle(.plain)

                                TextField("Checklist item", text: $item.title)
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
                                    .strikethrough(item.isCompleted)
                                    .onSubmit {
                                        addNewChecklistStep()
                                    }

                                Button {
                                    checklist.removeAll { $0.id == item.id }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(.tertiary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 6)
                        }
                        Divider().opacity(0.35)
                    }
                    .padding(.leading, 29)
                }

                // Rapid Add Checklist Step Row (press Enter or click + to add as many as you want!)
                HStack(spacing: 8) {
                    Button {
                        addNewChecklistStep()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 13.5))
                            .foregroundStyle(store.selectedTheme.accentColor)
                    }
                    .buttonStyle(.plain)

                    TextField("Add checklist step (press Return to add more)...", text: $newStepTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.primary)
                        .focused($newStepFocused)
                        .onSubmit {
                            addNewChecklistStep()
                        }

                    if !newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Add") {
                            addNewChecklistStep()
                        }
                        .font(.system(size: 11.5, weight: .semibold))
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Button {
                        showBulkChecklistInput.toggle()
                    } label: {
                        Text("+ Bulk")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Paste or type multiple lines at once")
                }
                .padding(.leading, 29)

                if showBulkChecklistInput {
                    VStack(alignment: .leading, spacing: 6) {
                        TextEditor(text: $bulkChecklistText)
                            .font(.system(size: 12.5))
                            .frame(height: 70)
                            .padding(6)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(store.selectedTheme.cardBackground)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                            )

                        HStack {
                            Text("One item per line")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Cancel") {
                                showBulkChecklistInput = false
                            }
                            .controlSize(.small)
                            Button("Add All Lines") {
                                let lines = bulkChecklistText
                                    .components(separatedBy: .newlines)
                                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                                    .filter { !$0.isEmpty }
                                for line in lines {
                                    checklist.append(ChecklistItem(title: line))
                                }
                                bulkChecklistText = ""
                                showBulkChecklistInput = false
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                    }
                    .padding(.leading, 29)
                    .padding(.top, 4)
                }
            }

            Divider().opacity(0.4)

            // Bottom Bar: Tags + Date Autocomplete + Deadline Flag + Cancel/Save
            HStack(spacing: 8) {
                ForEach(selectedTags, id: \.self) { tag in
                    Button {
                        selectedTags.removeAll { $0 == tag }
                    } label: {
                        Text(tag)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color(red: 0.14, green: 0.45, blue: 0.25))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule()
                                    .fill(Color(red: 0.80, green: 0.93, blue: 0.84))
                            )
                    }
                    .buttonStyle(.plain)
                }

                Menu {
                    ForEach(store.availableTags, id: \.self) { tag in
                        Button {
                            if selectedTags.contains(tag) {
                                selectedTags.removeAll { $0 == tag }
                            } else {
                                selectedTags.append(tag)
                            }
                        } label: {
                            if selectedTags.contains(tag) {
                                Label(tag, systemImage: "checkmark")
                            } else {
                                Text(tag)
                            }
                        }
                    }
                } label: {
                    Image(systemName: "tag")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .padding(6)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer()

                // Natural-Language Date Input Pill
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.system(size: 12))
                        .foregroundStyle(scheduleColor)

                    Text(scheduleLabel)
                        .font(.system(size: 12.5, weight: .medium))

                    if selectedSchedule != .inbox {
                        Button {
                            selectedSchedule = .inbox
                            dateQuery = ""
                            isEditingDate = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(Color.primary.opacity(0.18), lineWidth: 1)
                )
                .onTapGesture {
                    isEditingDate = true
                }
                .popover(isPresented: $isEditingDate, arrowEdge: .bottom) {
                    dateAutocompletePopover
                }

                // Deadline Flag
                Button {
                    showDeadlinePicker.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: deadline == nil ? "flag" : "flag.fill")
                            .font(.system(size: 12.5))
                            .foregroundStyle(deadline == nil ? Color.secondary : Color(red: 0.92, green: 0.25, blue: 0.42))
                        if let deadline {
                            Text(shortDate(deadline))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(Color(red: 0.92, green: 0.25, blue: 0.42))
                        }
                    }
                    .padding(6)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showDeadlinePicker) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Deadline")
                            .font(.headline)
                        DatePicker(
                            "",
                            selection: Binding(
                                get: { deadline ?? Date() },
                                set: { deadline = $0 }
                            ),
                            displayedComponents: .date
                        )
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        HStack {
                            if deadline != nil {
                                Button("Clear") {
                                    deadline = nil
                                    showDeadlinePicker = false
                                }
                            }
                            Spacer()
                            Button("Set") {
                                if deadline == nil { deadline = Date() }
                                showDeadlinePicker = false
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(14)
                    .frame(width: 270)
                }

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Button("Save") {
                    saveAndClose()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.top, 4)
        }
        .padding(20)
        .frame(width: 560)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
        .onAppear {
            selectedSchedule = defaultSchedule
            titleFocused = true
        }
    }

    private func addNewChecklistStep() {
        let trimmed = newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            newStepFocused = true
            return
        }
        // Support pasting multi-line text directly into the step field
        let lines = trimmed
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        for line in lines {
            checklist.append(ChecklistItem(title: line))
        }
        newStepTitle = ""
        newStepFocused = true
    }

    private func appendPreset(_ items: [String]) {
        for item in items {
            checklist.append(ChecklistItem(title: item))
        }
    }

    private func priorityColor(_ p: String) -> Color {
        switch p {
        case "Urgent": return Color(red: 0.92, green: 0.25, blue: 0.35)
        case "High": return Color(red: 0.95, green: 0.55, blue: 0.15)
        case "Medium": return Color(red: 0.20, green: 0.55, blue: 0.92)
        default: return .secondary
        }
    }

    // MARK: - Theme-Aware Date Autocomplete Popover
    private var dateAutocompletePopover: some View {
        let suggestions = dateSuggestions(for: dateQuery)
        return VStack(alignment: .leading, spacing: 4) {
            TextField("Type day (e.g. Mon, Today, Someday)", text: $dateQuery)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12))
                .padding(.bottom, 4)

            ForEach(Array(suggestions.enumerated()), id: \.offset) { idx, item in
                Button {
                    selectedSchedule = item.schedule
                    isEditingDate = false
                } label: {
                    HStack {
                        Image(systemName: item.icon)
                            .font(.system(size: 12))
                            .foregroundStyle(idx == 0 ? .white : item.color)
                        Text(item.label)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(idx == 0 ? .white : .primary)
                        Spacer()
                        Text(item.relative)
                            .font(.system(size: 12))
                            .foregroundStyle(idx == 0 ? Color.white.opacity(0.85) : .secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(idx == 0 ? store.selectedTheme.accentColor : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(width: 260)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }

    private struct DateSuggestion {
        let label: String
        let relative: String
        let schedule: TaskSchedule
        let icon: String
        let color: Color
    }

    private func dateSuggestions(for query: String) -> [DateSuggestion] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let weekdayMap: [(String, Int)] = [
            ("sun", 1), ("mon", 2), ("tue", 3), ("wed", 4), ("thu", 5), ("fri", 6), ("sat", 7)
        ]

        if let match = weekdayMap.first(where: { q.hasPrefix($0.0) }) {
            let fmt = DateFormatter()
            fmt.dateFormat = "EEE, MMM d"
            var results: [DateSuggestion] = []
            var next = cal.nextDate(after: today, matching: DateComponents(weekday: match.1), matchingPolicy: .nextTime) ?? today
            for _ in 0..<3 {
                let days = cal.dateComponents([.day], from: today, to: next).day ?? 0
                results.append(DateSuggestion(
                    label: fmt.string(from: next),
                    relative: "in \(days) days",
                    schedule: .upcoming(next),
                    icon: "calendar",
                    color: Color(red: 0.92, green: 0.28, blue: 0.38)
                ))
                next = cal.date(byAdding: .day, value: 7, to: next) ?? next
            }
            return results
        }

        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? today
        let nextWeek = cal.date(byAdding: .day, value: 7, to: today) ?? today
        let fmt = DateFormatter()
        fmt.dateFormat = "EEE, MMM d"

        let defaults = [
            DateSuggestion(label: "Today", relative: "now", schedule: .today, icon: "star.fill", color: Color(red: 0.98, green: 0.78, blue: 0.18)),
            DateSuggestion(label: "This Evening", relative: "tonight", schedule: .evening, icon: "moon.fill", color: Color(red: 0.45, green: 0.56, blue: 0.95)),
            DateSuggestion(label: fmt.string(from: tomorrow), relative: "tomorrow", schedule: .upcoming(tomorrow), icon: "calendar", color: Color(red: 0.92, green: 0.28, blue: 0.38)),
            DateSuggestion(label: fmt.string(from: nextWeek), relative: "in 7 days", schedule: .upcoming(nextWeek), icon: "calendar", color: Color(red: 0.92, green: 0.28, blue: 0.38)),
            DateSuggestion(label: "Someday", relative: "later", schedule: .someday, icon: "archivebox.fill", color: Color(red: 0.72, green: 0.64, blue: 0.42))
        ]
        if q.isEmpty { return defaults }
        let filtered = defaults.filter { $0.label.lowercased().contains(q) }
        return filtered.isEmpty ? defaults : filtered
    }

    private func saveAndClose() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Also include any pending text in newStepTitle so nothing is lost
        var finalChecklist = checklist
        let pendingStep = newStepTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !pendingStep.isEmpty {
            finalChecklist.append(ChecklistItem(title: pendingStep))
        }

        var finalTags = selectedTags
        if let priority, !finalTags.contains(priority) {
            finalTags.append(priority)
        }

        store.addTask(
            title: trimmed,
            notes: notes,
            schedule: selectedSchedule,
            deadline: deadline,
            reminderTime: reminderTime,
            tags: finalTags,
            checklist: finalChecklist,
            projectId: defaultProjectId,
            expandAfterAdd: false
        )
        dismiss()
    }

    private var scheduleLabel: String {
        switch selectedSchedule {
        case .inbox: return "When"
        case .today: return "Today"
        case .evening: return "Evening"
        case .upcoming(let d): return shortDate(d)
        case .anytime: return "Anytime"
        case .someday: return "Someday"
        }
    }

    private var scheduleColor: Color {
        switch selectedSchedule {
        case .today: return Color(red: 0.98, green: 0.78, blue: 0.18)
        case .evening: return Color(red: 0.45, green: 0.56, blue: 0.95)
        case .upcoming: return Color(red: 0.92, green: 0.28, blue: 0.38)
        case .someday: return Color(red: 0.72, green: 0.64, blue: 0.42)
        default: return .secondary
        }
    }

    private func shortDate(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEE, MMM d"
        return fmt.string(from: date)
    }
}
