import SwiftUI

enum ColorPalette {
    /// SwiftUI mirror of WordPalette; order must match WordPalette.colors.
    static let swiftColors: [Color] = [
        Color(red: 1.00, green: 0.78, blue: 0.80),
        Color(red: 0.78, green: 0.91, blue: 1.00),
        Color(red: 0.80, green: 1.00, blue: 0.82),
        Color(red: 1.00, green: 0.95, blue: 0.70),
        Color(red: 0.95, green: 0.82, blue: 1.00),
        Color(red: 1.00, green: 0.87, blue: 0.72),
        Color(red: 0.80, green: 0.95, blue: 0.95),
        Color(red: 0.95, green: 0.90, blue: 0.80),
        Color(red: 0.90, green: 0.82, blue: 0.80),
        Color(red: 0.82, green: 0.90, blue: 0.80),
        Color(red: 0.88, green: 0.85, blue: 0.95),
        Color(red: 0.95, green: 0.88, blue: 0.82),
    ]

    static func color(forIndex i: Int) -> Color {
        swiftColors[i % swiftColors.count]
    }
}
