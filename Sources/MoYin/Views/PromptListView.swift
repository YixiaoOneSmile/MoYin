import SwiftUI

struct PromptListView: View {
  @ObservedObject var store: PromptStore

  var body: some View {
    VStack(spacing: 0) {
      HeaderBand(
        title: store.selectedCategoryTitle,
        symbol: store.selectedCategorySymbol,
        colorHex: store.selectedCategoryColorHex,
        count: store.visiblePrompts.count
      )

      List(selection: $store.selectedPromptId) {
        ForEach(store.visiblePrompts) { prompt in
          PromptRow(prompt: prompt)
            .tag(Optional(prompt.id))
            .contextMenu {
              Button("复制提示词") { store.copyPrompt(prompt) }
              Button(prompt.isFavorite ? "取消收藏" : "收藏") {
                var next = prompt
                next.isFavorite.toggle()
                store.updatePrompt(next)
              }
              Divider()
              Button("删除", role: .destructive) {
                store.selectedPromptId = prompt.id
                store.deleteSelectedPrompt()
              }
            }
        }
      }
      .listStyle(.inset)
    }
  }
}

private struct HeaderBand: View {
  var title: String
  var symbol: String
  var colorHex: String
  var count: Int

  var body: some View {
    HStack(spacing: 14) {
      ZStack {
        RoundedRectangle(cornerRadius: 8)
          .fill(Color(hex: colorHex).opacity(0.18))
        Image(systemName: symbol)
          .foregroundStyle(Color(hex: colorHex))
      }
      .frame(width: 42, height: 42)

      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .font(.headline)
        Text("\(count) 条可用内容")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer()
    }
    .padding(16)
    .background(.regularMaterial)
  }
}

private struct PromptRow: View {
  var prompt: PromptItem

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(prompt.title)
          .font(.headline)
          .lineLimit(1)
        Spacer()
        if prompt.isFavorite {
          Image(systemName: "star.fill")
            .font(.caption)
            .foregroundStyle(.yellow)
        }
      }

      Text(prompt.content)
        .font(.callout)
        .foregroundStyle(.secondary)
        .lineLimit(3)

      HStack(spacing: 6) {
        ForEach(prompt.tags.prefix(3), id: \.self) { tag in
          Text(tag)
            .font(.caption2)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.quaternary, in: Capsule())
        }

        Spacer()

        Label("\(prompt.useCount)", systemImage: "doc.on.doc")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .padding(.vertical, 8)
  }
}
