import SwiftUI

struct PromptEditorView: View {
  @ObservedObject var store: PromptStore
  @State private var draft: PromptItem
  @FocusState private var contentFocused: Bool

  init(store: PromptStore, prompt: PromptItem) {
    self.store = store
    _draft = State(initialValue: prompt)
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        topBar

        TextField("提示词标题", text: $draft.title)
          .font(.largeTitle.weight(.semibold))
          .textFieldStyle(.plain)

        VStack(alignment: .leading, spacing: 8) {
          Text("提示词正文")
            .font(.headline)
          TextEditor(text: $draft.content)
            .font(.system(.body, design: .monospaced))
            .scrollContentBackground(.hidden)
            .padding(12)
            .frame(minHeight: 260)
            .background(.background, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
              RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary)
            }
            .focused($contentFocused)
        }

        HStack(alignment: .top, spacing: 16) {
          VStack(alignment: .leading, spacing: 8) {
            Text("备注")
              .font(.headline)
            TextEditor(text: $draft.note)
              .frame(minHeight: 92)
              .scrollContentBackground(.hidden)
              .padding(10)
              .background(.background, in: RoundedRectangle(cornerRadius: 8))
              .overlay {
                RoundedRectangle(cornerRadius: 8)
                  .stroke(.quaternary)
              }
          }

          VStack(alignment: .leading, spacing: 8) {
            Text("标签")
              .font(.headline)
            TagEditor(tags: $draft.tags)
            Toggle("收藏到菜单栏", isOn: $draft.isFavorite)
            Picker("分类", selection: $draft.categoryId) {
              Text("无分类").tag(Optional<UUID>.none)
              ForEach(store.categories) { category in
                Text(category.name).tag(Optional(category.id))
              }
            }
          }
          .frame(width: 240)
        }
      }
      .padding(28)
    }
    .background {
      LinearGradient(
        colors: [Color(nsColor: .textBackgroundColor).opacity(0.96), Color(hex: "#7A6FF0").opacity(0.08)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    }
    .onChange(of: draft) { _, next in
      store.updatePrompt(next)
    }
    .onChange(of: store.selectedPromptId) { _, _ in
      if let prompt = store.selectedPrompt {
        draft = prompt
      }
    }
  }

  private var topBar: some View {
    HStack(spacing: 10) {
      Button {
        store.copyPrompt(draft)
      } label: {
        Label("复制", systemImage: "doc.on.doc")
      }
      .buttonStyle(.borderedProminent)

      Button {
        draft.isFavorite.toggle()
      } label: {
        Label(draft.isFavorite ? "已收藏" : "收藏", systemImage: draft.isFavorite ? "star.fill" : "star")
      }

      Button(role: .destructive) {
        store.deleteSelectedPrompt()
      } label: {
        Label("删除", systemImage: "trash")
      }

      Spacer()

      Text("复制 \(draft.useCount) 次")
        .font(.caption)
        .foregroundStyle(.secondary)
    }
  }
}

private struct TagEditor: View {
  @Binding var tags: [String]
  @State private var text = ""

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        TextField("输入标签", text: $text)
          .onSubmit(addTag)
        Button {
          addTag()
        } label: {
          Image(systemName: "plus")
        }
      }

      FlowLayout(spacing: 6) {
        ForEach(tags, id: \.self) { tag in
          Button {
            tags.removeAll { $0 == tag }
          } label: {
            Label(tag, systemImage: "xmark")
              .font(.caption)
          }
          .buttonStyle(.bordered)
          .controlSize(.small)
        }
      }
    }
  }

  private func addTag() {
    let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !value.isEmpty, !tags.contains(value) else { return }
    tags.append(value)
    text = ""
  }
}

private struct FlowLayout: Layout {
  var spacing: CGFloat = 8

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = proposal.width ?? 240
    var x: CGFloat = 0
    var y: CGFloat = 0
    var rowHeight: CGFloat = 0

    for view in subviews {
      let size = view.sizeThatFits(.unspecified)
      if x + size.width > width, x > 0 {
        x = 0
        y += rowHeight + spacing
        rowHeight = 0
      }
      x += size.width + spacing
      rowHeight = max(rowHeight, size.height)
    }

    return CGSize(width: width, height: y + rowHeight)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    var x = bounds.minX
    var y = bounds.minY
    var rowHeight: CGFloat = 0

    for view in subviews {
      let size = view.sizeThatFits(.unspecified)
      if x + size.width > bounds.maxX, x > bounds.minX {
        x = bounds.minX
        y += rowHeight + spacing
        rowHeight = 0
      }
      view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
      x += size.width + spacing
      rowHeight = max(rowHeight, size.height)
    }
  }
}
