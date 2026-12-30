import Foundation
import SwiftUI

// MARK: - App Theme
enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case classicLight = "Classic Light"
    case midnightDark = "Midnight Dark"
    case nordicFrost = "Nordic Frost"
    case warmPaper = "Warm Paper"
    case deepOcean = "Deep Ocean"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .classicLight, .nordicFrost, .warmPaper: return .light
        case .midnightDark, .deepOcean: return .dark
        }
    }

    var windowBackground: Color {
        switch self {
        case .classicLight: return Color.white
        case .midnightDark: return Color(red: 0.11, green: 0.12, blue: 0.14)
        case .nordicFrost: return Color(red: 0.95, green: 0.97, blue: 0.99)
        case .warmPaper: return Color(red: 0.985, green: 0.972, blue: 0.945)
        case .deepOcean: return Color(red: 0.09, green: 0.14, blue: 0.24)
        }
    }

    var sidebarBackground: Color {
        switch self {
        case .classicLight: return Color(red: 0.95, green: 0.96, blue: 0.97)
        case .midnightDark: return Color(red: 0.085, green: 0.09, blue: 0.105)
        case .nordicFrost: return Color(red: 0.90, green: 0.94, blue: 0.98)
        case .warmPaper: return Color(red: 0.95, green: 0.935, blue: 0.90)
        case .deepOcean: return Color(red: 0.07, green: 0.11, blue: 0.19)
        }
    }

    var cardBackground: Color {
        switch self {
        case .classicLight: return Color(red: 0.96, green: 0.965, blue: 0.975)
        case .midnightDark: return Color(red: 0.15, green: 0.16, blue: 0.19)
        case .nordicFrost: return Color(red: 0.91, green: 0.95, blue: 0.99)
        case .warmPaper: return Color(red: 0.96, green: 0.94, blue: 0.90)
        case .deepOcean: return Color(red: 0.13, green: 0.19, blue: 0.31)
        }
    }

    var accentColor: Color {
        switch self {
        case .classicLight: return Color(red: 0.16, green: 0.48, blue: 0.88)
        case .midnightDark: return Color(red: 0.32, green: 0.62, blue: 0.98)
        case .nordicFrost: return Color(red: 0.12, green: 0.52, blue: 0.86)
        case .warmPaper: return Color(red: 0.78, green: 0.42, blue: 0.22)
        case .deepOcean: return Color(red: 0.34, green: 0.72, blue: 0.98)
        }
    }

    var swatchColors: [Color] {
        [sidebarBackground, windowBackground, accentColor]
    }
}

// MARK: - Navigation Destination
enum SidebarSelection: Hashable, Codable {
    case inbox
    case today
    case upcoming
    case calendar
    case anytime
    case someday
    case logbook
    case area(UUID)
    case project(UUID)
    case tag(String)
}

// MARK: - Task Schedule ("When")
enum TaskSchedule: Hashable, Codable {
    case inbox
    case today
    case evening
    case upcoming(Date)
    case anytime
    case someday

    var isTodayOrEvening: Bool {
        switch self {
        case .today, .evening: return true
        case .upcoming(let date): return Calendar.current.isDateInToday(date)
        default: return false
        }
    }
}

// MARK: - Checklist Sub-Item
struct ChecklistItem: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
}

// MARK: - Project Heading (Section)
struct ProjectHeading: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var sortOrder: Int = 0
    var isArchived: Bool = false
}

// MARK: - Tag Definition
struct TagDefinition: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var name: String
    var shortcut: String? = nil
}

// MARK: - Desktop Widget Config
enum WidgetKind: String, CaseIterable, Identifiable, Codable {
    case today = "Today"
    case upcoming = "Upcoming"
    case inbox = "Inbox"
    case project = "Project"

    var id: String { rawValue }
}

enum WidgetSizePreset: String, CaseIterable, Identifiable, Codable {
    case compact = "Compact"
    case standard = "Standard"
    case large = "Large"

    var id: String { rawValue }

    var dimensions: CGSize {
        switch self {
        case .compact: return CGSize(width: 240, height: 270)
        case .standard: return CGSize(width: 340, height: 430)
        case .large: return CGSize(width: 400, height: 520)
        }
    }
}

struct DesktopWidgetConfig: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var kind: WidgetKind
    var size: WidgetSizePreset = .standard
    var projectId: UUID? = nil
    var alwaysOnTop: Bool = false
}

// MARK: - Task Item
struct TaskItem: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var isCompleted: Bool = false
    var completedAt: Date? = nil
    var schedule: TaskSchedule = .inbox
    var deadline: Date? = nil
    var reminderTime: Date? = nil
    var tags: [String] = []
    var checklist: [ChecklistItem] = []
    var projectId: UUID? = nil
    var areaId: UUID? = nil
    var headingId: UUID? = nil
    var sortOrder: Int = 0
    var createdAt: Date = Date()

    var hasNotes: Bool { !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var hasChecklist: Bool { !checklist.isEmpty }
}

// MARK: - Project Item
struct ProjectItem: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var areaId: UUID? = nil
    var headings: [ProjectHeading] = []
    var isCompleted: Bool = false
    var tags: [String] = []
    var sortOrder: Int = 0
    var createdAt: Date = Date()
}

// MARK: - Area Item
struct AreaItem: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var sortOrder: Int = 0
}

// MARK: - Calendar Event (Today, Upcoming & Google-Style Calendar)
struct CalendarEvent: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var title: String
    var timeLabel: String?
    var colorHex: String
    var dayOffset: Int = 0
    var startHour: Double? = nil   // e.g. 9.0 for 9:00 AM, 17.5 for 5:30 PM
    var durationHours: Double = 1.0
    var isWork: Bool = true

    var isOvertime: Bool {
        guard isWork, let start = startHour else { return false }
        return (start + durationHours) > 17.0 || start >= 17.0
    }

    var overtimeHours: Double {
        guard isWork, let start = startHour else { return 0 }
        let end = start + durationHours
        if end <= 17.0 { return 0 }
        return max(0, end - max(start, 17.0))
    }
}

// MARK: - Persisted App Data
struct AppDataPayload: Codable {
    var areas: [AreaItem]
    var projects: [ProjectItem]
    var tasks: [TaskItem]
    var events: [CalendarEvent]
    var availableTags: [String]
    var tagDefinitions: [TagDefinition]?
    var selectedTheme: AppTheme?
    var showCalendarEvents: Bool?
    var showCompletedInLists: Bool?
    var desktopWidgets: [DesktopWidgetConfig]?
}
