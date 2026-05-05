import Foundation

@MainActor
final class PromptStore: ObservableObject {
  static let uncategorizedCategoryId = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

  @Published var categories: [PromptCategory]
  @Published var prompts: [PromptItem]
  @Published var selectedCategoryId: UUID?
  @Published var selectedPromptId: UUID?
  @Published var searchText = ""
  @Published var session: SupabaseSession?
  @Published var syncMessage = "本地示例数据已就绪"
  @Published var isSyncing = false

  private let client: SupabaseClient
  private let defaults: UserDefaults
  var configuration: SupabaseConfiguration {
    Self.loadConfiguration(defaults: defaults) ?? .defaultCloud
  }

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    client = SupabaseClient(configuration: Self.loadConfiguration(defaults: defaults) ?? .defaultCloud)
    let local = LocalLibraryStore.load()
    let defaultLibrary = LocalLibraryStore.loadDefaultLibrary()
    let sampleCategories = local?.categories ?? defaultLibrary.categories
    let samplePrompts = local?.prompts ?? defaultLibrary.prompts
    let hasLocalLibrary = local != nil
    categories = sampleCategories
    prompts = samplePrompts
    selectedCategoryId = Self.uncategorizedCategoryId
    selectedPromptId = nil
    session = Self.loadSession(defaults: defaults)
    if let session {
      syncMessage = "已恢复登录状态：\(session.email ?? "云同步账号")"
    } else {
      syncMessage = hasLocalLibrary ? "已载入本地提示词库" : "本地示例数据已就绪"
    }
  }

  var selectedCategory: PromptCategory? {
    categories.first { $0.id == selectedCategoryId }
  }

  var selectedCategoryTitle: String {
    selectedCategoryId == Self.uncategorizedCategoryId ? "未分类" : selectedCategory?.name ?? "提示词"
  }

  var selectedCategorySymbol: String {
    selectedCategoryId == Self.uncategorizedCategoryId ? "tray" : selectedCategory?.symbol ?? "text.quote"
  }

  var selectedCategoryColorHex: String {
    selectedCategoryId == Self.uncategorizedCategoryId ? "#6B7280" : selectedCategory?.colorHex ?? "#7A6FF0"
  }

  var selectedPrompt: PromptItem? {
    prompts.first { $0.id == selectedPromptId }
  }

  var visiblePrompts: [PromptItem] {
    prompts
      .filter { prompt in
        if selectedCategoryId == Self.uncategorizedCategoryId {
          return prompt.categoryId == nil
        }
        return prompt.categoryId == selectedCategoryId
      }
      .filter { $0.matches(searchText) }
      .sorted {
        if $0.isFavorite != $1.isFavorite { return $0.isFavorite && !$1.isFavorite }
        return $0.title.localizedCompare($1.title) == .orderedAscending
      }
  }

  var favoritePrompts: [PromptItem] {
    prompts.filter(\.isFavorite).sorted { $0.useCount > $1.useCount }
  }

  var frequentPrompts: [PromptItem] {
    prompts.filter { $0.useCount > 0 }.sorted { $0.useCount > $1.useCount }
  }

  func updateConfiguration(_ configuration: SupabaseConfiguration) {
    client.update(configuration: configuration)
    if let data = try? JSONEncoder().encode(configuration) {
      defaults.set(data, forKey: "supabaseConfiguration")
    }
    syncMessage = "Supabase 配置已保存"
  }

  func signIn(email: String, password: String, mode: AuthMode, rememberPassword: Bool = false) async {
    await runSyncing {
      let next = try await (mode == .signIn ? client.signIn(email: email, password: password) : client.signUp(email: email, password: password))
      session = next
      saveSession(next)
      defaults.set(email, forKey: "lastLoginEmail")
      if rememberPassword {
        KeychainPasswordStore.save(password: password, account: email)
      } else {
        KeychainPasswordStore.delete(account: email)
      }
      syncMessage = mode == .signIn ? "已登录 \(next.email ?? email)" : "已注册，请按 Supabase 邮件设置确认邮箱"
      try await mergeLocalLibraryIntoCloud(session: next)
    }
  }

  func signOut() {
    let email = session?.email
    session = nil
    defaults.removeObject(forKey: "supabaseSession")
    if let email, !defaults.bool(forKey: "rememberPassword") {
      KeychainPasswordStore.delete(account: email)
    }
    syncMessage = "已退出云同步，仍可使用本地示例"
  }

  func refresh() async throws {
    let session = try await validSession()
    let remoteCategories = try await client.fetchCategories(session: session)
    let remotePrompts = try await client.fetchPrompts(session: session)
    categories = remoteCategories
    prompts = remotePrompts
    selectedCategoryId = Self.uncategorizedCategoryId
    selectedPromptId = visiblePrompts.first?.id
    saveLocalLibrary()
    syncMessage = "已从 Supabase 同步 \(prompts.count) 条提示词"
  }

  func manualRefresh() async {
    await runSyncing {
      try await refresh()
    }
  }

  @discardableResult
  func addCategory() -> UUID {
    let category = PromptCategory(
      id: UUID(),
      userId: session?.userId,
      name: "新分类",
      symbol: "folder",
      colorHex: "#7A6FF0",
      sortOrder: categories.count
    )
    categories.append(category)
    selectedCategoryId = category.id
    saveLocalLibrary()
    Task { await persistCategory(category) }
    return category.id
  }

  func updateCategory(_ category: PromptCategory) {
    guard let index = categories.firstIndex(where: { $0.id == category.id }) else { return }
    categories[index] = category
    saveLocalLibrary()
    Task { await persistCategory(category) }
  }

  func deleteCategory(id: UUID) {
    guard id != Self.uncategorizedCategoryId else { return }
    categories.removeAll { $0.id == id }
    for index in prompts.indices where prompts[index].categoryId == id {
      prompts[index].categoryId = nil
    }
    selectedCategoryId = Self.uncategorizedCategoryId
    selectedPromptId = visiblePrompts.first?.id
    saveLocalLibrary()
    Task {
      guard let session = try? await validSession() else { return }
      try? await client.deleteCategory(id: id, session: session)
    }
  }

  func addPrompt(categoryId: UUID? = nil) {
    let prompt = PromptItem(
      id: UUID(),
      userId: session?.userId,
      categoryId: categoryId,
      title: "未命名提示词",
      content: "请在这里写下你的提示词。\n\n{{input}}",
      note: "",
      tags: [],
      isFavorite: false,
      useCount: 0
    )
    prompts.insert(prompt, at: 0)
    selectedPromptId = prompt.id
    saveLocalLibrary()
    Task { await persistPrompt(prompt) }
  }

  func updatePrompt(_ prompt: PromptItem) {
    guard let index = prompts.firstIndex(where: { $0.id == prompt.id }) else { return }
    prompts[index] = prompt
    saveLocalLibrary()
    Task { await persistPrompt(prompt) }
  }

  func deleteSelectedPrompt() {
    guard let id = selectedPromptId else { return }
    prompts.removeAll { $0.id == id }
    selectedPromptId = visiblePrompts.first?.id
    saveLocalLibrary()
    Task {
      guard let session = try? await validSession() else { return }
      try? await client.deletePrompt(id: id, session: session)
    }
  }

  func copyPrompt(_ prompt: PromptItem) {
    Pasteboard.copy(prompt.content)
    if let index = prompts.firstIndex(where: { $0.id == prompt.id }) {
      prompts[index].useCount += 1
      saveLocalLibrary()
      Task { await persistPrompt(prompts[index]) }
    }
    syncMessage = "已复制「\(prompt.title)」"
  }

  private func persistCategory(_ category: PromptCategory) async {
    guard let session = try? await validSession() else { return }
    await runSyncing {
      let saved = try await client.upsertCategory(category, session: session)
      if let index = categories.firstIndex(where: { $0.id == saved.id }) {
        categories[index] = saved
      }
      saveLocalLibrary()
      syncMessage = "分类已同步"
    }
  }

  private func persistPrompt(_ prompt: PromptItem) async {
    guard let session = try? await validSession() else { return }
    await runSyncing {
      let saved = try await client.upsertPrompt(prompt, session: session)
      if let index = prompts.firstIndex(where: { $0.id == saved.id }) {
        prompts[index] = saved
      }
      saveLocalLibrary()
      syncMessage = "提示词已同步"
    }
  }

  private func mergeLocalLibraryIntoCloud(session: SupabaseSession) async throws {
    let localCategories = categories.map { category in
      var next = category
      next.userId = session.userId
      return next
    }
    let localPrompts = prompts.map { prompt in
      var next = prompt
      next.userId = session.userId
      return next
    }

    _ = try await client.upsertCategories(localCategories, session: session)
    _ = try await client.upsertPrompts(localPrompts, session: session)

    let remoteCategories = try await client.fetchCategories(session: session)
    let remotePrompts = try await client.fetchPrompts(session: session)
    categories = mergeCategories(localCategories, remoteCategories)
    prompts = mergePrompts(localPrompts, remotePrompts)
    selectedCategoryId = Self.uncategorizedCategoryId
    selectedPromptId = visiblePrompts.first?.id
    saveLocalLibrary()
    syncMessage = "已合并本地与云端，共 \(prompts.count) 条提示词"
  }

  private func mergeCategories(_ local: [PromptCategory], _ remote: [PromptCategory]) -> [PromptCategory] {
    var values: [UUID: PromptCategory] = [:]
    for category in local {
      values[category.id] = category
    }
    for category in remote {
      values[category.id] = category
    }
    return Array(values.values)
      .sorted {
        if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
        return $0.name.localizedCompare($1.name) == .orderedAscending
      }
  }

  private func mergePrompts(_ local: [PromptItem], _ remote: [PromptItem]) -> [PromptItem] {
    var values: [UUID: PromptItem] = [:]
    for prompt in local {
      values[prompt.id] = prompt
    }
    for prompt in remote {
      values[prompt.id] = prompt
    }
    return Array(values.values)
      .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
  }

  private func saveLocalLibrary() {
    LocalLibraryStore.save(categories: categories, prompts: prompts)
  }

  private func runSyncing(_ operation: () async throws -> Void) async {
    isSyncing = true
    defer { isSyncing = false }

    do {
      try await operation()
    } catch {
      syncMessage = error.localizedDescription
    }
  }

  private func saveSession(_ session: SupabaseSession) {
    if let data = try? JSONEncoder().encode(session) {
      defaults.set(data, forKey: "supabaseSession")
    }
  }

  private func validSession() async throws -> SupabaseSession {
    guard let current = session else { throw SupabaseError.missingConfiguration }
    guard current.needsRefresh else { return current }
    guard let refreshToken = current.refreshToken else {
      session = nil
      defaults.removeObject(forKey: "supabaseSession")
      throw SupabaseError.sessionExpired
    }

    do {
      let next = try await client.refreshSession(refreshToken: refreshToken)
      session = next
      saveSession(next)
      syncMessage = "登录状态已自动续期"
      return next
    } catch {
      session = nil
      defaults.removeObject(forKey: "supabaseSession")
      throw SupabaseError.sessionExpired
    }
  }

  private static func loadConfiguration(defaults: UserDefaults) -> SupabaseConfiguration? {
    guard let data = defaults.data(forKey: "supabaseConfiguration") else { return nil }
    return try? JSONDecoder().decode(SupabaseConfiguration.self, from: data)
  }

  private static func loadSession(defaults: UserDefaults) -> SupabaseSession? {
    guard let data = defaults.data(forKey: "supabaseSession") else { return nil }
    return try? JSONDecoder().decode(SupabaseSession.self, from: data)
  }
}

enum AuthMode: String, CaseIterable, Identifiable {
  case signIn = "登录"
  case signUp = "注册"

  var id: String { rawValue }
}
