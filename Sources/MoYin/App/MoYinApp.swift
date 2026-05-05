import AppKit
import SwiftUI

@main
struct MoYinApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
  @StateObject private var store = PromptStore()

  var body: some Scene {
    WindowGroup("墨引", id: "main") {
      ContentView(store: store)
        .frame(minWidth: 1080, minHeight: 680)
    }
    .commands {
      CommandGroup(after: .newItem) {
        Button("新建提示词") { store.addPrompt() }
          .keyboardShortcut("n", modifiers: [.command])

        Button("复制当前提示词") {
          if let prompt = store.selectedPrompt {
            store.copyPrompt(prompt)
          }
        }
        .keyboardShortcut("c", modifiers: [.command, .shift])
      }
    }

    MenuBarExtra("墨引", systemImage: "text.quote") {
      MenuBarQuickView(store: store)
    }
    .menuBarExtraStyle(.window)

    Settings {
      SupabaseSettingsView(store: store)
        .frame(width: 520)
        .padding(24)
    }
  }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
  }
}
