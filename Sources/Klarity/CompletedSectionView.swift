import SwiftUI

struct CompletedSectionView: View {
    @Environment(TaskStore.self) private var store
    let tasks: [TaskItem]
    var showParentSubtitle: Bool = true

    var body: some View {
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        store.showCompletedInLists.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: store.showCompletedInLists ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.secondary)
                        Text("Done (\(tasks.count))")
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(store.showCompletedInLists ? "Hide" : "Show")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()

                if store.showCompletedInLists {
                    Divider()
                        .opacity(0.3)
                        .padding(.horizontal, 10)

                    VStack(spacing: 2) {
                        ForEach(tasks) { task in
                            TaskRowView(task: task, showParentSubtitle: showParentSubtitle)
                        }
                    }
                }
            }
            .padding(.top, 18)
        }
    }
}
