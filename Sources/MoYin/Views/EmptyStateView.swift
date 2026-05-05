import SwiftUI

struct EmptyStateView: View {
  var action: () -> Void

  var body: some View {
    VStack(spacing: 22) {
      InkIllustration()
        .frame(width: 260, height: 190)

      VStack(spacing: 8) {
        Text("让好提示词有处安放")
          .font(.title2.weight(.semibold))
        Text("选择一个分类，或新建你的第一条提示词。")
          .foregroundStyle(.secondary)
      }

      Button(action: action) {
        Label("新建提示词", systemImage: "square.and.pencil")
      }
      .buttonStyle(.borderedProminent)
      .controlSize(.large)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      LinearGradient(
        colors: [Color(hex: "#E35D5B").opacity(0.08), Color(hex: "#4D7CFE").opacity(0.08), Color.clear],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    }
  }
}

struct InkIllustration: View {
  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 8)
        .fill(.regularMaterial)
        .overlay {
          RoundedRectangle(cornerRadius: 8).stroke(.quaternary)
        }
        .rotationEffect(.degrees(-2))

      ForEach(0..<5) { index in
        RoundedRectangle(cornerRadius: 3)
          .fill(index == 0 ? Color(hex: "#C75C5C") : Color.primary.opacity(0.13))
          .frame(width: CGFloat(150 - index * 14), height: 9)
          .offset(x: -8, y: CGFloat(-48 + index * 22))
      }

      Circle()
        .fill(Color(hex: "#3A9B75").opacity(0.22))
        .frame(width: 84, height: 84)
        .offset(x: 84, y: 42)

      Image(systemName: "text.quote")
        .font(.system(size: 44, weight: .semibold))
        .foregroundStyle(Color(hex: "#4D7CFE"))
        .offset(x: 76, y: 34)
    }
  }
}
