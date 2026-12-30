import SwiftUI

struct WidgetCreatorModalView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    @State private var selectedKind: WidgetKind = .today
    @State private var selectedSize: WidgetSizePreset = .standard
    @State private var selectedProjectId: UUID? = nil
    @State private var alwaysOnTop: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Create Desktop Widget")
                        .font(.system(size: 16, weight: .bold))
                    Text("Pin a live interactive card right onto your Mac desktop.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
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

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                Text("List to Display")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                Picker("List", selection: $selectedKind) {
                    ForEach(WidgetKind.allCases) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                .pickerStyle(.segmented)

                if selectedKind == .project {
                    Picker("Project", selection: $selectedProjectId) {
                        ForEach(store.projects) { proj in
                            Text(proj.title).tag(UUID?.some(proj.id))
                        }
                    }
                    .onAppear {
                        if selectedProjectId == nil {
                            selectedProjectId = store.projects.first?.id
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Widget Size")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                Picker("Size", selection: $selectedSize) {
                    ForEach(WidgetSizePreset.allCases) { sz in
                        Text(sz.rawValue).tag(sz)
                    }
                }
                .pickerStyle(.segmented)
            }

            Toggle("Float Always on Top", isOn: $alwaysOnTop)
                .toggleStyle(.switch)

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                Button("Add to Desktop") {
                    let widget = store.createDesktopWidget(
                        kind: selectedKind,
                        size: selectedSize,
                        projectId: selectedKind == .project ? selectedProjectId : nil,
                        alwaysOnTop: alwaysOnTop
                    )
                    openWindow(id: "desktop-widget", value: widget.id)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(22)
        .frame(width: 420)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }
}
