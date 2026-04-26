# Canvas + Metal Shader Grid Rewrite — Design Spec

**Date:** 2026-04-25
**Author:** Rich (with Claude)
**Status:** Awaiting Rich's review of this written spec
**Branch:** `feat/canvas-rewrite`

## 1. Motivation

Rich is exploring whether the word-search experience can be visually elevated beyond what SpriteKit naturally produces. Verbatim:

> "I am asking you to consider rewriting carmsWordSarch. I'm just experimenting and looking for the best possible graphics."

The current app (shipped, in use by Mom) renders the grid via `GridScene.swift` and `LetterNode.swift` using SpriteKit. SpriteKit works, but its visual ceiling is bounded — flat sprites, basic particle systems, limited shader integration. The grid is the visual centerpiece of the app and the most-touched surface, so any quality lift there is felt every second of play.

iPadOS 17 (the deployment target per `project.yml`) unlocks SwiftUI Metal shader modifiers — `.colorEffect`, `.distortionEffect`, `.layerEffect` — which give us Metal's expressive power without owning a render pipeline. The model layer (`GridGenerator`, `SelectionValidator`, `WordBank`, `GameState`, `Direction`, `Subject`) is already cleanly isolated, so a rendering-layer swap is a contained change.

This is **exploratory**, not a committed ship plan. Work happens on `feat/canvas-rewrite`. `main` keeps shipping the SpriteKit build until the new view passes a Mom test and Rich approves the merge.

## 2. Constraints (non-negotiable)

These bind every visual and interaction decision in the rewrite. They come from the project's dementia-first UX philosophy (see `~/.claude/projects/-Users-rlemmon-Documents-workhg-carms-word-search/memory/project_target_user.md` and the sibling app's `target_user.md`):

1. **Calm and predictable.** No flashing, no sudden motion outside a deliberate celebration moment. New visuals must feel like the existing app pushed harder, not a different app.
2. **Forgiving physicality.** Generous hit-testing, dual input (drag *or* tap-tap, gated by `AppSettings.inputMode`), no card/letter ever stuck mid-air.
3. **Idle hint after 10s** must work, with the same softness it has today.
4. **All current features preserved.** Found-word lock colors, hint glow, completion confetti, family settings, custom subjects, grid-size auto-downgrade — none regress.
5. **Both portrait and landscape.** Portrait is primary.
6. **Polish is therapeutic, not decorative.** Reach for richness in service of comfort and small wins, not visual ambition for its own sake.

## 3. Scope

