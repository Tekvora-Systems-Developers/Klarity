import SwiftUI

struct QuickMoveModalView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @FocusState private var isFocused: Bool

    private var filteredProjects: [ProjectItem] {
        let all = store.projects.filter { !$0.isCompleted }
        if query.isEmpty { return all }
        return all.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    private var filteredAreas: [AreaItem] {
        if query.isEmpty { return store.areas }
        return store.areas.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.right.circle")
                    .font(.system(size: 15))
                    .foregroundStyle(store.selectedTheme.accentColor)
                TextField("Move \(store.activeBatchIds.count) to-do(s) to...", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14.5))
                    .focused($isFocused)
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(14)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if query.isEmpty || "inbox".contains(query.lowercased()) {
                        moveRow(title: "Inbox", icon: "tray.fill", color: Color(red: 0.17, green: 0.56, blue: 0.94)) {
                            store.batchMove(toProject: nil, areaId: nil)
                            dismiss()
                        }
                    }

                    if !filteredProjects.isEmpty {
                        Text("Projects")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.top, 8)

                        ForEach(filteredProjects) { project in
                            Button {
                                store.batchMove(toProject: project.id)
                                dismiss()
                            } label: {
                                HStack(spacing: 9) {
                                    PieProgressView(progress: store.projectProgress(project), size: 13, strokeColor: store.selectedTheme.accentColor)
                                    Text(project.title)
                                        .font(.system(size: 13))
                                    Spacer()
                                    if let area = store.area(for: project.areaId) {
                                        Text(area.title)
                                            .font(.system(size: 11))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if !filteredAreas.isEmpty {
                        Text("Areas")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.top, 8)

                        ForEach(filteredAreas) { area in
                            moveRow(title: area.title, icon: "cube", color: .secondary) {
                                store.batchMove(toProject: nil, areaId: area.id)
                                dismiss()
                            }
                        }
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .frame(width: 380, height: 320)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
        .onAppear {
            isFocused = true
        }
    }

    @ViewBuilder
    private func moveRow(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(color)
                    .frame(width: 16)
                Text(title)
                    .font(.system(size: 13))
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
