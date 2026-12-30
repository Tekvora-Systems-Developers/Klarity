import SwiftUI

struct CalendarView: View {
    @Environment(TaskStore.self) private var store

    enum CalendarMode: String, CaseIterable, Identifiable {
        case week = "Week"
        case month = "Month"
        var id: String { rawValue }
    }

    @State private var mode: CalendarMode = .week
    @State private var weekAnchor: Date = Date()
    @State private var isAddingEvent = false
    @State private var newEventTitle = ""
    @State private var newEventDate = Date()
    @State private var newEventStartHour: Double = 17.5
    @State private var newEventDuration: Double = 1.5
    @State private var newEventIsWork: Bool = true
    @State private var newEventColor: String = "#2F80ED"

    private let calendar = Calendar.current
    private let hours = Array(7...22) // 7 AM to 10 PM
    private let hourHeight: CGFloat = 52

    var body: some View {
        VStack(spacing: 0) {
            calendarHeader
            Divider().opacity(0.4)

            if mode == .week {
                weekTimelineView
            } else {
                monthGridView
            }
        }
        .background(store.selectedTheme.windowBackground)
        .sheet(isPresented: $isAddingEvent) {
            addEventSheet
        }
    }

    // MARK: - Top Google Calendar-Style Header + Overtime Summary
    private var calendarHeader: some View {
        let stats = weeklyHoursSummary()
        return HStack(spacing: 14) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(red: 0.24, green: 0.52, blue: 0.94).opacity(0.14))
                        .frame(width: 32, height: 32)
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color(red: 0.24, green: 0.52, blue: 0.94))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(monthYearTitle)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    HStack(spacing: 8) {
                        Text("Work: \(formatHours(stats.regular))")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                        Text("Overtime: \(formatHours(stats.overtime))")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(stats.overtime > 0 ? Color(red: 0.92, green: 0.30, blue: 0.36) : .secondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 1.5)
                            .background(
                                Capsule()
                                    .fill(stats.overtime > 0 ? Color(red: 0.92, green: 0.30, blue: 0.36).opacity(0.13) : Color.primary.opacity(0.05))
                            )
                    }
                }
            }

            Spacer()

            // Today / Prev / Next
            HStack(spacing: 4) {
                Button("Today") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        weekAnchor = Date()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    shiftAnchor(by: mode == .week ? -7 : -30)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(5)
                }
                .buttonStyle(.plain)

                Button {
                    shiftAnchor(by: mode == .week ? 7 : 30)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(5)
                }
                .buttonStyle(.plain)
            }

            Picker("", selection: $mode) {
                ForEach(CalendarMode.allCases) { m in
                    Text(m.rawValue).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 130)

            Button {
                newEventDate = Date()
                newEventTitle = ""
                isAddingEvent = true
            } label: {
                Label("Add Event", systemImage: "plus")
                    .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .focusEffectDisabled()
    }

    // MARK: - Week Timeline View (Google Calendar Style)
    private var weekTimelineView: some View {
        let days = currentWeekDays()
        return VStack(spacing: 0) {
            // Day Column Headers
            HStack(spacing: 0) {
                Text("GMT")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .frame(width: 54)

                ForEach(days, id: \.self) { day in
                    let isToday = calendar.isDateInToday(day)
                    VStack(spacing: 3) {
                        Text(weekdayShort(day).uppercased())
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(isToday ? Color(red: 0.24, green: 0.52, blue: 0.94) : .secondary)
                        ZStack {
                            if isToday {
                                Circle()
                                    .fill(Color(red: 0.24, green: 0.52, blue: 0.94))
                                    .frame(width: 26, height: 26)
                            }
                            Text("\(calendar.component(.day, from: day))")
                                .font(.system(size: 13.5, weight: isToday ? .bold : .medium, design: .rounded))
                                .foregroundStyle(isToday ? .white : .primary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
            .background(store.selectedTheme.windowBackground)

            Divider().opacity(0.35)

            // Scrollable Hourly Grid
            ScrollView {
                ZStack(alignment: .topLeading) {
                    // Overtime Zone Shading (after 5:00 PM)
                    let overtimeStartOffset = CGFloat(17 - 7) * hourHeight
                    Rectangle()
                        .fill(Color(red: 0.92, green: 0.30, blue: 0.36).opacity(0.045))
                        .frame(height: CGFloat(23 - 17) * hourHeight)
                        .offset(y: overtimeStartOffset)
                        .padding(.leading, 54)

                    // Hour rows + labels
                    VStack(spacing: 0) {
                        ForEach(hours, id: \.self) { hour in
                            HStack(alignment: .top, spacing: 0) {
                                Text(hourLabel(hour))
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(hour >= 17 ? Color(red: 0.92, green: 0.30, blue: 0.36).opacity(0.8) : .secondary)
                                    .frame(width: 54, alignment: .trailing)
                                    .padding(.trailing, 8)
                                    .offset(y: -6)

                                VStack(spacing: 0) {
                                    Divider().opacity(0.28)
                                    Spacer()
                                }
                            }
                            .frame(height: hourHeight)
                        }
                    }

                    // Vertical Day Columns + Events
                    HStack(spacing: 0) {
                        Color.clear.frame(width: 54)

                        ForEach(days, id: \.self) { day in
                            let dayOffset = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: day)).day ?? 999
                            let dayEvents = store.events(forDayOffset: dayOffset).filter { $0.startHour != nil }

                            ZStack(alignment: .topLeading) {
                                Rectangle()
                                    .fill(Color.clear)
                                    .overlay(
                                        Rectangle()
                                            .fill(Color.primary.opacity(0.06))
                                            .frame(width: 0.5),
                                        alignment: .leading
                                    )

                                ForEach(dayEvents) { ev in
                                    eventBlock(ev)
                                }

                                // Current Time Red Line on Today
                                if calendar.isDateInToday(day) {
                                    currentTimeIndicator
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                            .onTapGesture(count: 2) {
                                newEventDate = day
                                newEventTitle = ""
                                isAddingEvent = true
                            }
                        }
                    }
                    .frame(height: CGFloat(hours.count) * hourHeight)
                }
                .padding(.top, 10)
                .padding(.bottom, 20)
            }
        }
    }

    @ViewBuilder
    private func eventBlock(_ ev: CalendarEvent) -> some View {
        let start = ev.startHour ?? 9.0
        let topOffset = CGFloat(max(0, start - 7.0)) * hourHeight
        let blockHeight = max(24, CGFloat(ev.durationHours) * hourHeight - 3)
        let baseColor = ev.isOvertime ? Color(red: 0.92, green: 0.28, blue: 0.36) : Color(hex: ev.colorHex)

        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(ev.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if ev.isOvertime {
                    Text("OT")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.black.opacity(0.25)))
                }
            }
            if let timeLabel = ev.timeLabel, blockHeight > 34 {
                Text(timeLabel)
                    .font(.system(size: 9.5))
                    .foregroundStyle(Color.white.opacity(0.85))
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, minHeight: blockHeight, maxHeight: blockHeight, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(baseColor.opacity(0.9))
        )
        .padding(.horizontal, 2)
        .offset(y: topOffset)
        .contextMenu {
            Button("Delete Event", role: .destructive) {
                store.deleteEvent(ev.id)
            }
        }
    }

    private var currentTimeIndicator: some View {
        let comps = calendar.dateComponents([.hour, .minute], from: Date())
        let currentHour = Double(comps.hour ?? 12) + Double(comps.minute ?? 0) / 60.0
        let y = CGFloat(max(0, currentHour - 7.0)) * hourHeight
        return HStack(spacing: 0) {
            Circle()
                .fill(Color.red)
                .frame(width: 7, height: 7)
                .offset(x: -3.5)
            Rectangle()
                .fill(Color.red)
                .frame(height: 1.5)
        }
        .offset(y: y)
    }

    // MARK: - Month Grid View
    private var monthGridView: some View {
        let days = monthGridDays()
        let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(weekdays, id: \.self) { wd in
                    Text(wd)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
            }
            Divider().opacity(0.35)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                    if let date {
                        monthCell(date)
                    } else {
                        Rectangle()
                            .fill(Color.clear)
                            .frame(height: 92)
                            .overlay(Rectangle().stroke(Color.primary.opacity(0.05), lineWidth: 0.5))
                    }
                }
            }
            Spacer()
        }
    }

    @ViewBuilder
    private func monthCell(_ date: Date) -> some View {
        let isToday = calendar.isDateInToday(date)
        let dayOffset = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: date)).day ?? 999
        let dayEvents = store.events(forDayOffset: dayOffset)
        let dayTasks = store.tasks.filter { task in
            guard !task.isCompleted else { return false }
            if isToday && task.schedule.isTodayOrEvening { return true }
            if case .upcoming(let d) = task.schedule {
                return calendar.isDate(d, inSameDayAs: date)
            }
            return false
        }

        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 11.5, weight: isToday ? .bold : .medium, design: .rounded))
                    .foregroundStyle(isToday ? .white : .primary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(isToday ? Color(red: 0.24, green: 0.52, blue: 0.94) : Color.clear))
                Spacer()
            }

            ForEach(dayEvents.prefix(2)) { ev in
                Text(ev.title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(ev.isOvertime ? Color(red: 0.92, green: 0.28, blue: 0.36) : Color(hex: ev.colorHex))
                    )
            }

            ForEach(dayTasks.prefix(2)) { task in
                HStack(spacing: 3) {
                    Circle()
                        .fill(store.selectedTheme.accentColor)
                        .frame(width: 4, height: 4)
                    Text(task.title)
                        .font(.system(size: 10))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(6)
        .frame(height: 92)
        .overlay(Rectangle().stroke(Color.primary.opacity(0.06), lineWidth: 0.5))
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            newEventDate = date
            newEventTitle = ""
            isAddingEvent = true
        }
    }

    // MARK: - Add Calendar Event Sheet
    private var addEventSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("New Calendar Event")
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                Button {
                    isAddingEvent = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }

            TextField("Event title (e.g. Overtime Deployment)", text: $newEventTitle)
                .textFieldStyle(.roundedBorder)

            DatePicker("Date", selection: $newEventDate, displayedComponents: .date)

            HStack {
                Picker("Start Time", selection: $newEventStartHour) {
                    ForEach(7..<22, id: \.self) { h in
                        Text(hourLabel(h)).tag(Double(h))
                        Text(hourLabel(h).replacingOccurrences(of: ":00", with: ":30").replacingOccurrences(of: " AM", with: ":30 AM").replacingOccurrences(of: " PM", with: ":30 PM")).tag(Double(h) + 0.5)
                    }
                }
                Picker("Duration", selection: $newEventDuration) {
                    Text("30 min").tag(0.5)
                    Text("1 hr").tag(1.0)
                    Text("1.5 hr").tag(1.5)
                    Text("2 hr").tag(2.0)
                    Text("3 hr").tag(3.0)
                }
            }

            Toggle("Count as Work / Overtime (after 5 PM)", isOn: $newEventIsWork)

            HStack {
                Spacer()
                Button("Cancel") {
                    isAddingEvent = false
                }
                Button("Add Event") {
                    let trimmed = newEventTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    let offset = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: newEventDate)).day ?? 0
                    store.addCalendarEvent(
                        title: trimmed,
                        dayOffset: offset,
                        startHour: newEventStartHour,
                        durationHours: newEventDuration,
                        isWork: newEventIsWork,
                        colorHex: newEventColor
                    )
                    isAddingEvent = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(newEventTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 380)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }

    // MARK: - Helpers
    private var monthYearTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMMM yyyy"
        return fmt.string(from: weekAnchor)
    }

    private func shiftAnchor(by days: Int) {
        weekAnchor = calendar.date(byAdding: .day, value: days, to: weekAnchor) ?? weekAnchor
    }

    private func currentWeekDays() -> [Date] {
        let start = calendar.dateInterval(of: .weekOfYear, for: weekAnchor)?.start ?? weekAnchor
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private func monthGridDays() -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: weekAnchor) else { return [] }
        let first = interval.start
        let offset = calendar.component(.weekday, from: first) - 1
        let range = calendar.range(of: .day, in: .month, for: weekAnchor) ?? 1..<31
        var list: [Date?] = Array(repeating: nil, count: offset)
        for day in range {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: first) {
                list.append(d)
            }
        }
        return list
    }

    private func weekdayShort(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEE"
        return fmt.string(from: date)
    }

    private func hourLabel(_ hour: Int) -> String {
        if hour == 12 { return "12 PM" }
        if hour > 12 { return "\(hour - 12) PM" }
        return "\(hour) AM"
    }

    private func weeklyHoursSummary() -> (regular: Double, overtime: Double) {
        let days = currentWeekDays()
        var regular = 0.0
        var overtime = 0.0
        for day in days {
            let offset = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: day)).day ?? 999
            for ev in store.events(forDayOffset: offset) where ev.isWork && ev.startHour != nil {
                let ot = ev.overtimeHours
                overtime += ot
                regular += max(0, ev.durationHours - ot)
            }
        }
        return (regular, overtime)
    }

    private func formatHours(_ h: Double) -> String {
        if h == floor(h) { return "\(Int(h))h" }
        return String(format: "%.1fh", h)
    }
}
