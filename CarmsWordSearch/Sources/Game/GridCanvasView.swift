// CarmsWordSearch/Sources/Game/GridCanvasView.swift
import SwiftUI

/// A placement paired with its per-word palette index. Equatable so SwiftUI can
/// diff `GridCanvasView` properties reliably — a bare `(WordPlacement, Int)` tuple
/// does NOT conform to Equatable in Swift even when its elements do, which silently
/// breaks SwiftUI's body re-evaluation when the tuple changes.
struct PlacementMark: Equatable {
    let placement: WordPlacement
    let colorIndex: Int
}

struct GridCanvasView: View {

    let grid: [[Character]]
    let foundPlacements: [PlacementMark]
    let hint: PlacementMark?
    /// The most recently found placement. A change to this triggers a per-letter wave bounce
    /// animation across the word's cells.
    let lastFound: WordPlacement?
    let inputMode: InputMode
    let allowedDirections: [Direction]
    /// Called when the controller finalizes a selection. Host runs SelectionValidator.match
    /// and forwards to GameState.
    let onFinalize: (_ from: GridCell, _ to: GridCell) -> Void

    @StateObject private var controller: GridInputController
    @State private var dragInProgress: Bool = false
    /// Append-only queue of (placement, foundAt) entries. Older entries are pruned on each
    /// new find. Each entry drives a per-letter scale bounce in `drawLetters`.
    @State private var animatingWords: [(WordPlacement, Date)] = []
    /// Set when a new hint becomes active. Drives a brief side-to-side shake on the hint
    /// cell's letter as an attention burst. Nil between shakes (or after the shake settles).
    @State private var hintShakeStart: Date?

    private let padding: CGFloat = 12

    // Letter-wave timing/shape constants. Tuned for a celebratory-but-calm bounce.
    private let waveStagger: TimeInterval = 0.08   // delay between each letter's onset
    private let waveDuration: TimeInterval = 0.32  // duration of each letter's individual bounce
    private let wavePeakScale: CGFloat = 1.18      // peak scale at the middle of the bounce

    // Hint-shake timing/shape constants. ~3 oscillations over 0.5s, amplitude decays linearly.
    private let shakeDuration: TimeInterval = 0.5
    private let shakeFrequency: Double = 6.0       // Hz — 3 full oscillations in 0.5s
    private let shakeAmplitudeFraction: CGFloat = 0.15  // peak displacement as a fraction of cellSide

    init(grid: [[Character]],
         foundPlacements: [PlacementMark],
         hint: PlacementMark?,
         lastFound: WordPlacement?,
         inputMode: InputMode,
         allowedDirections: [Direction],
         onFinalize: @escaping (GridCell, GridCell) -> Void) {
        self.grid = grid
        self.foundPlacements = foundPlacements
        self.hint = hint
        self.lastFound = lastFound
        self.inputMode = inputMode
        self.allowedDirections = allowedDirections
        self.onFinalize = onFinalize
        _controller = StateObject(wrappedValue: GridInputController(
            inputMode: inputMode,
            allowedDirections: allowedDirections,
            gridSize: max(1, grid.count),
            onFinalize: onFinalize
        ))
    }

