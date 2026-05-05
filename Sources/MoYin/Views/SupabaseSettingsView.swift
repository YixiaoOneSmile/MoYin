import SwiftUI

struct SupabaseSettingsView: View {
  @ObservedObject var store: PromptStore
  @AppStorage("settingsProjectURL") private var projectURL = ""
  @AppStorage("settingsAnonKey") private var anonKey = ""
  @AppStorage("rememberPassword") private var rememberPassword = false
  @AppStorage("lastLoginEmail") private var lastLoginEmail = ""
  @State private var email = ""
  @State private var password = ""
  @State private var mode: AuthMode = .signIn

  var body: some View {
    VStack(alignment: .leading, spacing: 22) {
      HStack(alignment: .top, spacing: 16) {
        AppLogoView(size: 88)
        VStack(alignment: .leading, spacing: 6) {
          Text("墨引云同步")
            .font(.title2.weight(.semibold))
          Text("连接新的 Supabase Project 后，提示词会按账号隔离保存。")
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
      }

      GroupBox("Supabase 项目") {
        VStack(alignment: .leading, spacing: 12) {
          TextField("https://xxxx.supabase.co", text: $projectURL)
          SecureField("anon key", text: $anonKey)
          Button {
            let configuration = SupabaseConfiguration(projectURL: projectURL, anonKey: anonKey)
            store.updateConfiguration(configuration)
          } label: {
            Label("保存配置", systemImage: "checkmark.circle")
          }
        }
        .padding(.top, 4)
      }

      GroupBox("账号") {
        VStack(alignment: .leading, spacing: 12) {
          Picker("", selection: $mode) {
            ForEach(AuthMode.allCases) { value in
              Text(value.rawValue).tag(value)
            }
          }
          .pickerStyle(.segmented)

          TextField("邮箱", text: $email)
          SecureField("密码", text: $password)
          Toggle("在本机钥匙串中保存密码", isOn: $rememberPassword)

          HStack {
            Button {
              Task { await store.signIn(email: email, password: password, mode: mode, rememberPassword: rememberPassword) }
            } label: {
              Label(mode.rawValue, systemImage: "person.crop.circle.badge.checkmark")
            }
            .buttonStyle(.borderedProminent)

            if store.session != nil {
              Button("退出登录") {
                store.signOut()
              }
            }
          }
        }
        .padding(.top, 4)
      }

      Text(store.syncMessage)
        .font(.caption)
        .foregroundStyle(.secondary)
    }
    .onAppear {
      if projectURL.isEmpty {
        projectURL = store.configuration.projectURL
      }
      if anonKey.isEmpty {
        anonKey = store.configuration.anonKey
      }
      if email.isEmpty {
        email = store.session?.email ?? lastLoginEmail
      }
      if rememberPassword, !email.isEmpty, password.isEmpty {
        password = KeychainPasswordStore.load(account: email) ?? ""
      }
    }
    .onChange(of: email) { _, nextEmail in
      lastLoginEmail = nextEmail
      if rememberPassword {
        password = KeychainPasswordStore.load(account: nextEmail) ?? password
      }
    }
    .onChange(of: rememberPassword) { _, enabled in
      guard !enabled, !email.isEmpty else { return }
      KeychainPasswordStore.delete(account: email)
      password = ""
    }
  }
}
