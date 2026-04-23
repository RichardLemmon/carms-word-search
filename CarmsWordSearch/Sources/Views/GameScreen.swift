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
    @State private var banner: ActiveBanner?
    @StateObject private var holder = GridSceneHostHolder()

    private struct ActiveBanner: Equatable, Identifiable {
        let id = UUID()
        let text: String
        let colorIndex: Int
    }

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
                // Encouraging banner overlay — centered, above everything else.
                if let banner = banner {
                    VStack {
                        Spacer().frame(height: 120)
                        BannerView(text: banner.text, colorIndex: banner.colorIndex)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.7).combined(with: .opacity),
                                removal: .opacity
                            ))
                        Spacer()
                    }
                    .allowsHitTesting(false)
                    .id(banner.id)
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            FamilySettingsSheet(settings: settings, customSubjects: $customSubjects) {
                showSettings = false
            }
        }
        .sheet(isPresented: $showCompletion) {
            CompletionSheet(
                momsName: settings.momsName,
                wordCount: state.placements.count,
                onNewPuzzleSameSubject: {
                    if let s = state.subject {
                        state.startNewPuzzle(subject: s, directionSet: settings.directionSet, gridSize: settings.gridSize)
                        refreshScene()
                    }
                    showCompletion = false
                },
                onChangeSubject: {
                    showCompletion = false
                    onChangeSubject()
                }
            )
        }
        .onAppear {
            scheduleGreetingFade()
        }
        .onChange(of: state.isComplete) { _, complete in
            if complete {
                Feedback.shared.celebrate()
                holder.host?.celebrate()
                showCompletion = true
                withAnimation(.easeOut(duration: 0.2)) { banner = nil }
            }
        }
        .onChange(of: state.lastFound) { _, placement in
            guard let placement, !state.isComplete else { return }
            showBanner(for: placement)
        }
    }

    private func showBanner(for placement: WordPlacement) {
        let colorIndex = state.colorIndex[placement.word] ?? 0
        let new = ActiveBanner(text: BannerMessages.random(), colorIndex: colorIndex)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            banner = new
        }
        let currentID = new.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            // Only clear if this same banner is still showing — avoids racing
            // a newer banner from a quick second find.
            if banner?.id == currentID {
                withAnimation(.easeOut(duration: 0.5)) {
                    banner = nil
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            if showGreeting {
                Text(Greeting.forDate(Date(), name: settings.momsName))
                    .font(.title.weight(.semibold))
                    .transition(.opacity)
            }
            Spacer()
            Button {
                state.requestHint()
            } label: {
                Label("Hint", systemImage: "lightbulb.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(state.isComplete)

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
}
