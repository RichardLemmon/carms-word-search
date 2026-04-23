import SwiftUI

struct SubjectTile: View {
    let subject: Subject
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Text(emoji(for: subject))
                    .font(.system(size: 56))
                Text(subject.name.uppercased())
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.primary)
                if subject.isCustom {
                    Text("❤")
                        .font(.title3)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 180)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(white: 0.98))
                    .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
    }

    private func emoji(for s: Subject) -> String {
        switch s.id {
        case "animals":  return "🦁"
        case "birds":    return "🦅"
        case "states":   return "🗺️"
        case "recipes":  return "🍞"
        case "flowers":  return "🌹"
        case "fruits":   return "🍎"
        case "holidays": return "🎉"
        case "colors":   return "🎨"
        case "weather":  return "☀️"
        case "music":    return "🎵"
        default:         return s.isCustom ? "❤" : "✨"
        }
    }
}
