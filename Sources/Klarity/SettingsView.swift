import SwiftUI

struct SettingsView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: SettingsTab = .appearance

    enum SettingsTab: String, CaseIterable, Identifiable {
        case appearance = "Themes & Appearance"
        case widgets = "Desktop Widgets"

        var id: String { rawValue }
    }

    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            Picker("", selection: $selectedTab) {
                ForEach(SettingsTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)

            Divider()

            ScrollView {
                if selectedTab == .appearance {
                    appearanceContent
                } else {
                    widgetsContent
                }
            }
        }
        .frame(width: 500, height: 430)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }

    private var appearanceContent: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 18) {
            Text("Theme")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(AppTheme.allCases) { theme in
                    let isSelected = store.selectedTheme == theme
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            store.selectedTheme = theme
                        }
                    } label: {
                        HStack(spacing: 12) {
                            // Theme mini preview swatch
                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(theme.sidebarBackground)
                                    .frame(width: 14)
                                ZStack(alignment: .topLeading) {
                                    Rectangle()
                                        .fill(theme.windowBackground)
                                    Circle()
                                        .fill(theme.accentColor)
                                        .frame(width: 8, height: 8)
                                        .padding(6)
                                }
                            }
                            .frame(width: 44, height: 32)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(theme.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.primary)
                                Text(theme.colorScheme == .dark ? "Dark" : "Light")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(theme.accentColor)
                                    .font(.system(size: 15))
                            }
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? theme.accentColor.opacity(0.12) : store.selectedTheme.cardBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(isSelected ? theme.accentColor : Color.primary.opacity(0.08), lineWidth: isSelected ? 1.5 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            Toggle(isOn: $store.showCalendarEvents) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Show Calendar Events")
                        .font(.system(size: 13.5, weight: .medium))
                    Text("Display today's and upcoming schedule banner above tasks")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sample Data")
                        .font(.system(size: 13.5, weight: .medium))
                    Text("Restore default projects, tags, and sample tasks")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Reset Sample Data") {
                    store.resetToSampleData()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(20)
    }

    private var widgetsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Desktop Widgets")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Create floating task cards that stay on your Mac desktop.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    dismiss()
                    store.isWidgetCreatorPresented = true
                } label: {
                    Label("New Widget", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }

            if store.desktopWidgets.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("No desktop widgets yet")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                    Button("Create Today Widget") {
                        let w = store.createDesktopWidget(kind: .today, size: .standard, alwaysOnTop: false)
                        openWindow(id: "desktop-widget", value: w.id)
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 34)
            } else {
                VStack(spacing: 8) {
                    ForEach(store.desktopWidgets) { widget in
                        HStack(spacing: 12) {
                            Image(systemName: iconForWidget(widget.kind))
                                .font(.system(size: 16))
                                .foregroundStyle(colorForWidget(widget.kind))
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(titleForWidget(widget))
                                    .font(.system(size: 13, weight: .semibold))
                                Text("\(widget.size.rawValue) • \(widget.alwaysOnTop ? "Always on Top" : "Desktop Level")")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Button("Open") {
                                openWindow(id: "desktop-widget", value: widget.id)
                            }
                            .buttonStyle(.bordered)

                            Button(role: .destructive) {
                                store.removeDesktopWidget(widget.id)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(store.selectedTheme.cardBackground)
                        )
                    }
                }
            }
        }
        .padding(20)
    }

    private func iconForWidget(_ kind: WidgetKind) -> String {
        switch kind {
        case .today: return "star.fill"
        case .upcoming: return "calendar"
        case .inbox: return "tray.fill"
        case .project: return "circle.lefthalf.filled"
        }
    }

    private func colorForWidget(_ kind: WidgetKind) -> Color {
        switch kind {
        case .today: return Color(red: 0.98, green: 0.78, blue: 0.18)
        case .upcoming: return Color(red: 0.92, green: 0.28, blue: 0.38)
        case .inbox: return Color(red: 0.17, green: 0.56, blue: 0.94)
        case .project: return store.selectedTheme.accentColor
        }
    }

    private func titleForWidget(_ widget: DesktopWidgetConfig) -> String {
        if widget.kind == .project, let pid = widget.projectId, let proj = store.project(for: pid) {
            return proj.title
        }
        return widget.kind.rawValue
    }
}
