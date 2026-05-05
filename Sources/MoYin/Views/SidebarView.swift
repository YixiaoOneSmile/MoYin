import SwiftUI

struct SidebarView: View {
  @ObservedObject var store: PromptStore
  @State private var deleteRequest: CategoryDeleteRequest?
  @State private var editingCategoryId: UUID?

  var body: some View {
    List(selection: $store.selectedCategoryId) {
      Section {
        CategoryRow(
          title: "未分类",
          symbol: "tray",
          colorHex: "#6B7280",
          count: store.prompts.filter { $0.categoryId == nil }.count,
          canDelete: false,
          isSelected: store.selectedCategoryId == PromptStore.uncategorizedCategoryId
        )
        .contentShape(Rectangle())
        .onTapGesture {
          store.selectedCategoryId = PromptStore.uncategorizedCategoryId
          store.selectedPromptId = store.visiblePrompts.first?.id
        }
        .tag(Optional(PromptStore.uncategorizedCategoryId))
        .contextMenu {
          Button("新建提示词") {
            store.selectedCategoryId = PromptStore.uncategorizedCategoryId
            store.addPrompt()
          }
        }

        ForEach(store.categories) { category in
          CategoryRow(
            category: category,
            symbol: category.symbol,
            colorHex: category.colorHex,
            count: store.prompts.filter { $0.categoryId == category.id }.count,
            canDelete: true,
            isSelected: store.selectedCategoryId == category.id,
            isEditing: editingCategoryId == category.id,
            renameAction: {
              editingCategoryId = category.id
            },
            commitRename: { name in
              renameCategory(category, to: name)
              editingCategoryId = nil
            },
            deleteAction: {
              deleteRequest = CategoryDeleteRequest(category: category)
            }
          )
            .contentShape(Rectangle())
            .onTapGesture {
              store.selectedCategoryId = category.id
              store.selectedPromptId = store.visiblePrompts.first?.id
            }
            .tag(Optional(category.id))
            .contextMenu {
              Button("在此分类新建提示词") {
                store.selectedCategoryId = category.id
                store.addPrompt(categoryId: category.id)
              }

              Button("重命名") {
                editingCategoryId = category.id
              }

              Divider()

              Button("删除分类", role: .destructive) {
                deleteRequest = CategoryDeleteRequest(category: category)
              }
            }
        }
      } header: {
        HStack {
          Text("提示词分类")
          Spacer()
          Button {
            editingCategoryId = store.addCategory()
          } label: {
            Image(systemName: "plus")
          }
          .buttonStyle(.plain)
          .help("新建分类")
        }
      }
    }
    .listStyle(.sidebar)
    .confirmationDialog(
      "删除分类？",
      isPresented: Binding(
        get: { deleteRequest != nil },
        set: { isPresented in
          if !isPresented {
            deleteRequest = nil
          }
        }
      ),
      titleVisibility: .visible
    ) {
      if let request = deleteRequest {
        Button("删除「\(request.category.name)」", role: .destructive) {
          store.deleteCategory(id: request.category.id)
          deleteRequest = nil
        }
      }
      Button("取消", role: .cancel) {}
    } message: {
      Text("这个分类会被删除，分类下的提示词会移动到「未分类」，不会删除提示词内容。")
    }
    .safeAreaInset(edge: .bottom) {
      VStack(alignment: .leading, spacing: 10) {
        Divider()
        HStack {
          Image(systemName: store.session == nil ? "icloud.slash" : "checkmark.icloud")
            .foregroundStyle(store.session == nil ? Color.secondary : Color.green)
          Text(store.syncMessage)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
      }
    }
  }

  private func renameCategory(_ category: PromptCategory, to rawName: String) {
    let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty, name != category.name else { return }
    var next = category
    next.name = name
    store.updateCategory(next)
  }
}

private struct CategoryRow: View {
  var category: PromptCategory?
  var title: String = "未分类"
  var symbol: String
  var colorHex: String
  var count: Int
  var canDelete: Bool
  var isSelected: Bool
  var isEditing: Bool = false
  var renameAction: () -> Void = {}
  var commitRename: (String) -> Void = { _ in }
  var deleteAction: () -> Void = {}
  @State private var draftName = ""
  @FocusState private var nameFocused: Bool

  var body: some View {
    HStack(spacing: 10) {
      Image(systemName: symbol)
        .foregroundStyle(Color(hex: colorHex))
        .frame(width: 18)

      VStack(alignment: .leading, spacing: 2) {
        if isEditing, let category {
          TextField("分类名称", text: $draftName)
            .textFieldStyle(.plain)
            .focused($nameFocused)
            .onSubmit {
              commitRename(draftName)
            }
            .onAppear {
              draftName = category.name
              nameFocused = true
            }
            .onChange(of: nameFocused) { _, focused in
              if !focused {
                commitRename(draftName)
              }
            }
        } else {
          Text(category?.name ?? title)
            .lineLimit(1)
        }
        Text("\(count) 条提示词")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer(minLength: 8)

      if canDelete {
        Button(action: renameAction) {
          Image(systemName: "pencil")
            .font(.caption)
            .foregroundStyle(isSelected ? Color.primary.opacity(0.7) : Color.secondary.opacity(0.75))
        }
        .buttonStyle(.borderless)
        .help("重命名分类")

        Button(role: .destructive, action: deleteAction) {
          Image(systemName: "trash")
            .font(.caption)
            .foregroundStyle(isSelected ? Color.primary.opacity(0.7) : Color.secondary.opacity(0.75))
        }
        .buttonStyle(.borderless)
        .help("删除分类")
      }
    }
    .padding(.vertical, 3)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

private struct CategoryDeleteRequest: Identifiable {
  var category: PromptCategory
  var id: UUID { category.id }
}
