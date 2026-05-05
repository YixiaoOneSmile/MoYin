import Foundation

struct SupabaseConfiguration: Codable, Equatable {
  var projectURL: String
  var anonKey: String

  static let defaultCloud = SupabaseConfiguration(
    projectURL: "",
    anonKey: ""
  )

  var isComplete: Bool {
    URL(string: projectURL) != nil && !anonKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }
}

enum SupabaseError: LocalizedError {
  case missingConfiguration
  case invalidURL
  case emailConfirmationRequired
  case sessionExpired
  case requestFailed(Int, String)

  var errorDescription: String? {
    switch self {
    case .missingConfiguration:
      "还没有配置 Supabase URL 和 anon key。"
    case .invalidURL:
      "Supabase URL 格式不正确。"
    case .emailConfirmationRequired:
      "注册已提交。请先打开 Supabase 发送的邮箱确认邮件，然后再登录。"
    case .sessionExpired:
      "登录状态已过期，请重新登录。"
    case .requestFailed(let code, let body):
      "Supabase 请求失败（\(code)）：\(body)"
    }
  }
}

final class SupabaseClient {
  private var configuration: SupabaseConfiguration?
  private let decoder = JSONDecoder()
  private let encoder = JSONEncoder()

  init(configuration: SupabaseConfiguration?) {
    self.configuration = configuration
  }

  func update(configuration: SupabaseConfiguration?) {
    self.configuration = configuration
  }

  func signIn(email: String, password: String) async throws -> SupabaseSession {
    try await auth(path: "/auth/v1/token?grant_type=password", body: ["email": email, "password": password])
  }

  func signUp(email: String, password: String) async throws -> SupabaseSession {
    do {
      return try await auth(path: "/auth/v1/signup", body: ["email": email, "password": password])
    } catch let error as DecodingError {
      if case .keyNotFound = error {
        throw SupabaseError.emailConfirmationRequired
      }
      throw error
    }
  }

  func refreshSession(refreshToken: String) async throws -> SupabaseSession {
    try await auth(path: "/auth/v1/token?grant_type=refresh_token", body: ["refresh_token": refreshToken])
  }

  func fetchCategories(session: SupabaseSession) async throws -> [PromptCategory] {
    var request = try request(path: "/rest/v1/prompt_categories?select=*&order=sort_order.asc", method: "GET", session: session)
    request.setValue("return=representation", forHTTPHeaderField: "Prefer")
    return try await send(request)
  }

  func fetchPrompts(session: SupabaseSession) async throws -> [PromptItem] {
    let request = try request(path: "/rest/v1/prompts?select=*&order=updated_at.desc", method: "GET", session: session)
    return try await send(request)
  }

  func upsertCategory(_ category: PromptCategory, session: SupabaseSession) async throws -> PromptCategory {
    var request = try request(path: "/rest/v1/prompt_categories?on_conflict=id", method: "POST", session: session)
    request.setValue("resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
    request.httpBody = try encoder.encode([category])
    let values: [PromptCategory] = try await send(request)
    return values.first ?? category
  }

  func upsertCategories(_ categories: [PromptCategory], session: SupabaseSession) async throws -> [PromptCategory] {
    guard !categories.isEmpty else { return [] }
    var request = try request(path: "/rest/v1/prompt_categories?on_conflict=id", method: "POST", session: session)
    request.setValue("resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
    request.httpBody = try encoder.encode(categories)
    return try await send(request)
  }

  func upsertPrompt(_ prompt: PromptItem, session: SupabaseSession) async throws -> PromptItem {
    var request = try request(path: "/rest/v1/prompts?on_conflict=id", method: "POST", session: session)
    request.setValue("resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
    request.httpBody = try encoder.encode([prompt])
    let values: [PromptItem] = try await send(request)
    return values.first ?? prompt
  }

  func upsertPrompts(_ prompts: [PromptItem], session: SupabaseSession) async throws -> [PromptItem] {
    guard !prompts.isEmpty else { return [] }
    var request = try request(path: "/rest/v1/prompts?on_conflict=id", method: "POST", session: session)
    request.setValue("resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
    request.httpBody = try encoder.encode(prompts)
    return try await send(request)
  }

  func deleteCategory(id: UUID, session: SupabaseSession) async throws {
    let request = try request(path: "/rest/v1/prompt_categories?id=eq.\(id.uuidString)", method: "DELETE", session: session)
    let _: EmptyResponse = try await send(request, allowsEmptyBody: true)
  }

  func deletePrompt(id: UUID, session: SupabaseSession) async throws {
    let request = try request(path: "/rest/v1/prompts?id=eq.\(id.uuidString)", method: "DELETE", session: session)
    let _: EmptyResponse = try await send(request, allowsEmptyBody: true)
  }

  private func auth(path: String, body: [String: String]) async throws -> SupabaseSession {
    var request = try request(path: path, method: "POST", session: nil)
    request.httpBody = try JSONSerialization.data(withJSONObject: body)
    return try await send(request)
  }

  private func request(path: String, method: String, session: SupabaseSession?) throws -> URLRequest {
    guard let configuration, configuration.isComplete else { throw SupabaseError.missingConfiguration }
    guard let base = URL(string: configuration.projectURL), let url = URL(string: path, relativeTo: base) else {
      throw SupabaseError.invalidURL
    }

    var request = URLRequest(url: url)
    request.httpMethod = method
    request.setValue(configuration.anonKey, forHTTPHeaderField: "apikey")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    if let token = session?.accessToken {
      request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    } else {
      request.setValue("Bearer \(configuration.anonKey)", forHTTPHeaderField: "Authorization")
    }

    return request
  }

  private func send<T: Decodable>(_ request: URLRequest, allowsEmptyBody: Bool = false) async throws -> T {
    let (data, response) = try await URLSession.shared.data(for: request)
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0

    guard (200..<300).contains(status) else {
      let body = String(data: data, encoding: .utf8) ?? ""
      throw SupabaseError.requestFailed(status, body)
    }

    if allowsEmptyBody, data.isEmpty {
      return EmptyResponse() as! T
    }

    return try decoder.decode(T.self, from: data)
  }
}

struct EmptyResponse: Decodable {}
