import SwiftUI

struct TagsManagerView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTagId: UUID? = nil
    @State private var isAddingTag = false
    @State private var newTagName = ""
    @State private var newTagShortcut = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("Tags")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Color.clear.frame(width: 15, height: 15)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider().opacity(0.35)

            // Tag List
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(store.tagDefinitions) { tag in
                        let isSelected = selectedTagId == tag.id
                        HStack(spacing: 8) {
                            Image(systemName: "tag")
                                .font(.system(size: 12))
                                .foregroundStyle(isSelected ? .white : .secondary)

                            Text(tag.name)
                                .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                                .foregroundStyle(isSelected ? .white : .primary)

                            Spacer()

                            Text(tag.shortcut ?? "")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(isSelected ? .white : .secondary)
                                .frame(width: 18, height: 18)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .stroke(isSelected ? Color.white.opacity(0.8) : Color.primary.opacity(0.2), lineWidth: 1)
                                )
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(
                            Capsule()
                                .fill(isSelected ? store.selectedTheme.accentColor : Color.clear)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) {
                            store.selection = .tag(tag.name)
                            dismiss()
                        }
                        .onTapGesture(count: 1) {
                            selectedTagId = tag.id
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }

            if isAddingTag {
                HStack(spacing: 6) {
                    TextField("Tag name", text: $newTagName)
                        .textFieldStyle(.roundedBorder)
                    TextField("Key", text: $newTagShortcut)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 42)
                    Button("Add") {
                        let key = newTagShortcut.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1)
                        store.addTag(name: newTagName, shortcut: key.isEmpty ? nil : String(key))
                        newTagName = ""
                        newTagShortcut = ""
                        isAddingTag = false
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }

            Divider().opacity(0.35)

            // Bottom Action Pills
            HStack(spacing: 10) {
                Button {
                    isAddingTag.toggle()
                } label: {
                    Text("New Tag")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(store.selectedTheme.cardBackground)
                        )
                }
                .buttonStyle(.plain)

                Button {
                    if let id = selectedTagId {
                        store.deleteTag(id)
                        selectedTagId = nil
                    }
                } label: {
                    Text("Delete")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(selectedTagId == nil ? Color.secondary.opacity(0.45) : Color.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(store.selectedTheme.cardBackground)
                        )
                }
                .buttonStyle(.plain)
                .disabled(selectedTagId == nil)
            }
            .padding(12)
        }
        .frame(width: 260, height: 340)
        .background(store.selectedTheme.windowBackground)
        .preferredColorScheme(store.selectedTheme.colorScheme)
    }
}
