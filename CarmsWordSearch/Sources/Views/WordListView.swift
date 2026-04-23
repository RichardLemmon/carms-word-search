import SwiftUI

struct WordListView: View {
    @ObservedObject var state: GameState
    let columnCount: Int

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columnCount), spacing: 10) {
            ForEach(state.placements, id: \.word) { p in
                row(for: p)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func row(for p: WordPlacement) -> some View {
        let isFound = state.foundWords.contains(p.word)
        let isHinted = state.currentHint?.word == p.word
        let idx = state.colorIndex[p.word] ?? 0
        HStack(spacing: 8) {
            Circle()
                .fill(ColorPalette.color(forIndex: idx))
                .frame(width: 14, height: 14)
            Text(p.word)
                .font(.title3.weight(.semibold))
                .strikethrough(isFound)
                .foregroundStyle(isFound ? Color.secondary : Color.primary)
            Spacer()
            if isFound {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isHinted ? ColorPalette.color(forIndex: idx).opacity(0.35) : Color.clear)
                .animation(isHinted ? .easeInOut(duration: 1.0).repeatForever(autoreverses: true) : .default,
                           value: isHinted)
        )
        .opacity(isFound ? 0.6 : 1.0)
    }
}
