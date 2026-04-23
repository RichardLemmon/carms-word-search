import SwiftUI

enum BannerMessages {
    static let phrases: [String] = [
        "Great job!",
        "You got it!",
        "Nice find!",
        "Well done!",
        "Beautiful!",
        "Wonderful!",
        "There it is!",
        "Excellent!",
        "Lovely!",
        "Perfect!",
        "Yes!",
        "Way to go!",
    ]

    static func random() -> String {
        phrases.randomElement() ?? "Great job!"
    }
}

/// Short-lived encouraging banner shown when Mom finds a word. Tinted with the just-found
/// word's per-word color so the grid pill and the banner share a visual accent.
struct BannerView: View {
    let text: String
    let colorIndex: Int

    var body: some View {
        Text(text)
            .font(.title.weight(.bold))
            .foregroundStyle(Color.primary.opacity(0.85))
            .padding(.horizontal, 36)
            .padding(.vertical, 18)
            .background(
                Capsule()
                    .fill(ColorPalette.color(forIndex: colorIndex).opacity(0.9))
                    .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)
            )
    }
}
