import SwiftUI

extension Color {
  init(hex: String) {
    let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    var value: UInt64 = 0
    Scanner(string: clean).scanHexInt64(&value)

    let red: Double
    let green: Double
    let blue: Double

    switch clean.count {
    case 6:
      red = Double((value >> 16) & 0xff) / 255
      green = Double((value >> 8) & 0xff) / 255
      blue = Double(value & 0xff) / 255
    default:
      red = 0.36
      green = 0.42
      blue = 0.70
    }

    self.init(red: red, green: green, blue: blue)
  }
}
