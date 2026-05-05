import SwiftUI

struct MenuBarQuickView: View {
  @ObservedObject var store: PromptStore
  @Environment(\.openWindow) private var openWindow

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("墨引")
          .font(.title3.weight(.semibold))
        Text("菜单栏")
          .font(.caption)
          .foregroundStyle(.secondary)
        Spacer()
        Button {
          showMainWindow()
        } label: {
          Image(systemName: "arrow.up.left.and.arrow.down.right")
        }
        .buttonStyle(.borderless)
      }

      TextField("搜索提示词", text: $store.searchText)
        .textFieldStyle(.roundedBorder)

      ScrollView {
        VStack(alignment: .leading, spacing: 8) {
          let favorites = store.favoritePrompts
            .filter { $0.matches(store.searchText) }
            .prefix(5)
            .map { $0 }

          if !favorites.isEmpty {
            Text("收藏")
              .font(.caption.weight(.semibold))
              .foregroundStyle(.secondary)
            quickRows(favorites)
          }

          let frequent = store.frequentPrompts
            .filter { !$0.isFavorite }
            .filter { $0.matches(store.searchText) }
            .prefix(5)
            .map { $0 }

          if !frequent.isEmpty {
            Text("常用")
              .font(.caption.weight(.semibold))
              .foregroundStyle(.secondary)
              .padding(.top, favorites.isEmpty ? 0 : 4)
            quickRows(frequent)
          }

          let uncategorized = store.prompts
            .filter { $0.categoryId == nil }
            .filter { $0.matches(store.searchText) }
            .prefix(5)
            .map { $0 }

          if !uncategorized.isEmpty {
            Text("未分类")
              .font(.caption.weight(.semibold))
              .foregroundStyle(.secondary)
              .padding(.top, 4)
            quickRows(uncategorized)
          }

          ForEach(store.categories) { category in
            let values = store.prompts
              .filter { $0.categoryId == category.id }
              .filter { $0.matches(store.searchText) }
              .prefix(5)
              .map { $0 }

            if !values.isEmpty {
              Text(category.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
              quickRows(values)
            }
          }
        }
      }
      .frame(maxHeight: 390)

      Divider()

      HStack {
        Button("新建") {
          store.addPrompt()
          showMainWindow()
        }
        Button("同步") {
          Task { await store.manualRefresh() }
        }
        Spacer()
        Text(store.session == nil ? "未登录" : "已同步")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .padding(14)
    .frame(width: 380)
  }

  private func showMainWindow() {
    if !AppWindowPresenter.activateMainWindow() {
      openWindow(id: "main")
      NSApp.activate(ignoringOtherApps: true)
    }
  }

  private func quickRows(_ prompts: [PromptItem]) -> some View {
    ForEach(prompts) { prompt in
      Button {
        store.copyPrompt(prompt)
      } label: {
        HStack(spacing: 10) {
          Image(systemName: prompt.isFavorite ? "star.fill" : "doc.text")
            .foregroundStyle(prompt.isFavorite ? .yellow : .secondary)
            .frame(width: 18)
          VStack(alignment: .leading, spacing: 2) {
            Text(prompt.title)
              .lineLimit(1)
            Text(prompt.content)
              .font(.caption)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }
          Spacer()
          Image(systemName: "doc.on.doc")
            .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .padding(8)
      .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
    }
  }
}
