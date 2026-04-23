import SwiftUI
import SpriteKit
import Combine

/// Lazy holder so the `GridSceneHost` is created once per `GameScreen` instance and
/// survives SwiftUI body re-evaluations without being reset.
final class GridSceneHostHolder: ObservableObject {
    var host: GridSceneHost?

    func build(state: GameState, settings: AppSettings) -> GridSceneHost {
        if let existing = host { return existing }
        let made = GridSceneHost(state: state, settings: settings)
        host = made
        return made
    }
}

struct GameScreen: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var state: GameState
    @Binding var customSubjects: [Subject]
    let onChangeSubject: () -> Void

    @State private var showSettings = false
    @State private var showCompletion = false
    @State private var showGreeting = true
    @StateObject private var holder = GridSceneHostHolder()

    var body: some View {
        GeometryReader { geo in
            let isPortrait = geo.size.height > geo.size.width
            ZStack {
                Color(red: 0.95, green: 0.93, blue: 0.88).ignoresSafeArea()
                VStack(spacing: 0) {
                    header
                    WordListView(state: state, columnCount: isPortrait ? 2 : 6)
                        .frame(maxHeight: isPortrait ? 360 : 180)
                    gridView
                }
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        gearButton.padding(24)
                    }
                }
            }
        }
        .sheet(isPresented: $showSettings, onDismiss: { state.resumeIdleTimer() }) {
            FamilySettingsSheet(settings: settings, customSubjects: $customSubjects) {
                showSettings = false
            }
        }
        .sheet(isPresented: $showCompletion) {
            CompletionSheet(
                momsName: settings.momsName,
                onNewPuzzleSameSubject: {
                    if let s = state.subject {
                        state.startNewPuzzle(subject: s, directionSet: settings.directionSet)
                        refreshScene()
                    }
                    showCompletion = false
                    state.resumeIdleTimer()
                },
                onChangeSubject: {
                    showCompletion = false
                    onChangeSubject()
                }
            )
        }
        .onAppear {
            state.resumeIdleTimer()
            scheduleGreetingFade()
        }
        .onDisappear {
            state.pauseIdleTimer()
        }
        .onChange(of: state.isComplete) { _, complete in
            if complete {
                Feedback.shared.celebrate()
                holder.host?.celebrate()
                showCompletion = true
                state.pauseIdleTimer()
            }
        }
    }

    private var header: some View {
        HStack {
            if showGreeting {
                Text(Greeting.forDate(Date(), name: settings.momsName))
                    .font(.title.weight(.semibold))
                    .transition(.opacity)
            }
            Spacer()
            Button("Change Subject", action: onChangeSubject)
                .buttonStyle(.bordered)
                .controlSize(.large)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    private var gearButton: some View {
        Image(systemName: "gearshape.fill")
            .font(.system(size: 32))
            .padding(14)
            .background(Circle().fill(Color.white.opacity(0.9)))
            .shadow(color: .black.opacity(0.08), radius: 3)
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 1.5) {
                showSettings = true
                state.pauseIdleTimer()
            }
    }

    private var gridView: some View {
        SpriteView(scene: holder.build(state: state, settings: settings), options: [.ignoresSiblingOrder])
            .ignoresSafeArea(.keyboard)
    }

    private func refreshScene() {
        guard let host = holder.host else { return }
        host.grid = state.grid
        host.placements = state.placements
        host.rebuild()
        host.reapplyDisplayState()
    }

    private func scheduleGreetingFade() {
        showGreeting = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.easeOut(duration: 1.0)) { showGreeting = false }
        }
    }
}

/// Hosts a single GridScene and keeps it wired to GameState + AppSettings.
final class GridSceneHost: GridScene, GridSceneDelegate {
    weak var gameState: GameState?
    weak var appSettings: AppSettings?

    private var cancellables: Set<AnyCancellable> = []

    init(state: GameState, settings: AppSettings) {
        super.init(size: CGSize(width: 1024, height: 1024))
        self.gameState = state
        self.appSettings = settings
        self.scaleMode = .resizeFill
        self.delegateGrid = self
        self.grid = state.grid
        self.placements = state.placements
        self.inputMode = settings.inputMode
        self.allowBackwards = settings.directionSet == .eightWay
        self.allowedDirections = settings.directionSet.allowed

        for p in state.placements where state.foundWords.contains(p.word) {
            applyLock(for: p, colorIndex: state.colorIndex[p.word] ?? 0)
        }

        state.$currentHint
            .sink { [weak self] hint in
                guard let self else { return }
                self.stopHint()
                if let hint = hint {
                    self.showHint(for: hint, colorIndex: state.colorIndex[hint.word] ?? 0)
                }
            }
            .store(in: &cancellables)
    }

    required init?(coder aDecoder: NSCoder) { fatalError() }

    override func reapplyDisplayState() {
        guard let state = gameState else { return }
        for p in state.placements where state.foundWords.contains(p.word) {
            applyLock(for: p, colorIndex: state.colorIndex[p.word] ?? 0)
        }
        if let hint = state.currentHint {
            showHint(for: hint, colorIndex: state.colorIndex[hint.word] ?? 0)
        }
    }

    // MARK: GridSceneDelegate
    func gridScene(_ scene: GridScene, didFind placement: WordPlacement) {
        guard let state = gameState else { return }
        let idx = state.colorIndex[placement.word] ?? 0
        applyLock(for: placement, colorIndex: idx)
        state.markFound(placement)
        Feedback.shared.foundWord()
    }

    func gridSceneUserInteracted(_ scene: GridScene) {
        gameState?.noteUserInteraction()
    }
}
