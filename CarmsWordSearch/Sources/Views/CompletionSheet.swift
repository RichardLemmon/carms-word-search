import SwiftUI

struct CompletionSheet: View {
    let momsName: String
    let wordCount: Int
    let onNewPuzzleSameSubject: () -> Void
    let onChangeSubject: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Text("🎉 Great job, \(displayName) 🎉")
                .font(.largeTitle.weight(.bold))
                .multilineTextAlignment(.center)
            Text("You found all \(wordCount) words!")
                .font(.title2)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                Button(action: onNewPuzzleSameSubject) {
                    Text("New Puzzle\n(same subject)")
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 80)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)

                Button(action: onChangeSubject) {
                    Text("Change Subject")
                        .frame(maxWidth: .infinity, minHeight: 80)
                }
                .buttonStyle(.bordered)
                .controlSize(.extraLarge)
            }
            .padding(.horizontal, 20)
        }
        .padding(40)
    }

    private var displayName: String {
        let trimmed = momsName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "friend!" : trimmed + "!"
    }
}
