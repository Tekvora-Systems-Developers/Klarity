import AppKit
import SwiftUI

// Configures the NSWindow to be borderless, transparent, and draggable by its background
struct WidgetWindowConfigurator: NSViewRepresentable {
    let alwaysOnTop: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                window.styleMask = [.borderless, .fullSizeContentView]
                window.isOpaque = false
                window.backgroundColor = .clear
                window.hasShadow = true
                window.isMovableByWindowBackground = true
                window.level = alwaysOnTop ? .floating : .normal
                window.collectionBehavior = [.canJoinAllSpaces, .stationary]
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = nsView.window {
                window.level = alwaysOnTop ? .floating : .normal
            }
        }
    }
}

struct DesktopWidgetView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismissWindow) private var dismissWindow

    let widgetId: UUID
    @State private var isHovering = false
    @State private var showQuickAdd = false
    @State private var quickTitle = ""

    private var config: DesktopWidgetConfig? {
        store.desktopWidgets.first { $0.id == widgetId }
    }

    private var widgetTasks: [TaskItem] {
        guard let config else { return [] }
        switch config.kind {
        case .today:
            return store.filteredTasks(for: .today)
        case .upcoming:
            return store.filteredTasks(for: .upcoming)
        case .inbox:
            return store.filteredTasks(for: .inbox)
        case .project:
            if let pid = config.projectId {
                return store.filteredTasks(for: .project(pid))
            }
            return []
        }
    }

    var body: some View {
        if let config {
            let size = config.size.dimensions
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 0) {
                    // Widget Header
                    HStack(spacing: 7) {
                        widgetIcon(config)
                        Text(widgetTitle(config))
                            .font(.system(size: config.size == .compact ? 14 : 16, weight: .bold))
                            .foregroundStyle(.primary)

                        Spacer()

                        if isHovering {
                            Button {
                                dismissWindow(id: "desktop-widget", value: widgetId)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.tertiary)
                            }
                            .buttonStyle(.plain)
                            .help("Hide Widget")
                        } else {
                            Text("\(widgetTasks.count)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                    // Inline quick add bar when '+' is tapped
                    if showQuickAdd {
                        HStack(spacing: 6) {
                            TextField("New To-Do...", text: $quickTitle)
                                .textFieldStyle(.plain)
                                .font(.system(size: 13))
                                .onSubmit {
                                    commitQuickAdd(config)
                                }
                            Button("Add") {
                                commitQuickAdd(config)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(store.selectedTheme.cardBackground)
                    }

                    // Tasks List
                    ScrollView {
                        VStack(alignment: .leading, spacing: config.size == .compact ? 6 : 9) {
                            ForEach(widgetTasks) { task in
                                widgetTaskRow(task, config: config)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 54)
                    }
                }

                // Signature Blue '+' FAB (Screenshot #6)
                Button {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.8)) {
                        showQuickAdd.toggle()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.24, green: 0.56, blue: 0.96))
                            .frame(width: 34, height: 34)
                            .shadow(color: Color(red: 0.24, green: 0.56, blue: 0.96).opacity(0.35), radius: 6, y: 3)
                        Image(systemName: showQuickAdd ? "xmark" : "plus")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .padding(14)
            }
            .frame(width: size.width, height: size.height)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(store.selectedTheme.windowBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
            .padding(16)
            .background(WidgetWindowConfigurator(alwaysOnTop: config.alwaysOnTop))
            .preferredColorScheme(store.selectedTheme.colorScheme)
            .onHover { hovering in
                isHovering = hovering
            }
        } else {
            EmptyView()
        }
    }

    @ViewBuilder
    private func widgetTaskRow(_ task: TaskItem, config: DesktopWidgetConfig) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Button {
                withAnimation(.spring(response: 0.22, dampingFraction: 0.75)) {
                    store.toggleComplete(task.id)
                }
            } label: {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(Color.secondary.opacity(0.45), lineWidth: 1.3)
                    .frame(width: 14, height: 14)
                    .padding(.top, 2)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    if config.kind == .upcoming, case .upcoming(let d) = task.schedule {
                        Text(shortNumericDate(d))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    Text(task.title)
                        .font(.system(size: config.size == .compact ? 12.5 : 13.5))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                }

                if config.size != .compact, let sub = store.parentSubtitle(for: task) {
                    Text(sub)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let deadline = task.deadline {
                HStack(spacing: 2) {
                    Image(systemName: "flag.fill")
                        .font(.system(size: 9.5))
                    Text(shortNumericDate(deadline))
                        .font(.system(size: 11))
                }
                .foregroundStyle(.secondary)
            }
        }
    }

    private func commitQuickAdd(_ config: DesktopWidgetConfig) {
        let trimmed = quickTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let schedule: TaskSchedule = (config.kind == .today) ? .today : (config.kind == .upcoming ? .upcoming(Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()) : .inbox)
        store.addTask(
            title: trimmed,
            schedule: schedule,
            projectId: config.kind == .project ? config.projectId : nil,
            expandAfterAdd: false
        )
        quickTitle = ""
        showQuickAdd = false
    }

    @ViewBuilder
    private func widgetIcon(_ config: DesktopWidgetConfig) -> some View {
        switch config.kind {
        case .today:
            Image(systemName: "star.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.18))
        case .upcoming:
            Image(systemName: "calendar")
                .font(.system(size: 14))
                .foregroundStyle(Color(red: 0.92, green: 0.28, blue: 0.38))
        case .inbox:
            Image(systemName: "tray.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color(red: 0.17, green: 0.56, blue: 0.94))
        case .project:
            let prog = config.projectId.flatMap { store.project(for: $0) }.map { store.projectProgress($0) } ?? 0
            PieProgressView(progress: prog, size: 15, strokeColor: store.selectedTheme.accentColor)
        }
    }

    private func widgetTitle(_ config: DesktopWidgetConfig) -> String {
        if config.kind == .project, let pid = config.projectId, let proj = store.project(for: pid) {
            return proj.title
        }
        return config.kind.rawValue
    }

    private func shortNumericDate(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "M/d"
        return fmt.string(from: date)
    }
}