### In scope
- Replace `CarmsWordSearch/Sources/Game/GridScene.swift` and `CarmsWordSearch/Sources/Game/LetterNode.swift` with a SwiftUI view `GridCanvasView` that renders the grid via `Canvas` + Metal shader modifiers.
- Replace the `SpriteView`-based grid host inside `GameScreen.swift` with the new SwiftUI view.
- Reimplement input handling (drag, tap-tap, both) as SwiftUI gestures with parity to today.
- Add Metal shader source files under a new `CarmsWordSearch/Sources/Game/Shaders/` directory.
- Add a previewable `ShaderPlaygroundView` (Xcode-previews only, not in the shipped binary's user paths) for iterating on the look in isolation.
- New gesture-layer integration tests verifying drag and tap-tap parity against `GameState`.

### Out of scope
- All model code stays untouched.
- All SwiftUI chrome stays untouched (`StartScreen`, `GameScreen`'s non-grid parts, `WordListView`, `CompletionSheet`, `BannerView`, `FamilySettingsSheet`, `CustomSubjectEditor`, `SubjectTile`, `ColorPalette`).
- `ConfettiBurst.swift` stays as-is. The completion confetti is a 2-second moment with low visual ceiling pressure; revisit later if it clashes aesthetically with the new grid.
- Sound, haptics, start-screen visuals, settings sheet visuals.
- App Store release. Exploratory branch, not for shipping until merged to main with Rich's approval.

## 4. Architecture

```
GameScreen (existing SwiftUI, unchanged except grid host swap)
  └── GridCanvasView (new SwiftUI)
        ├── TimelineView(.animation)        — drives shader uniforms (time)
        ├── Canvas { ctx, size in ... }     — draws letters and lock-color fills
        ├── .colorEffect(letter material)   — sheen, paper grain
        ├── .layerEffect(selection trail)   — flowing ribbon under letters
        ├── .distortionEffect(found ripple) — momentary, per-word, on lock-in
        └── Gestures
              ├── DragGesture(minimumDistance: 0)   — when inputMode allows drag
              └── SpatialTapGesture (×2 chained)    — when inputMode allows tap-tap
```

### Files added
- `CarmsWordSearch/Sources/Game/GridCanvasView.swift` — the SwiftUI view.
- `CarmsWordSearch/Sources/Game/GridGeometry.swift` — pure-Swift helpers for cell-size calc and touch-point → grid-cell mapping (extracted so both the view and tests can use it).
- `CarmsWordSearch/Sources/Game/Shaders/Letter.metal` — letter material (sheen, grain).
- `CarmsWordSearch/Sources/Game/Shaders/SelectionTrail.metal` — flowing ribbon under selection.
- `CarmsWordSearch/Sources/Game/Shaders/FoundRipple.metal` — radial distortion on word lock-in.
- `CarmsWordSearch/Sources/Game/Shaders/IdleHint.metal` — pulsing halo + expanding ring.
- `CarmsWordSearch/Sources/Game/Shaders/AmbientBackground.metal` — slow warm/cool drift on the felt.
- `CarmsWordSearch/Sources/Game/ShaderPlaygroundView.swift` — Xcode-preview-only iteration surface.
- `CarmsWordSearch/Tests/CarmsWordSearchTests/GridGestureTests.swift` — drag and tap-tap parity tests.

### Files removed (only after Phase 1 reaches functional parity)
- `CarmsWordSearch/Sources/Game/GridScene.swift`
- `CarmsWordSearch/Sources/Game/LetterNode.swift`

The two files stay in place until `GridCanvasView` is wired up and its tests pass — then they're deleted in a single commit. No dead-code coexistence period.

### Files modified
- `CarmsWordSearch/Sources/Views/GameScreen.swift` — swap `SpriteView` host for `GridCanvasView`. Diff is small: same data flowing in (`GameState`, `AppSettings`), same callbacks flowing out (word found).
- `project.yml` — add the new `Shaders/` directory to the source set if XcodeGen needs it called out explicitly.

## 5. Visual Treatments by Moment

| Moment | Today (SpriteKit) | New (Canvas + Shaders) |
|---|---|---|
| **Letter at rest** | Flat label on beige felt | Inked letterform with subtle holographic sheen drifting at ~0.2Hz; deep paper grain in the background via `.colorEffect` |
| **Letter under finger (during selection)** | No specific feedback | Soft "ink pickup" — letter darkens slightly, grain tightens around it |
| **Selection trail** | Rounded `SKShapeNode` pill behind selected cells | Shader-driven flowing gradient ribbon between selected cells; bends naturally at corners; subtle internal motion suggests living ink |
| **Valid word found** | Pill stays, letters retain palette color | 0.5s ripple emanating from the word's geometric midpoint; the cells settle into a sustained soft glow at that word's `WordPalette` color |
| **Invalid release** | Pill vanishes instantly | Trail dissolves into ink-spatter particles over ~0.4s |
| **Idle hint (10s no input)** | First letter softly glows for 5s | First letter pulses with a halo + a single shader ring expanding outward, looping for 5s |
| **Background felt** | Static color `(0.95, 0.93, 0.88)` | Same color as the base, with a `colorEffect` shader adding warm/cool drift on a ~30s cycle — almost imperceptible per-frame, perceptible cumulatively. Feels alive without distracting. |
| **Completion confetti** | `SKEmitterNode` confetti via `ConfettiBurst.swift` | Unchanged in this rewrite. Re-evaluate after the grid lands. |

### Visual Direction
**Calm/material, not vibrant/playful.** Inked-paper aesthetic, warm beige, soft palettes. Push the existing voice harder; don't reinvent it. "Premium" here means depth and tactility, not saturation and motion.

## 6. Input Handling

Today, `AppSettings.inputMode` is one of `.drag`, `.tapTap`, `.both` (default). All three must work in the new view.

### Drag (when `.drag` or `.both`)
- `DragGesture(minimumDistance: 0)` attached to the `GridCanvasView`.
- `.onChanged`: convert `value.location` to a grid cell via `GridGeometry.cell(at:in:)`; if the cell list (start → current) is collinear-and-valid per `SelectionValidator`, append it; else hold the last valid extent.
- `.onEnded`: commit selection through the same path that today's `GridScene.touchesEnded` uses — call `delegateGrid.gridScene(_:didFind:)` equivalent on the SwiftUI side, which forwards to `GameState`.

### Tap-tap (when `.tapTap` or `.both`)
- Two `SpatialTapGesture`s, the second chained after the first.
- First tap latches `startCell`. Visual: that cell shows the "ink pickup" treatment to indicate the latch.
- Second tap: if the line from `startCell` to the tapped cell is collinear and matches an allowed direction, commit. Else: dissolve the latch with the invalid-release treatment.
- A second tap on the same `startCell` clears the latch (matches today's `GridScene.swift:204` behavior). No timed expiry — today's code has none, and adding one is out of scope for this rewrite.

### Both mode
- `DragGesture` and `SpatialTapGesture` run via `.simultaneously(with:)`. Whichever produces the first meaningful event (drag move > 1 cell, or full tap-tap pair) wins; the other resets.

### Geometry
`GridGeometry` extracts the math today done inside `GridScene.didMove(to:)` and `cellSize` calculation. Pure-Swift, testable, parameterized by `(gridSize: Int, viewSize: CGSize, padding: CGFloat)`.

## 7. Animation Timing & Performance

- `TimelineView(.animation)` schedules redraws at the system's preferred refresh rate (60Hz iPad mini, 120Hz iPad Pro).
- Shader uniforms: `time` (seconds since view appeared), `selectionPath` (array of cell coords, max length = grid side), `foundRippleOrigins` (array of (cell, startTime) tuples), `hintCell` (optional).
- The `Canvas` draw closure rasterizes letters and lock-color fills each frame. Letter glyphs are drawn via `Text` resolved into the canvas; lock fills are simple rounded rects.
- Shader complexity is intentionally modest — gradients, sheen, sin-wave displacements. Profile on the iPad model Mom plays on before merging — Rich to confirm the device at Phase 2 review. Target ≥60fps sustained.
- All animation curves: `easeInOut` for glows, `spring(response: 0.35, dampingFraction: 0.7)` for ripples. No abrupt cuts.

## 8. Phasing

Each phase ends in a working build with all tests green. Each is its own commit on `feat/canvas-rewrite`.

| Phase | Scope | Visual delta vs prior phase |
|---|---|---|
| 1 | `GridCanvasView` + `GridGeometry` + gesture handling. **No shaders yet** — plain `Canvas` drawing of letters and rounded-rect highlights. Delete `GridScene.swift` + `LetterNode.swift`. All existing tests + new `GridGestureTests` pass. | Functional parity, no aesthetic improvement. |
| 2 | `Letter.metal` — letter material with sheen + paper grain. | Letters and felt feel tactile. |
| 3 | `SelectionTrail.metal` — flowing ribbon shader for active selection. | Selection feels alive, not pill-shaped. |
| 4 | `FoundRipple.metal` + sustained glow on locked cells. | Word find feels rewarding. |
| 5 | `IdleHint.metal` — halo + ring on idle hint. | Hint reads as a gentle invitation. |
| 6 | `AmbientBackground.metal` — slow warm/cool drift. | Felt feels alive. |
| 7 | Mom test. If approved, merge to `main`. If not, branch stays as reference. | — |

Each shader phase is independently revertable: if a shader doesn't land, revert that one commit and the prior phases stay intact.

## 9. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| **Gesture parity drift** — SwiftUI's gesture model differs subtly from SpriteKit's `touchesMoved`. Edge cases: cancel-on-pinch, multi-touch, palm rejection. | `GridGestureTests` drives both drag and tap-tap through the SwiftUI view and asserts identical `GameState` transitions to today. Manual test on device for multi-touch and palm. |
| **Shader perf on older iPads** | Phase 2's first commit profiles on the oldest target device and gates further phases on 60fps holding. Shaders here are simple — risk is real but small. |
| **Aesthetic mismatch (the "this looks like an AI demo" trap)** | `ShaderPlaygroundView` lets each shader iterate in isolation in Xcode previews before bolting onto the grid. Rich reviews each phase's screenshots before the next phase begins. |
| **Mom rejects the new look** | Branch isn't merged. `main` keeps shipping the SpriteKit build. No exposure for her. |
| **Hidden behavior in `GridScene` not captured by tests** | Before deleting `GridScene.swift`, audit it line-by-line and write missing tests against the new view. The file is 330 lines — manageable. |

## 10. Open Questions

None blocking. The experiment-vs-replacement framing has been answered (experiment, on a branch). Rich is the sole reviewer for visual taste calls per phase.

---

## Appendix A — Why not the alternatives

Brief, for the record:
- **B (push SpriteKit with `SKShader`):** ~60% of the visual ceiling, ~30% of the work. Considered but Rich chose the higher ceiling. SpriteKit also has no significant Apple investment going forward.
- **C (SceneKit with 3D letter tiles):** Visually striking but 3D depth and perspective risk disorienting Mom. Rejected on UX grounds.
- **D (raw Metal pipeline):** Months of work for marginal gain over Option A on a 2D word-search app. Out of proportion.