    var body: some View {
        GeometryReader { geo in
            let layout = GridGeometry.layout(
                gridSize: max(1, grid.count),
                viewSize: geo.size,
                padding: padding
            )
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, _ in
                    drawCells(in: context, layout: layout)
                    drawLockPills(in: context, layout: layout)
                    drawTransientHighlights(in: context, layout: layout)
                    drawHintGlow(in: context, layout: layout, time: t)
                    drawLetters(in: context, layout: layout, time: t)
                }
            }
            .background(Color(red: 0.95, green: 0.93, blue: 0.88))
            .contentShape(Rectangle())
            .gesture(dragGesture(layout: layout))
        }
        .onChange(of: lastFound) { _, newValue in
            guard let newValue else { return }
            animatingWords.append((newValue, Date()))
            // Prune entries that are well past their animation window.
            let cutoff = Date().addingTimeInterval(-2.0)
            animatingWords.removeAll { $0.1 < cutoff }
        }
        .onChange(of: hint?.placement) { _, newValue in
            // Trigger a shake whenever the hint transitions to a new placement (including
            // nil → some, and word A → word B). If the user re-taps Hint while the same
            // shortest word is still the answer, .onChange does NOT fire (value unchanged) —
            // the existing pulsing border continues, but no new shake. Acceptable trade-off.
            guard newValue != nil else { hintShakeStart = nil; return }
            hintShakeStart = Date()
        }
    }

    // MARK: gesture

    private func dragGesture(layout: GridGeometry.Layout) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard let cell = GridGeometry.cell(at: value.location, layout: layout, gridSize: grid.count) else { return }
                if !dragInProgress {
                    dragInProgress = true
                    controller.began(at: cell)
                } else {
                    controller.moved(to: cell)
                }
            }
            .onEnded { _ in
                controller.ended()
                dragInProgress = false
            }
    }

    // MARK: drawing — cells, letters, lock pills, hint glow (unchanged from Task 5)

    private func drawCells(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        let stroke = Color(white: 0.85)
        let fill = Color(white: 0.98)
        for r in 0..<n {
            for c in 0..<n {
                let rect = cellRect(GridCell(row: r, col: c), layout: layout)
                let path = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(path, with: .color(fill))
                context.stroke(path, with: .color(stroke), lineWidth: 1)
            }
        }
    }

    private func drawLetters(in context: GraphicsContext, layout: GridGeometry.Layout, time: TimeInterval) {
        let n = grid.count
        let now = Date(timeIntervalSinceReferenceDate: time)
        for r in 0..<n {
            for c in 0..<n {
                let cell = GridCell(row: r, col: c)
                let center = GridGeometry.center(of: cell, layout: layout)
                let glyph = String(grid[r][c])
                let text = Text(glyph)
                    .font(.system(size: layout.cellSide * 0.55, weight: .bold, design: .default))
                    .foregroundColor(Color(white: 0.15))
                let resolved = context.resolve(text)
                let measured = resolved.measure(in: CGSize(width: layout.cellSide, height: layout.cellSide))
                let drawAt = CGPoint(x: center.x - measured.width / 2,
                                     y: center.y - measured.height / 2)

                let scale = letterScale(for: cell, at: now)
                let shakeDX = letterShakeOffset(for: cell, at: now, cellSide: layout.cellSide)
                if scale == 1.0, shakeDX == 0 {
                    context.draw(resolved, at: drawAt, anchor: .topLeading)
                } else {
                    var ctx = context
                    // Translate origin to cell center, apply shake + scale, translate back.
                    ctx.translateBy(x: center.x + shakeDX, y: center.y)
                    ctx.scaleBy(x: scale, y: scale)
                    ctx.translateBy(x: -center.x, y: -center.y)
                    ctx.draw(resolved, at: drawAt, anchor: .topLeading)
                }
            }
        }
    }

    /// Returns the scale factor for this cell's letter. 1.0 unless the cell is part of a word
    /// that's currently mid-wave. The bounce traces the word in placement-cells order.
    private func letterScale(for cell: GridCell, at now: Date) -> CGFloat {
        for (placement, foundAt) in animatingWords {
            let cells = placement.cells()
            guard let index = cells.firstIndex(of: cell) else { continue }
            let elapsed = now.timeIntervalSince(foundAt) - Double(index) * waveStagger
            guard elapsed >= 0, elapsed <= waveDuration else { continue }
            let phase = elapsed / waveDuration  // 0..1
            let bell = sin(phase * .pi)         // 0..1..0
            return 1.0 + (wavePeakScale - 1.0) * CGFloat(bell)
        }
        return 1.0
    }

    /// Returns the horizontal pixel offset for this cell's letter due to the hint-shake
    /// burst. Returns 0 unless this is the hint cell AND a shake is currently in flight.
    /// Amplitude decays linearly across the shake window so it settles cleanly.
    private func letterShakeOffset(for cell: GridCell, at now: Date, cellSide: CGFloat) -> CGFloat {
        guard let start = hintShakeStart,
              let mark = hint,
              cell == mark.placement.start else { return 0 }
        let elapsed = now.timeIntervalSince(start)
        guard elapsed >= 0, elapsed < shakeDuration else { return 0 }
        let normalizedT = elapsed / shakeDuration         // 0..1
        let decay = CGFloat(1.0 - normalizedT)            // 1..0 linear
        let amplitude = cellSide * shakeAmplitudeFraction * decay
        let phase = elapsed * 2 * .pi * shakeFrequency
        return amplitude * CGFloat(sin(phase))
    }

    private func drawLockPills(in context: GraphicsContext, layout: GridGeometry.Layout) {
        for mark in foundPlacements {
            let uiColor = WordPalette.color(forIndex: mark.colorIndex)
            let color = Color(uiColor: uiColor.withAlphaComponent(0.55))
            let cells = mark.placement.cells()
            guard let first = cells.first, let last = cells.last else { continue }
            let startC = GridGeometry.center(of: first, layout: layout)
            let endC = GridGeometry.center(of: last, layout: layout)
            let dx = endC.x - startC.x
            let dy = endC.y - startC.y
            let span = hypot(dx, dy)
            let length = span + layout.cellSide * 0.85
            let thickness = layout.cellSide * 0.82
            let mid = CGPoint(x: (startC.x + endC.x) / 2, y: (startC.y + endC.y) / 2)
            let angle = span > 0 ? Angle(radians: atan2(dy, dx)) : .zero

            var ctx = context
            ctx.translateBy(x: mid.x, y: mid.y)
            ctx.rotate(by: angle)
            let rect = CGRect(x: -length / 2, y: -thickness / 2, width: length, height: thickness)
            let path = Path(roundedRect: rect, cornerRadius: thickness / 2)
            ctx.fill(path, with: .color(color))
        }
    }

    private func drawHintGlow(in context: GraphicsContext, layout: GridGeometry.Layout, time: TimeInterval) {
        guard let mark = hint else { return }
        let uiColor = WordPalette.color(forIndex: mark.colorIndex)
        // Pulse over 1.2s. Two synchronized layers: a soft fill and a clearly-visible
        // colored border. The pastel palette colors are too pale at low alpha to read
        // as a hint on a white cell — the stroke gives the cell unambiguous "look here"
        // framing without resorting to anything alarming.
        let phase = (sin(time * 2 * .pi / 1.2) + 1) / 2  // 0..1..0
        let fillAlpha = 0.30 + phase * 0.25              // 0.30 .. 0.55
        let strokeAlpha = 0.65 + phase * 0.30            // 0.65 .. 0.95
        let rect = cellRect(mark.placement.start, layout: layout)
        let path = Path(roundedRect: rect, cornerRadius: 6)
        context.fill(path, with: .color(Color(uiColor: uiColor.withAlphaComponent(fillAlpha))))
        context.stroke(path, with: .color(Color(uiColor: uiColor.withAlphaComponent(strokeAlpha))), lineWidth: 3)
    }

    // MARK: drawing — transient highlights (selection + latched first tap)

    private func drawTransientHighlights(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let highlightColor = Color(uiColor: UIColor.systemGray3.withAlphaComponent(0.4))
        if let path = controller.selectionPath {
            for cell in path {
                let rect = cellRect(cell, layout: layout)
                let p = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(p, with: .color(highlightColor))
            }
        }
        if let latched = controller.latchedStart {
            let rect = cellRect(latched, layout: layout)
            let p = Path(roundedRect: rect, cornerRadius: 6)
            context.fill(p, with: .color(highlightColor))
        }
    }

    private func cellRect(_ cell: GridCell, layout: GridGeometry.Layout) -> CGRect {
        CGRect(
            x: layout.origin.x + CGFloat(cell.col) * layout.cellSide,
            y: layout.origin.y + CGFloat(cell.row) * layout.cellSide,
            width: layout.cellSide,
            height: layout.cellSide
        )
    }
}
