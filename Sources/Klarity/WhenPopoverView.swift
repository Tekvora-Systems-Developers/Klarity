import SwiftUI

struct WhenPopoverView: View {
    @Environment(TaskStore.self) private var store
    let currentSchedule: TaskSchedule
    var currentReminder: Date? = nil
    let onSelect: (TaskSchedule) -> Void
    var onSetReminder: ((Date?) -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var displayedMonth: Date = Date()
    @State private var isEditingReminder: Bool = false
    @State private var reminderDate: Date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()

    private let calendar = Calendar.current
    private let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("When")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    displayedMonth = calendar.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                Text(monthTitle)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(minWidth: 74)

                Button {
                    displayedMonth = calendar.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            // Quick options: Today & This Evening
            VStack(spacing: 2) {
                quickOptionRow(
                    title: "Today",
                    icon: "star.fill",
                    iconColor: Color(red: 0.98, green: 0.78, blue: 0.18),
                    isSelected: currentSchedule == .today
                ) {
                    onSelect(.today)
                    dismiss()
                }

                quickOptionRow(
                    title: "This Evening",
                    icon: "moon.fill",
                    iconColor: Color(red: 0.45, green: 0.56, blue: 0.95),
                    isSelected: currentSchedule == .evening
                ) {
                    onSelect(.evening)
                    dismiss()
                }
            }

            Divider().opacity(0.35)

            // Calendar Grid
            VStack(spacing: 6) {
                HStack(spacing: 0) {
                    ForEach(weekdays, id: \.self) { day in
                        Text(day)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }

                let days = calendarGridDays()
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 4) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayCell(date)
                        } else {
                            Color.clear.frame(height: 22)
                        }
                    }
                }
            }
            .padding(.vertical, 2)

            Divider().opacity(0.35)

            // Someday & Anytime
            VStack(spacing: 2) {
                quickOptionRow(
                    title: "Someday",
                    icon: "archivebox.fill",
                    iconColor: Color(red: 0.72, green: 0.64, blue: 0.42),
                    isSelected: currentSchedule == .someday
                ) {
                    onSelect(.someday)
                    dismiss()
                }

                quickOptionRow(
                    title: "Anytime",
                    icon: "square.stack.3d.up.fill",
                    iconColor: Color(red: 0.15, green: 0.65, blue: 0.58),
                    isSelected: currentSchedule == .anytime
                ) {
                    onSelect(.anytime)
                    dismiss()
                }
            }

            if onSetReminder != nil {
                Divider().opacity(0.35)

                if isEditingReminder {
                    VStack(alignment: .leading, spacing: 6) {
                        DatePicker(
                            "Reminder",
                            selection: $reminderDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .labelsHidden()

                        HStack {
                            if currentReminder != nil {
                                Button("Clear") {
                                    onSetReminder?(nil)
                                    isEditingReminder = false
                                }
                                .font(.system(size: 11.5))
                                .foregroundStyle(.red)
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            Button("Set Reminder") {
                                onSetReminder?(reminderDate)
                                isEditingReminder = false
                                dismiss()
                            }
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.selectedTheme.accentColor)
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                } else {
                    Button {
                        if let existing = currentReminder {
                            reminderDate = existing
                        }
                        isEditingReminder = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: currentReminder == nil ? "plus" : "bell.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(currentReminder == nil ? Color.secondary : Color(red: 0.98, green: 0.78, blue: 0.18))
                                .frame(width: 16)
                            Text(currentReminder == nil ? "Add Reminder" : reminderLabel(currentReminder!))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(currentReminder == nil ? .secondary : .primary)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .frame(width: 246)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }

    private func reminderLabel(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d, h:mm a"
        return fmt.string(from: date)
    }

    private var monthTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM yyyy"
        return fmt.string(from: displayedMonth)
    }

    @ViewBuilder
    private func quickOptionRow(
        title: String,
        icon: String,
        iconColor: Color,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundStyle(iconColor)
                    .frame(width: 16)
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(store.selectedTheme.accentColor)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isSelected ? store.selectedTheme.accentColor.opacity(0.12) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func dayCell(_ date: Date) -> some View {
        let isToday = calendar.isDateInToday(date)
        let isSelectedDate: Bool = {
            if case .upcoming(let d) = currentSchedule {
                return calendar.isDate(d, inSameDayAs: date)
            }
            return false
        }()

        Button {
            if isToday {
                onSelect(.today)
            } else {
                onSelect(.upcoming(date))
            }
            dismiss()
        } label: {
            ZStack {
                if isSelectedDate {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(store.selectedTheme.accentColor)
                }
                if isToday {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(isSelectedDate ? .white : Color(red: 0.98, green: 0.78, blue: 0.18))
                } else {
                    Text("\(calendar.component(.day, from: date))")
                        .font(.system(size: 11.5, weight: isSelectedDate ? .semibold : .regular))
                        .foregroundStyle(isSelectedDate ? .white : .primary)
                }
            }
            .frame(height: 22)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func calendarGridDays() -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth) else {
            return []
        }
        let firstDay = monthInterval.start
        let weekdayOffset = calendar.component(.weekday, from: firstDay) - 1
        let range = calendar.range(of: .day, in: .month, for: displayedMonth) ?? 1..<31

        var days: [Date?] = Array(repeating: nil, count: weekdayOffset)
        for day in range {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: firstDay) {
                days.append(d)
            }
        }
        return days
    }
}
