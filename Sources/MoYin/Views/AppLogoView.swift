import AppKit
import SwiftUI

struct AppLogoView: View {
  var size: CGFloat = 88

  var body: some View {
    Group {
      if let image = Self.logoImage {
        Image(nsImage: image)
          .resizable()
          .scaledToFit()
      } else {
        Image(systemName: "text.quote")
          .font(.system(size: size * 0.48, weight: .semibold))
          .foregroundStyle(Color(hex: "#C75C5C"))
          .frame(width: size, height: size)
          .background(.regularMaterial, in: RoundedRectangle(cornerRadius: size * 0.2))
      }
    }
    .frame(width: size, height: size)
    .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
  }

  private static var logoImage: NSImage? {
    if let image = NSImage(named: "mo-yin-logo") {
      return image
    }
    guard let url = Bundle.module.url(forResource: "mo-yin-logo", withExtension: "png") else {
      return nil
    }
    return NSImage(contentsOf: url)
  }
}
