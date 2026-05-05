import Foundation

struct PromptCategory: Identifiable, Codable, Hashable {
  var id: UUID
  var userId: UUID?
  var name: String
  var symbol: String
  var colorHex: String
  var sortOrder: Int
  var createdAt: String?
  var updatedAt: String?

  enum CodingKeys: String, CodingKey {
    case id
    case userId = "user_id"
    case name
    case symbol
    case colorHex = "color_hex"
    case sortOrder = "sort_order"
    case createdAt = "created_at"
    case updatedAt = "updated_at"
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encodeNilOrValue(userId, forKey: .userId)
    try container.encode(name, forKey: .name)
    try container.encode(symbol, forKey: .symbol)
    try container.encode(colorHex, forKey: .colorHex)
    try container.encode(sortOrder, forKey: .sortOrder)
  }
}

struct PromptItem: Identifiable, Codable, Hashable {
  var id: UUID
  var userId: UUID?
  var categoryId: UUID?
  var title: String
  var content: String
  var note: String
  var tags: [String]
  var isFavorite: Bool
  var useCount: Int
  var createdAt: String?
  var updatedAt: String?

  enum CodingKeys: String, CodingKey {
    case id
    case userId = "user_id"
    case categoryId = "category_id"
    case title
    case content
    case note
    case tags
    case isFavorite = "is_favorite"
    case useCount = "use_count"
    case createdAt = "created_at"
    case updatedAt = "updated_at"
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encodeNilOrValue(userId, forKey: .userId)
    try container.encodeNilOrValue(categoryId, forKey: .categoryId)
    try container.encode(title, forKey: .title)
    try container.encode(content, forKey: .content)
    try container.encode(note, forKey: .note)
    try container.encode(tags, forKey: .tags)
    try container.encode(isFavorite, forKey: .isFavorite)
    try container.encode(useCount, forKey: .useCount)
  }
}

struct SupabaseSession: Codable, Equatable {
  var accessToken: String
  var refreshToken: String?
  var userId: UUID?
  var email: String?
  var expiresAt: Date?

  enum CodingKeys: String, CodingKey {
    case accessToken = "access_token"
    case refreshToken = "refresh_token"
    case expiresIn = "expires_in"
    case expiresAt = "expires_at"
    case user
  }

  enum StoredKeys: String, CodingKey {
    case accessToken
    case refreshToken
    case userId
    case email
    case expiresAt
  }

  enum UserKeys: String, CodingKey {
    case id
    case email
  }

  init(accessToken: String, refreshToken: String?, userId: UUID?, email: String?, expiresAt: Date? = nil) {
    self.accessToken = accessToken
    self.refreshToken = refreshToken
    self.userId = userId
    self.email = email
    self.expiresAt = expiresAt
  }

  init(from decoder: Decoder) throws {
    if let stored = try? decoder.container(keyedBy: StoredKeys.self),
       let storedAccessToken = try? stored.decode(String.self, forKey: .accessToken) {
      accessToken = storedAccessToken
      refreshToken = try stored.decodeIfPresent(String.self, forKey: .refreshToken)
      userId = try stored.decodeIfPresent(UUID.self, forKey: .userId)
      email = try stored.decodeIfPresent(String.self, forKey: .email)
      expiresAt = try stored.decodeIfPresent(Date.self, forKey: .expiresAt)
      return
    }

    let api = try decoder.container(keyedBy: CodingKeys.self)
    accessToken = try api.decode(String.self, forKey: .accessToken)
    refreshToken = try api.decodeIfPresent(String.self, forKey: .refreshToken)
    if let timestamp = try api.decodeIfPresent(TimeInterval.self, forKey: .expiresAt) {
      expiresAt = Date(timeIntervalSince1970: timestamp)
    } else if let seconds = try api.decodeIfPresent(TimeInterval.self, forKey: .expiresIn) {
      expiresAt = Date().addingTimeInterval(seconds)
    } else {
      expiresAt = nil
    }

    if let user = try? api.nestedContainer(keyedBy: UserKeys.self, forKey: .user) {
      let rawId = try user.decodeIfPresent(String.self, forKey: .id)
      userId = rawId.flatMap(UUID.init(uuidString:))
      email = try user.decodeIfPresent(String.self, forKey: .email)
    } else {
      userId = nil
      email = nil
    }
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: StoredKeys.self)
    try container.encode(accessToken, forKey: .accessToken)
    try container.encodeIfPresent(refreshToken, forKey: .refreshToken)
    try container.encodeIfPresent(userId, forKey: .userId)
    try container.encodeIfPresent(email, forKey: .email)
    try container.encodeIfPresent(expiresAt, forKey: .expiresAt)
  }

  var needsRefresh: Bool {
    guard let expiresAt else { return false }
    return expiresAt <= Date().addingTimeInterval(120)
  }
}

extension PromptCategory {
  static let samples: [PromptCategory] = [
    PromptCategory(id: UUID(), userId: nil, name: "写作润色", symbol: "pencil.and.outline", colorHex: "#C75C5C", sortOrder: 0),
    PromptCategory(id: UUID(), userId: nil, name: "代码助手", symbol: "curlybraces", colorHex: "#4D7CFE", sortOrder: 1),
    PromptCategory(id: UUID(), userId: nil, name: "研究分析", symbol: "sparkle.magnifyingglass", colorHex: "#3A9B75", sortOrder: 2)
  ]
}

extension PromptItem {
  static func samples(categories: [PromptCategory]) -> [PromptItem] {
    [
      PromptItem(
        id: UUID(),
        userId: nil,
        categoryId: categories[safe: 0]?.id,
        title: "把草稿改成清晰、有节奏的中文",
        content: "请把下面这段文字改写成清晰、自然、有节奏的中文。保留原意，减少口语重复，让表达更像一篇成熟的产品说明：\n\n{{text}}",
        note: "适合公众号、方案、产品页的初稿打磨。",
        tags: ["写作", "润色"],
        isFavorite: true,
        useCount: 8
      ),
      PromptItem(
        id: UUID(),
        userId: nil,
        categoryId: categories[safe: 1]?.id,
        title: "代码评审：优先找真实风险",
        content: "你是一名资深工程师。请审查下面的代码变更，只列出会导致 bug、回归、安全问题、性能问题或缺失测试的发现。按严重程度排序，并给出文件和行号：\n\n{{diff}}",
        note: "用于 PR review，不做泛泛风格建议。",
        tags: ["代码", "Review"],
        isFavorite: true,
        useCount: 15
      ),
      PromptItem(
        id: UUID(),
        userId: nil,
        categoryId: categories[safe: 2]?.id,
        title: "把资料整理成决策摘要",
        content: "请阅读下面的资料，输出一份决策摘要：背景、关键事实、可选方案、推荐选择、风险与下一步。语气务实，不要夸张：\n\n{{material}}",
        note: "适合会议前快速吸收资料。",
        tags: ["研究", "摘要"],
        isFavorite: false,
        useCount: 4
      )
    ]
  }
}

private extension KeyedEncodingContainer {
  mutating func encodeNilOrValue<T: Encodable>(_ value: T?, forKey key: Key) throws {
    if let value {
      try encode(value, forKey: key)
    } else {
      try encodeNil(forKey: key)
    }
  }
}
