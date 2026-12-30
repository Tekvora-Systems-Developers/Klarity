import SwiftUI

struct TodayView: View {
    @Environment(TaskStore.self) private var store

    private var allTodayTasks: [TaskItem] {
        store.filteredTasks(for: .today)
    }

    private var mainTasks: [TaskItem] {
        allTodayTasks.filter { $0.schedule != .evening }
    }

    private var eveningTasks: [TaskItem] {
        allTodayTasks.filter { $0.schedule == .evening }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack(alignment: .center, spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.98, green: 0.78, blue: 0.18).opacity(0.16))
                            .frame(width: 34, height: 34)
                        Image(systemName: "star.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(Color(red: 0.98, green: 0.76, blue: 0.15))
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Today")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                        Text(greetingSubtitle)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()

                    if store.todayTotalCount > 0 {
                        Text("\(store.todayTotalCount) left")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(store.selectedTheme.accentColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(store.selectedTheme.accentColor.opacity(0.12))
                            )
                    }
                }
                .padding(.bottom, 16)

                // Calendar Events Card
                if store.showCalendarEvents && !store.events(forDayOffset: 0).isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(store.events(forDayOffset: 0)) { event in
                            HStack(spacing: 7) {
                                if let time = event.timeLabel {
                                    Text(time)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Color(hex: event.colorHex))
                                        .frame(minWidth: 56, alignment: .leading)
                                } else {
                                    RoundedRectangle(cornerRadius: 1.5)
                                        .fill(Color(hex: event.colorHex))
                                        .frame(width: 3, height: 11)
                                }

                                Text(event.title)
                                    .font(.system(size: 12.5, weight: .regular))
                                    .foregroundStyle(.primary.opacity(0.8))
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(store.selectedTheme.cardBackground)
                    )
                    .padding(.bottom, 20)
                }

                // Main Today Tasks
                if mainTasks.isEmpty && eveningTasks.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 2) {
                        ForEach(mainTasks) { task in
                            TaskRowView(task: task, showParentSubtitle: true)
                        }
                    }
                    .padding(.bottom, 24)

                    // This Evening Section
                    if !eveningTasks.isEmpty {
                        HStack(spacing: 7) {
                            Image(systemName: "moon.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(Color(red: 0.35, green: 0.45, blue: 0.85))
                            Text("This Evening")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 8)

                        Divider()
                            .opacity(0.35)
                            .padding(.horizontal, 10)
                            .padding(.bottom, 6)

                        VStack(spacing: 2) {
                            ForEach(eveningTasks) { task in
                                TaskRowView(task: task, showParentSubtitle: true)
                            }
                        }
                        .onDrop(of: [.text], isTargeted: nil) { providers in
                            guard let provider = providers.first else { return false }
                            provider.loadObject(ofClass: NSString.self) { item, _ in
                                if let str = item as? String, let draggedId = UUID(uuidString: str) {
                                    DispatchQueue.main.async {
                                        store.setSchedule(draggedId, schedule: .evening)
                                    }
                                }
                            }
                            return true
                        }
                    }
                }

                CompletedSectionView(tasks: store.completedTasks(for: .today), showParentSubtitle: true)
            }
            .padding(.horizontal, 34)
            .padding(.top, 24)
            .padding(.bottom, 32)
        }
        .background(store.selectedTheme.windowBackground)
    }

    private var greetingSubtitle: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let fmt = DateFormatter()
        fmt.dateFormat = "EEEE, MMM d"
        let dateStr = fmt.string(from: Date())
        switch hour {
        case 5..<12: return "Good morning • \(dateStr)"
        case 12..<17: return "Good afternoon • \(dateStr)"
        default: return "Good evening • \(dateStr)"
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.98, green: 0.78, blue: 0.18).opacity(0.14))
                    .frame(width: 56, height: 56)
                Image(systemName: "sparkles")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(Color(red: 0.98, green: 0.74, blue: 0.14))
            }
            Text("You're all caught up!")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
            Text("Enjoy the rest of your day or press ⌘N to add a to-do.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}
