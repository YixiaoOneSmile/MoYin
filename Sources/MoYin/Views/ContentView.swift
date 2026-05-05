import SwiftUI

struct ContentView: View {
  @ObservedObject var store: PromptStore
  @Environment(\.openSettings) private var openSettings

  var body: some View {
    NavigationSplitView {
      SidebarView(store: store)
        .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 310)
    } content: {
      PromptListView(store: store)
        .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 460)
    } detail: {
      if let prompt = store.selectedPrompt {
        PromptEditorView(store: store, prompt: prompt)
      } else {
        EmptyStateView {
          store.addPrompt()
        }
      }
    }
    .searchable(text: $store.searchText, placement: .toolbar, prompt: "搜索标题、正文或标签")
    .toolbar {
      ToolbarItemGroup {
        Button {
          _ = store.addCategory()
        } label: {
          Label("新建分类", systemImage: "folder.badge.plus")
        }

        Button {
          store.addPrompt()
        } label: {
          Label("新建提示词", systemImage: "square.and.pencil")
        }

        Button {
          Task { await store.manualRefresh() }
        } label: {
          Label("同步", systemImage: store.isSyncing ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
        }

        Button {
          openSettings()
        } label: {
          Label("Supabase 设置", systemImage: "server.rack")
        }
      }
    }
  }
}
