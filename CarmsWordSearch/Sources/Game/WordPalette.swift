import UIKit

/// Per-word palette used to color found words and idle-hint glows.
/// Twelve soft colors — index modulo count, so larger word lists wrap.
enum WordPalette {
    static let colors: [UIColor] = [
        UIColor(red: 1.00, green: 0.78, blue: 0.80, alpha: 1), // soft pink
        UIColor(red: 0.78, green: 0.91, blue: 1.00, alpha: 1), // sky blue
        UIColor(red: 0.80, green: 1.00, blue: 0.82, alpha: 1), // mint
        UIColor(red: 1.00, green: 0.95, blue: 0.70, alpha: 1), // pale yellow
        UIColor(red: 0.95, green: 0.82, blue: 1.00, alpha: 1), // lavender
        UIColor(red: 1.00, green: 0.87, blue: 0.72, alpha: 1), // peach
        UIColor(red: 0.80, green: 0.95, blue: 0.95, alpha: 1), // aqua
        UIColor(red: 0.95, green: 0.90, blue: 0.80, alpha: 1), // sand
        UIColor(red: 0.90, green: 0.82, blue: 0.80, alpha: 1), // rose
        UIColor(red: 0.82, green: 0.90, blue: 0.80, alpha: 1), // sage
        UIColor(red: 0.88, green: 0.85, blue: 0.95, alpha: 1), // mauve
        UIColor(red: 0.95, green: 0.88, blue: 0.82, alpha: 1), // almond
    ]

    static func color(forIndex i: Int) -> UIColor {
        colors[i % colors.count]
    }
}
