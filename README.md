# 墨引 MoYin

墨引是一个 macOS 原生提示词管理工具。它支持本地离线使用，也可以连接用户自己的 Supabase 项目实现云同步。

![墨引主界面](docs/screenshots/main-window.png)

## 功能

- 原生 SwiftUI 三栏界面：分类、提示词列表、编辑器
- macOS 菜单栏快速搜索、收藏、常用与一键复制
- 本地持久化：不登录也能长期保存提示词
- Supabase 云同步：用户配置自己的项目即可使用
- 登录态自动续期，密码可选保存到 macOS Keychain
- 内置「学术写作」分类和 15 条默认提示词
- 分类重命名、删除确认、未分类归档

## 本地运行

需要 macOS 14+ 和 Xcode Command Line Tools。

```bash
git clone https://github.com/YixiaoOneSmile/MoYin.git
cd MoYin
./script/build_and_run.sh
```

不配置 Supabase 也可以直接本地使用，数据会保存到：

```text
~/Library/Application Support/MoYin/local-library.json
```

## 配置 Supabase 云同步

每个用户都应该使用自己的 Supabase Project。不要共用作者的项目，也不要把 `service_role` key 放进客户端。

1. 在 Supabase 新建 Project。
2. 在本机安装或使用 Supabase CLI。
3. 推送数据库结构：

```bash
npx supabase link --project-ref <your-project-ref>
npx supabase db push
```

4. 在墨引的 Settings 中填入：

- Supabase Project URL，例如 `https://xxxx.supabase.co`
- Supabase publishable/anon key

5. 使用邮箱注册或登录。

## 数据表

数据库 migration 位于：

```text
supabase/migrations/202605050001_prompt_manager.sql
```

它会创建：

- `prompt_categories`
- `prompts`

并启用 RLS，确保用户只能访问自己的提示词。

## 默认提示词

内置默认库位于：

```text
Sources/MoYin/Resources/default-library.json
```

首次启动且没有本地数据时，应用会加载其中的「学术写作」分类和 15 条提示词。

## 安全说明

- 本地提示词保存为用户目录下的 JSON 文件。
- Supabase access/refresh token 存在本机偏好设置中，用于恢复登录态。
- 如果用户勾选保存密码，密码会存入 macOS Keychain。
- 仓库不会包含任何个人 Supabase 项目 ref、`.env`、`supabase/.temp` 或本地运行数据。

## License

MIT
