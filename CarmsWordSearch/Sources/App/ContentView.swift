import SwiftUI

struct ContentView: View {
    @StateObject private var settings = AppSettings()
    @StateObject private var state = GameState()
    @State private var customSubjects: [Subject] = []
    @State private var bundledSubjects: [Subject] = []
    @State private var mode: Mode = .start
    @State private var loadError: String?

    enum Mode { case start, game }

    var body: some View {
        Group {
            if let err = loadError {
                VStack(spacing: 16) {
                    Text("Couldn't load subjects")
                        .font(.title)
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else {
                switch mode {
                case .start:
                    StartScreen(
                        settings: settings,
                        subjects: allSubjects,
                        onPick: start(with:)
                    )
                case .game:
                    GameScreen(
                        settings: settings,
                        state: state,
                        customSubjects: $customSubjects,
                        onChangeSubject: { mode = .start }
                    )
                    .id(state.subject?.id ?? "")  // force GridCanvasView recreation on subject change
                }
            }
        }
        .onAppear(perform: bootstrap)
        .onChange(of: customSubjects) { _, new in
            try? UserDefaultsSettingsStore().setCustomSubjects(new)
        }
    }

    /// Custom subjects come FIRST — they're the most meaningful ones (Grandkids,
    /// Vacations, etc.), so they earn the top of the start screen. Bundled subjects
    /// follow in their stored order.
    private var allSubjects: [Subject] {
        customSubjects + bundledSubjects
    }

    private func bootstrap() {
        do {
            let bank = try WordBank.loadBundled()
            bundledSubjects = bank.bundledSubjects
            customSubjects = try UserDefaultsSettingsStore().customSubjects()
            // Hybrid opening: if a last-played subject still exists, jump straight to game.
            if !settings.lastSubjectID.isEmpty,
               let subject = allSubjects.first(where: { $0.id == settings.lastSubjectID }) {
                start(with: subject)
            }
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func start(with subject: Subject) {
        settings.lastSubjectID = subject.id
        state.startNewPuzzle(subject: subject, directionSet: settings.directionSet, gridSize: settings.gridSize)
        mode = .game
    }
}
