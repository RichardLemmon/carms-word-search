// CarmsWordSearch/Sources/Views/GameScreen.swift
import SwiftUI

struct GameScreen: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var state: GameState
    @Binding var customSubjects: [Subject]
    let onChangeSubject: () -> Void

    @State private var showSettings = false
    @State private var showCompletion = false
    @State private var showGreeting = true
    @State private var banner: ActiveBanner?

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
        let foundPlacements: [PlacementMark] = state.placements
            .filter { state.foundWords.contains($0.word) }
            .map { PlacementMark(placement: $0, colorIndex: state.colorIndex[$0.word] ?? 0) }
        let hint: PlacementMark? = state.currentHint.map {
            PlacementMark(placement: $0, colorIndex: state.colorIndex[$0.word] ?? 0)
        }
        return GridCanvasView(
            grid: state.grid,
            foundPlacements: foundPlacements,
            hint: hint,
            lastFound: state.lastFound,
            inputMode: settings.inputMode,
            allowedDirections: settings.directionSet.allowed,
            onFinalize: { from, to in
                guard let hit = SelectionValidator.match(
                    from: from, to: to,
                    grid: state.grid,
                    placements: state.placements,
                    allowBackwards: settings.directionSet == .eightWay
                ) else { return }
                state.markFound(hit)
                Feedback.shared.foundWord()
            }
        )
        // Force view (and its @StateObject controller) recreation when inputMode or
        // directionSet changes — otherwise the controller is cached with stale settings.
        .id("\(ObjectIdentifier(state))-\(settings.inputMode.rawValue)-\(settings.directionSet.rawValue)-\(settings.gridSizeRaw)")
    }

    private func scheduleGreetingFade() {
        showGreeting = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.easeOut(duration: 1.0)) { showGreeting = false }
        }
    }
}
