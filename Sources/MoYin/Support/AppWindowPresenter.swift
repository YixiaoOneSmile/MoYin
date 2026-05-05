import AppKit

enum AppWindowPresenter {
  static func activateMainWindow() -> Bool {
    let candidates = NSApp.windows.filter { window in
      window.title == "墨引"
    }

    guard let window = candidates.first else {
      return false
    }

    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
    if window.isMiniaturized {
      window.deminiaturize(nil)
    }
    window.makeKeyAndOrderFront(nil)
    return true
  }
}
