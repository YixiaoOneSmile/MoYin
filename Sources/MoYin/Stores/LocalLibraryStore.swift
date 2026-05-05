import Foundation

struct PromptLibrarySnapshot: Codable {
  var categories: [PromptCategory]
  var prompts: [PromptItem]
}

enum LocalLibraryStore {
  static func load() -> PromptLibrarySnapshot? {
    guard let data = try? Data(contentsOf: fileURL) else { return nil }
    return try? JSONDecoder().decode(PromptLibrarySnapshot.self, from: data)
  }

  static func loadDefaultLibrary() -> PromptLibrarySnapshot {
    guard let url = Bundle.module.url(forResource: "default-library", withExtension: "json"),
          let data = try? Data(contentsOf: url),
          let snapshot = try? JSONDecoder().decode(PromptLibrarySnapshot.self, from: data) else {
      let categories = PromptCategory.samples
      return PromptLibrarySnapshot(categories: categories, prompts: PromptItem.samples(categories: categories))
    }

    return snapshot
  }

  static func save(categories: [PromptCategory], prompts: [PromptItem]) {
    let snapshot = PromptLibrarySnapshot(categories: categories, prompts: prompts)
    do {
      try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
      let data = try JSONEncoder().encode(snapshot)
      try data.write(to: fileURL, options: [.atomic])
    } catch {
      NSLog("Failed to save local prompt library: \(error.localizedDescription)")
    }
  }

  private static var directoryURL: URL {
    let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
    return base.appendingPathComponent("MoYin", isDirectory: true)
  }

  private static var fileURL: URL {
    directoryURL.appendingPathComponent("local-library.json")
  }
}
