import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class TaskStore {
    var areas: [AreaItem] = []
    var projects: [ProjectItem] = []
    var tasks: [TaskItem] = []
    var events: [CalendarEvent] = []
    var tagDefinitions: [TagDefinition] = [
        TagDefinition(name: "Important", shortcut: "i"),
        TagDefinition(name: "Errand", shortcut: "e"),
        TagDefinition(name: "Home", shortcut: "h"),
        TagDefinition(name: "Office", shortcut: "o"),
        TagDefinition(name: "John", shortcut: "j"),
        TagDefinition(name: "Olivia", shortcut: "l")
    ]

    var availableTags: [String] {
        tagDefinitions.map(\.name)
    }

    var selectedTheme: AppTheme = .classicLight {
        didSet { save() }
    }
    var showCalendarEvents: Bool = true {
        didSet { save() }
    }
    var showCompletedInLists: Bool = true {
        didSet { save() }
    }
    var desktopWidgets: [DesktopWidgetConfig] = [] {
        didSet { save() }
    }

    var selection: SidebarSelection? = .today
    var selectedTaskId: UUID? = nil
    var selectedTaskIds: Set<UUID> = []
    var expandedTaskId: UUID? = nil
    var activeTagFilter: String? = nil
    var isSlimMode: Bool = false

    // Modals
    var isSearchPresented: Bool = false
    var isQuickEntryPresented: Bool = false
    var isTagsManagerPresented: Bool = false
    var isSettingsPresented: Bool = false
    var isWidgetCreatorPresented: Bool = false
    var isQuickMovePresented: Bool = false

    private let sqlite = SQLiteStore()
    private let legacyJSONURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Klarity", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.legacyJSONURL = dir.appendingPathComponent("data.json")
        load()
    }

    // MARK: - Persistence (SQLite + Legacy JSON Migration)
    func load() {
        if let payload = sqlite.load() {
            apply(payload: payload)
        } else if let data = try? Data(contentsOf: legacyJSONURL),
                  let payload = try? JSONDecoder().decode(AppDataPayload.self, from: data) {
            apply(payload: payload)
            save()
        } else {
            seedSampleData()
            save()
        }
    }

    private func apply(payload: AppDataPayload) {
        self.areas = payload.areas
        self.projects = payload.projects
        self.tasks = payload.tasks
        self.events = payload.events
        if let defs = payload.tagDefinitions {
            self.tagDefinitions = defs
        } else {
            self.tagDefinitions = payload.availableTags.map { TagDefinition(name: $0) }
        }
        if let theme = payload.selectedTheme {
            self.selectedTheme = theme
        }
        if let showCal = payload.showCalendarEvents {
            self.showCalendarEvents = showCal
        }
        if let showDone = payload.showCompletedInLists {
            self.showCompletedInLists = showDone
        }
        if let widgets = payload.desktopWidgets {
            self.desktopWidgets = widgets
        }
    }

    func save() {
        let payload = AppDataPayload(
            areas: areas,
            projects: projects,
            tasks: tasks,
            events: events,
            availableTags: availableTags,
            tagDefinitions: tagDefinitions,
            selectedTheme: selectedTheme,
            showCalendarEvents: showCalendarEvents,
            showCompletedInLists: showCompletedInLists,
            desktopWidgets: desktopWidgets
        )
        sqlite.save(payload: payload)
    }

    func resetToSampleData() {
        seedSampleData()
        save()
    }

    // MARK: - Computed Counts & Queries
    var inboxCount: Int {
        tasks.filter { !$0.isCompleted && $0.schedule == .inbox && $0.projectId == nil && $0.areaId == nil }.count
    }

    var todayMainCount: Int {
        tasks.filter { task in
            guard !task.isCompleted else { return false }
            switch task.schedule {
            case .today: return true
            case .upcoming(let d): return Calendar.current.isDateInToday(d)
            default: return false
            }
        }.count
    }

    var eveningCount: Int {
        tasks.filter { !$0.isCompleted && $0.schedule == .evening }.count
    }

    var todayTotalCount: Int {
        todayMainCount + eveningCount
    }

    func events(forDayOffset offset: Int) -> [CalendarEvent] {
        events.filter { $0.dayOffset == offset }
    }

    func projectProgress(_ project: ProjectItem) -> Double {
        let projectTasks = tasks.filter { $0.projectId == project.id }
        guard !projectTasks.isEmpty else { return 0.0 }
        let completed = projectTasks.filter { $0.isCompleted }.count
        return Double(completed) / Double(projectTasks.count)
    }

    func projects(in area: AreaItem) -> [ProjectItem] {
        projects
            .filter { $0.areaId == area.id && !$0.isCompleted }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    var standaloneProjects: [ProjectItem] {
        projects
            .filter { $0.areaId == nil && !$0.isCompleted }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    func project(for id: UUID?) -> ProjectItem? {
        guard let id else { return nil }
        return projects.first { $0.id == id }
    }

    func area(for id: UUID?) -> AreaItem? {
        guard let id else { return nil }
        return areas.first { $0.id == id }
    }

    func parentSubtitle(for task: TaskItem) -> String? {
        if let proj = project(for: task.projectId) {
            return proj.title
        }
        if let area = area(for: task.areaId) {
            return area.title
        }
        return nil
    }

    func filteredTasks(for selection: SidebarSelection) -> [TaskItem] {
        let base: [TaskItem]
        switch selection {
        case .inbox:
            base = tasks.filter { !$0.isCompleted && $0.schedule == .inbox && $0.projectId == nil && $0.areaId == nil }
        case .today:
            base = tasks.filter { !$0.isCompleted && $0.schedule.isTodayOrEvening }
        case .upcoming:
            base = tasks.filter {
                if $0.isCompleted { return false }
                if case .upcoming(let date) = $0.schedule {
                    return !Calendar.current.isDateInToday(date)
                }
                return false
            }
        case .calendar:
            base = tasks.filter { !$0.isCompleted }
        case .anytime:
            base = tasks.filter { !$0.isCompleted && $0.schedule == .anytime }
        case .someday:
            base = tasks.filter { !$0.isCompleted && $0.schedule == .someday }
        case .logbook:
            base = tasks.filter { $0.isCompleted }
                .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
        case .area(let areaId):
            let areaProjectIds = Set(projects.filter { $0.areaId == areaId }.map(\.id))
            base = tasks.filter { !$0.isCompleted && ($0.areaId == areaId || ($0.projectId.map { areaProjectIds.contains($0) } ?? false)) }
        case .project(let projectId):
            base = tasks.filter { !$0.isCompleted && $0.projectId == projectId }
        case .tag(let tagName):
            base = tasks.filter { !$0.isCompleted && $0.tags.contains(tagName) }
        }

        let tagFiltered: [TaskItem]
        if let tag = activeTagFilter {
            tagFiltered = base.filter { $0.tags.contains(tag) }
        } else {
            tagFiltered = base
        }

        if selection == .logbook {
            return tagFiltered
        }
        return tagFiltered.sorted { $0.sortOrder < $1.sortOrder }
    }

    func completedTasks(for selection: SidebarSelection) -> [TaskItem] {
        let base: [TaskItem]
        switch selection {
        case .inbox:
            base = tasks.filter { $0.isCompleted && $0.schedule == .inbox && $0.projectId == nil && $0.areaId == nil }
        case .today:
            base = tasks.filter { $0.isCompleted && $0.schedule.isTodayOrEvening }
        case .upcoming:
            base = tasks.filter {
                guard $0.isCompleted else { return false }
                if case .upcoming(let date) = $0.schedule {
                    return !Calendar.current.isDateInToday(date)
                }
                return false
            }
        case .anytime:
            base = tasks.filter { $0.isCompleted && $0.schedule == .anytime }
        case .someday:
            base = tasks.filter { $0.isCompleted && $0.schedule == .someday }
        case .area(let areaId):
            let areaProjectIds = Set(projects.filter { $0.areaId == areaId }.map(\.id))
            base = tasks.filter { $0.isCompleted && ($0.areaId == areaId || ($0.projectId.map { areaProjectIds.contains($0) } ?? false)) }
        case .project(let projectId):
            base = tasks.filter { $0.isCompleted && $0.projectId == projectId }
        case .tag(let tagName):
            base = tasks.filter { $0.isCompleted && $0.tags.contains(tagName) }
        case .logbook, .calendar:
            base = []
        }
        return base.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    // MARK: - Mutations
    func toggleComplete(_ taskId: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        if expandedTaskId == taskId && tasks[idx].isCompleted {
            expandedTaskId = nil
        }
        save()
    }

    @discardableResult
    func addTask(
        title: String = "",
        notes: String = "",
        schedule: TaskSchedule? = nil,
        deadline: Date? = nil,
        reminderTime: Date? = nil,
        tags: [String] = [],
        checklist: [ChecklistItem] = [],
        projectId: UUID? = nil,
        areaId: UUID? = nil,
        headingId: UUID? = nil,
        expandAfterAdd: Bool = true
    ) -> TaskItem {
        let resolvedSchedule: TaskSchedule
        if let schedule {
            resolvedSchedule = schedule
        } else {
            switch selection {
            case .today: resolvedSchedule = .today
            case .anytime: resolvedSchedule = .anytime
            case .someday: resolvedSchedule = .someday
            case .upcoming:
                let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                resolvedSchedule = .upcoming(tomorrow)
            case .project, .area: resolvedSchedule = .anytime
            default: resolvedSchedule = .inbox
            }
        }

        let resolvedProjectId: UUID?
        let resolvedAreaId: UUID?
        if let projectId {
            resolvedProjectId = projectId
            resolvedAreaId = project(for: projectId)?.areaId
        } else if let areaId {
            resolvedProjectId = nil
            resolvedAreaId = areaId
        } else if case .project(let pid) = selection {
            resolvedProjectId = pid
            resolvedAreaId = project(for: pid)?.areaId
        } else if case .area(let aid) = selection {
            resolvedProjectId = nil
            resolvedAreaId = aid
        } else {
            resolvedProjectId = nil
            resolvedAreaId = nil
        }

        let nextOrder = (tasks.map(\.sortOrder).max() ?? 0) + 1
        let item = TaskItem(
            title: title,
            notes: notes,
            schedule: resolvedSchedule,
            deadline: deadline,
            reminderTime: reminderTime,
            tags: tags,
            checklist: checklist,
            projectId: resolvedProjectId,
            areaId: resolvedAreaId,
            headingId: headingId,
            sortOrder: nextOrder
        )
        tasks.append(item)
        if reminderTime != nil {
            NotificationHelper.scheduleReminder(for: item)
        }
        selectedTaskId = item.id
        if expandAfterAdd {
            expandedTaskId = item.id
        }
        save()
        return item
    }

    func updateTask(_ updated: TaskItem) {
        guard let idx = tasks.firstIndex(where: { $0.id == updated.id }) else { return }
        tasks[idx] = updated
        save()
    }

    func deleteTask(_ taskId: UUID) {
        tasks.removeAll { $0.id == taskId }
        if selectedTaskId == taskId { selectedTaskId = nil }
        if expandedTaskId == taskId { expandedTaskId = nil }
        save()
    }

    func setSchedule(_ taskId: UUID, schedule: TaskSchedule) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].schedule = schedule
        save()
    }

    func setDeadline(_ taskId: UUID, deadline: Date?) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].deadline = deadline
        save()
    }

    func setReminder(_ taskId: UUID, time: Date?) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].reminderTime = time
        NotificationHelper.scheduleReminder(for: tasks[idx])
        save()
    }

    // MARK: - Multi-Select & Batch Operations
    var activeBatchIds: Set<UUID> {
        if !selectedTaskIds.isEmpty { return selectedTaskIds }
        if let single = selectedTaskId { return [single] }
        return []
    }

    func toggleMultiSelect(_ taskId: UUID) {
        if selectedTaskIds.isEmpty, let current = selectedTaskId, current != taskId {
            selectedTaskIds.insert(current)
        }
        if selectedTaskIds.contains(taskId) {
            selectedTaskIds.remove(taskId)
        } else {
            selectedTaskIds.insert(taskId)
        }
        selectedTaskId = taskId
    }

    func clearSelection() {
        selectedTaskIds.removeAll()
        selectedTaskId = nil
    }

    func batchComplete() {
        let ids = activeBatchIds
        for idx in tasks.indices where ids.contains(tasks[idx].id) {
            tasks[idx].isCompleted = true
            tasks[idx].completedAt = Date()
            NotificationHelper.cancelReminder(for: tasks[idx].id)
        }
        selectedTaskIds.removeAll()
        save()
    }

    func batchSchedule(_ schedule: TaskSchedule) {
        let ids = activeBatchIds
        for idx in tasks.indices where ids.contains(tasks[idx].id) {
            tasks[idx].schedule = schedule
        }
        save()
    }

    func batchMove(toProject projectId: UUID?, areaId: UUID? = nil) {
        let ids = activeBatchIds
        for id in ids {
            moveTask(id, toProject: projectId, areaId: areaId)
        }
        selectedTaskIds.removeAll()
    }

    func batchDelete() {
        let ids = activeBatchIds
        for id in ids { NotificationHelper.cancelReminder(for: id) }
        tasks.removeAll { ids.contains($0.id) }
        selectedTaskIds.removeAll()
        selectedTaskId = nil
        expandedTaskId = nil
        save()
    }

    // MARK: - Drag & Drop Reorder / Move
    func moveTaskToHeading(_ taskId: UUID, projectId: UUID, headingId: UUID?) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].projectId = projectId
        tasks[idx].areaId = project(for: projectId)?.areaId
        tasks[idx].headingId = headingId
        if tasks[idx].schedule == .inbox {
            tasks[idx].schedule = .anytime
        }
        save()
    }

    func reorderTask(_ taskId: UUID, before targetId: UUID) {
        guard taskId != targetId,
              let srcIdx = tasks.firstIndex(where: { $0.id == taskId }),
              let dstIdx = tasks.firstIndex(where: { $0.id == targetId }) else { return }
        let moved = tasks.remove(at: srcIdx)
        let insertIdx = srcIdx < dstIdx ? dstIdx - 1 : dstIdx
        tasks.insert(moved, at: max(0, min(insertIdx, tasks.count)))
        for i in tasks.indices {
            tasks[i].sortOrder = i + 1
        }
        save()
    }

    func archiveHeading(from projectId: UUID, headingId: UUID) {
        guard let idx = projects.firstIndex(where: { $0.id == projectId }),
              let hIdx = projects[idx].headings.firstIndex(where: { $0.id == headingId }) else { return }
        projects[idx].headings[hIdx].isArchived = true
        for tIdx in tasks.indices where tasks[tIdx].headingId == headingId && !tasks[tIdx].isCompleted {
            tasks[tIdx].isCompleted = true
            tasks[tIdx].completedAt = Date()
        }
        save()
    }

    func moveTask(_ taskId: UUID, toProject projectId: UUID?, areaId: UUID? = nil) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskId }) else { return }
        tasks[idx].projectId = projectId
        tasks[idx].headingId = nil
        if let projectId {
            tasks[idx].areaId = project(for: projectId)?.areaId
            if tasks[idx].schedule == .inbox {
                tasks[idx].schedule = .anytime
            }
        } else {
            tasks[idx].areaId = areaId
            if areaId != nil && tasks[idx].schedule == .inbox {
                tasks[idx].schedule = .anytime
            }
        }
        save()
    }

    // MARK: - Tag Management
    func addTag(name: String, shortcut: String? = nil) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !tagDefinitions.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) else { return }
        tagDefinitions.append(TagDefinition(name: trimmed, shortcut: shortcut))
        save()
    }

    func deleteTag(_ tagId: UUID) {
        guard let tag = tagDefinitions.first(where: { $0.id == tagId }) else { return }
        tagDefinitions.removeAll { $0.id == tagId }
        for idx in tasks.indices {
            tasks[idx].tags.removeAll { $0 == tag.name }
        }
        if activeTagFilter == tag.name {
            activeTagFilter = nil
        }
        if case .tag(let current) = selection, current == tag.name {
            selection = .today
        }
        save()
    }

    func addProject(title: String, areaId: UUID? = nil) -> ProjectItem {
        let nextOrder = (projects.map(\.sortOrder).max() ?? 0) + 1
        let proj = ProjectItem(title: title, areaId: areaId, sortOrder: nextOrder)
        projects.append(proj)
        selection = .project(proj.id)
        save()
        return proj
    }

    func updateProject(_ updated: ProjectItem) {
        guard let idx = projects.firstIndex(where: { $0.id == updated.id }) else { return }
        projects[idx] = updated
        save()
    }

    func addHeading(to projectId: UUID, title: String) {
        guard let idx = projects.firstIndex(where: { $0.id == projectId }) else { return }
        let nextOrder = (projects[idx].headings.map(\.sortOrder).max() ?? 0) + 1
        projects[idx].headings.append(ProjectHeading(title: title, sortOrder: nextOrder))
        save()
    }

    func deleteHeading(from projectId: UUID, headingId: UUID) {
        guard let idx = projects.firstIndex(where: { $0.id == projectId }) else { return }
        projects[idx].headings.removeAll { $0.id == headingId }
        for tIdx in tasks.indices where tasks[tIdx].headingId == headingId {
            tasks[tIdx].headingId = nil
        }
        save()
    }

    func addArea(title: String) -> AreaItem {
        let nextOrder = (areas.map(\.sortOrder).max() ?? 0) + 1
        let area = AreaItem(title: title, sortOrder: nextOrder)
        areas.append(area)
        selection = .area(area.id)
        save()
        return area
    }

    func deleteProject(_ projectId: UUID) {
        projects.removeAll { $0.id == projectId }
        tasks.removeAll { $0.projectId == projectId }
        if selection == .project(projectId) {
            selection = .today
        }
        save()
    }

    func clearCompleted() {
        tasks.removeAll { $0.isCompleted }
        save()
    }

    // MARK: - Calendar Events
    func addCalendarEvent(
        title: String,
        dayOffset: Int,
        startHour: Double,
        durationHours: Double,
        isWork: Bool,
        colorHex: String
    ) {
        let wholeHour = Int(startHour)
        let mins = Int((startHour - Double(wholeHour)) * 60)
        let ampm = wholeHour >= 12 ? "PM" : "AM"
        let displayH = wholeHour == 0 ? 12 : (wholeHour > 12 ? wholeHour - 12 : wholeHour)
        let label = String(format: "%d:%02d %@", displayH, mins, ampm)
        let ev = CalendarEvent(
            title: title,
            timeLabel: label,
            colorHex: colorHex,
            dayOffset: dayOffset,
            startHour: startHour,
            durationHours: durationHours,
            isWork: isWork
        )
        events.append(ev)
        save()
    }

    func deleteEvent(_ id: UUID) {
        events.removeAll { $0.id == id }
        save()
    }

    // MARK: - Desktop Widgets
    func createDesktopWidget(kind: WidgetKind, size: WidgetSizePreset, projectId: UUID? = nil, alwaysOnTop: Bool = false) -> DesktopWidgetConfig {
        let config = DesktopWidgetConfig(kind: kind, size: size, projectId: projectId, alwaysOnTop: alwaysOnTop)
        desktopWidgets.append(config)
        return config
    }

    func removeDesktopWidget(_ id: UUID) {
        desktopWidgets.removeAll { $0.id == id }
    }

    // MARK: - Sample Data
    private func seedSampleData() {
        let familyId = UUID()
        let workId = UUID()
        let hobbiesId = UUID()

        self.areas = [
            AreaItem(id: familyId, title: "Family", sortOrder: 0),
            AreaItem(id: workId, title: "Work", sortOrder: 1),
            AreaItem(id: hobbiesId, title: "Hobbies", sortOrder: 2)
        ]

        let romeId = UUID()
        let bikeId = UUID()
        let partyId = UUID()
        let presentationId = UUID()
        let onboardId = UUID()
        let guideId = UUID()
        let shirtsId = UUID()
        let italianId = UUID()
        let marathonId = UUID()

        let slidesHeadingId = UUID()
        let prepHeadingId = UUID()

        self.projects = [
            ProjectItem(id: romeId, title: "Vacation in Rome", notes: "Research flights, boutique hotels near Trastevere, and museum passes.", areaId: familyId, sortOrder: 0),
            ProjectItem(id: bikeId, title: "Buy a New Bike", areaId: familyId, sortOrder: 1),
            ProjectItem(id: partyId, title: "Throw Party for Eve", areaId: familyId, sortOrder: 2),

            ProjectItem(
                id: presentationId,
                title: "Prepare Presentation",
                notes: "Keep both the talk and slides simple: what are the most important facts that everyone should take away?",
                areaId: workId,
                headings: [
                    ProjectHeading(id: slidesHeadingId, title: "Slides and notes", sortOrder: 0),
                    ProjectHeading(id: prepHeadingId, title: "Preparation", sortOrder: 1)
                ],
                tags: ["Important", "John"],
                sortOrder: 3
            ),
            ProjectItem(id: onboardId, title: "Onboard Julia", areaId: workId, sortOrder: 4),
            ProjectItem(id: guideId, title: "Write User Guide", areaId: workId, sortOrder: 5),
            ProjectItem(id: shirtsId, title: "Order Team T-Shirts", areaId: workId, sortOrder: 6),

            ProjectItem(id: italianId, title: "Learn Basic Italian", areaId: hobbiesId, sortOrder: 7),
            ProjectItem(id: marathonId, title: "Run a Marathon", areaId: hobbiesId, sortOrder: 8)
        ]

        let cal = Calendar.current
        let today = Date()
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? today
        let inTwoDays = cal.date(byAdding: .day, value: 2, to: today) ?? today
        let inThreeDays = cal.date(byAdding: .day, value: 3, to: today) ?? today

        self.tasks = [
            // Inbox (2)
            TaskItem(title: "Review quarterly reading list", schedule: .inbox, sortOrder: 1),
            TaskItem(title: "Renew passport before summer", notes: "Check expiration date and photo requirements.", schedule: .inbox, sortOrder: 2),

            // Today Main (5)
            TaskItem(title: "Borrow Emma's travel guide", schedule: .today, projectId: romeId, areaId: familyId, sortOrder: 3),
            TaskItem(title: "Finish expense report", schedule: .today, deadline: today, areaId: workId, sortOrder: 4),
            TaskItem(title: "Confirm conference call for Friday", schedule: .today, areaId: workId, sortOrder: 5),
            TaskItem(title: "Organize team lunch", schedule: .today, projectId: onboardId, areaId: workId, sortOrder: 6),
            TaskItem(title: "Review milestones from last quarter", schedule: .today, projectId: presentationId, areaId: workId, headingId: slidesHeadingId, sortOrder: 7),

            // This Evening (3)
            TaskItem(title: "Make dinner reservation", schedule: .evening, projectId: partyId, areaId: familyId, sortOrder: 8),
            TaskItem(
                title: "Pack bag for Olivia's field trip",
                schedule: .evening,
                checklist: [
                    ChecklistItem(title: "Water bottle", isCompleted: true),
                    ChecklistItem(title: "Rain jacket", isCompleted: false),
                    ChecklistItem(title: "Packed lunch", isCompleted: false)
                ],
                areaId: familyId,
                sortOrder: 9
            ),
            TaskItem(title: "Read article about nutrition", notes: "Saved link in Safari reading list.", schedule: .evening, projectId: marathonId, areaId: hobbiesId, sortOrder: 10),

            // Prepare Presentation tasks
            TaskItem(title: "Revise introduction", notes: "Focus on Q4 growth highlights.", schedule: .anytime, projectId: presentationId, areaId: workId, headingId: slidesHeadingId, sortOrder: 11),
            TaskItem(title: "Collect sales statistics", schedule: .anytime, projectId: presentationId, areaId: workId, headingId: slidesHeadingId, sortOrder: 12),
            TaskItem(title: "Print handouts for attendees", schedule: .upcoming(inThreeDays), deadline: inThreeDays, projectId: presentationId, areaId: workId, headingId: slidesHeadingId, sortOrder: 13),

            TaskItem(title: "Ask John to proof-read the slides", schedule: .anytime, tags: ["John"], projectId: presentationId, areaId: workId, headingId: prepHeadingId, sortOrder: 14),
            TaskItem(title: "Backup presentation to shared drive", schedule: .anytime, projectId: presentationId, areaId: workId, headingId: prepHeadingId, sortOrder: 15),
            TaskItem(title: "Time a full rehearsal", schedule: .anytime, tags: ["Important"], projectId: presentationId, areaId: workId, headingId: prepHeadingId, sortOrder: 16),
            TaskItem(title: "Add contact details to last slide", schedule: .anytime, projectId: presentationId, areaId: workId, headingId: prepHeadingId, sortOrder: 17),
            TaskItem(title: "Confirm presentation time", schedule: .anytime, projectId: presentationId, areaId: workId, headingId: prepHeadingId, sortOrder: 18),

            // Completed items in Presentation
            TaskItem(title: "Draft slide outline", isCompleted: true, completedAt: cal.date(byAdding: .day, value: -1, to: today), schedule: .anytime, projectId: presentationId, areaId: workId, headingId: slidesHeadingId, sortOrder: 19),
            TaskItem(title: "Gather customer quotes", isCompleted: true, completedAt: cal.date(byAdding: .day, value: -2, to: today), schedule: .anytime, projectId: presentationId, areaId: workId, headingId: slidesHeadingId, sortOrder: 20),

            // Upcoming (Tomorrow & Day after)
            TaskItem(title: "Check out restaurants", schedule: .upcoming(tomorrow), projectId: partyId, areaId: familyId, sortOrder: 21),
            TaskItem(title: "Resubmit design proposal", schedule: .upcoming(tomorrow), areaId: workId, sortOrder: 22),
            TaskItem(
                title: "Order office supplies",
                notes: "Printer paper, whiteboard markers, USB-C hubs.",
                schedule: .upcoming(inTwoDays),
                tags: ["Office"],
                checklist: [
                    ChecklistItem(title: "A4 paper", isCompleted: false),
                    ChecklistItem(title: "Markers", isCompleted: false)
                ],
                areaId: workId,
                sortOrder: 23
            ),
            TaskItem(title: "Buy a gift for Eve", schedule: .upcoming(inTwoDays), tags: ["Errand"], projectId: partyId, areaId: familyId, sortOrder: 24),
            TaskItem(title: "Plan weekend hiking trip", schedule: .upcoming(inTwoDays), tags: ["Olivia"], areaId: familyId, sortOrder: 25),

            // Someday
            TaskItem(title: "Download Italian podcast series", schedule: .someday, projectId: italianId, areaId: hobbiesId, sortOrder: 26),
            TaskItem(title: "Compare custom t-shirt vendors", schedule: .someday, projectId: shirtsId, areaId: workId, sortOrder: 27)
        ]

        self.events = [
            // Today (offset 0)
            CalendarEvent(title: "Ben's birthday", timeLabel: nil, colorHex: "#2F80ED", dayOffset: 0, startHour: nil, durationHours: 1.0, isWork: false),
            CalendarEvent(title: "Hit the gym with Lucas", timeLabel: "7:00 AM", colorHex: "#2F80ED", dayOffset: 0, startHour: 7.0, durationHours: 1.0, isWork: false),
            CalendarEvent(title: "Coffee with Emma", timeLabel: "8:30 AM", colorHex: "#56CCF2", dayOffset: 0, startHour: 8.5, durationHours: 1.0, isWork: true),
            CalendarEvent(title: "Team meeting", timeLabel: "11:00 AM", colorHex: "#27AE60", dayOffset: 0, startHour: 11.0, durationHours: 1.5, isWork: true),
            CalendarEvent(title: "Budget review", timeLabel: "3:30 PM", colorHex: "#F2994A", dayOffset: 0, startHour: 15.5, durationHours: 1.5, isWork: true),
            CalendarEvent(title: "Sprint release & QA", timeLabel: "5:30 PM", colorHex: "#EB5757", dayOffset: 0, startHour: 17.5, durationHours: 2.0, isWork: true),
            // Tomorrow (offset 1)
            CalendarEvent(title: "Interview Michael", timeLabel: "10:00 AM", colorHex: "#27AE60", dayOffset: 1, startHour: 10.0, durationHours: 1.0, isWork: true),
            CalendarEvent(title: "Benefits presentation", timeLabel: "1:00 PM", colorHex: "#27AE60", dayOffset: 1, startHour: 13.0, durationHours: 1.5, isWork: true),
            CalendarEvent(title: "Client pitch prep", timeLabel: "5:30 PM", colorHex: "#EB5757", dayOffset: 1, startHour: 17.5, durationHours: 1.5, isWork: true),
            // Day after (offset 2)
            CalendarEvent(title: "Monthly conference call", timeLabel: "1:00 PM", colorHex: "#27AE60", dayOffset: 2, startHour: 13.0, durationHours: 1.0, isWork: true),
            CalendarEvent(title: "Eye doctor", timeLabel: "5:30 PM", colorHex: "#2F80ED", dayOffset: 2, startHour: 17.5, durationHours: 1.0, isWork: false),
            CalendarEvent(title: "Call mom & dad", timeLabel: "8:00 PM", colorHex: "#2F80ED", dayOffset: 2, startHour: 20.0, durationHours: 1.0, isWork: false)
        ]
    }
}
