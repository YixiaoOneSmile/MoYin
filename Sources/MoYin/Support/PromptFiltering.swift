import Foundation

extension PromptItem {
  func matches(_ query: String) -> Bool {
    let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !normalized.isEmpty else { return true }
    let haystack = ([title, content, note] + tags).joined(separator: " ").lowercased()
    return haystack.contains(normalized.lowercased())
  }
}
