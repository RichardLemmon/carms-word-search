# Carms Word Search — Design Spec

**Date:** 2026-04-22
**Author:** Rich (with Claude)
**Status:** Approved — ready for implementation planning

## 1. Purpose

Carms Word Search is an iPad word-search game built for Rich's mother, who has dementia. It is a sibling to Carms Cards in the "Carms" suite of gentle, forgiving, dementia-friendly iPad apps. The core experience mirrors a traditional word search (grid of letters, find hidden words) with accommodations for cognitive and motor comfort: generous tap targets, forgiving input, escalating hints, warm personalization, and a dramatic celebration on completion.

## 2. Primary user

Rich's mother ("Mom"). She typically holds the iPad in **portrait** orientation but sometimes rotates to landscape. The app must support both. All defaults favor her comfort; family-configurable settings live behind a long-press to keep her from triggering them by accident.

## 3. Tech stack

- **Platform:** iPadOS, native Swift.
- **Architecture:** SwiftUI chrome + embedded SpriteKit grid (Approach 3 from brainstorming).
  - SwiftUI for app shell, screens, word list, settings, completion sheet, subject picker.
  - SpriteKit `SKScene` (hosted in `SpriteView`) for the interactive letter grid — drag tracking, per-cell glow, per-word color lock-in, confetti emitters.
  - Shared state via an `ObservableObject` (`GameState`) that both SwiftUI views and the `SKScene` read/write.
- **Persistence:** `@AppStorage` (settings, last subject, custom subjects). Bundled JSON for default subject content. No network, no backend.
- **Matches Carms Cards** visual identity: felt-like calm background, same palette family, uppercase letters in the grid.

## 4. Repo layout

New Xcode project at `~/Documents/workhg/carms-word-search/`, sibling to `carms-cards`:

```
carms-word-search/
├── README.md
├── CarmsWordSearch.xcodeproj
└── CarmsWordSearch/
    ├── CarmsWordSearchApp.swift         — SwiftUI app entry; picks opening flow
    ├── ContentView.swift                — root view; switches StartScreen ↔ GameScreen
    ├── Views/
    │   ├── StartScreen.swift            — greeting + subject tile picker
    │   ├── GameScreen.swift             — greeting header, word list, SpriteView host, chrome
    │   ├── WordListView.swift           — 12-word list, per-word color dot, checkmark on find
    │   ├── FamilySettingsSheet.swift    — long-press-gated; name, input mode, directions, custom subjects
    │   └── CompletionSheet.swift        — multi-burst confetti + "Great job, Carm!" + two buttons
    ├── Game/
    │   ├── GridScene.swift              — SKScene; drag + tap-tap + glow hints + confetti
    │   ├── LetterNode.swift             — one cell; manages highlight color + glow animation
    │   └── GridGenerator.swift          — pure function: (words, size, directions, seed) → grid + placements
    ├── Model/
    │   ├── GameState.swift              — ObservableObject: subject, grid, placements, found-words, idle timer
    │   ├── Subject.swift                — struct Subject { id, name, words, isCustom }
    │   ├── WordBank.swift               — bundled JSON + @AppStorage custom subjects
    │   └── Settings.swift               — @AppStorage-backed app settings
    ├── Resources/
    │   └── subjects.json                — bundled default subjects
    └── Assets.xcassets                  — colors, icons, any art
```

**Module boundaries:**
- `GridScene` knows letters, placements, touches, animations. It does not know what a "subject" is.
- `GameState` is the single source of truth shared between SwiftUI and SpriteKit.
- `GridGenerator` is pure, testable, no SpriteKit or UI dependencies.
- `WordBank` and `Settings` are pure persistence façades.

## 5. Content

### 5.1 Bundled subjects

Ship with ~10 subjects in `Resources/subjects.json`, each with 30–50 words. A fresh puzzle draws a random 12 from the subject's pool.

Starter subjects: Animals, Birds, States, Recipes, Flowers, Fruits, Holidays, Colors, Weather, Music.

Format:
```json
{
  "subjects": [
    { "id": "animals", "name": "Animals", "words": ["LION", "TIGER", "ELEPHANT", ...] }
  ]
}
```

Words are stored **uppercase, letters only, no internal spaces** (e.g., `ICECREAM`). A separate display form may include spacing for the word list. Length cap: **2–10 letters** (must fit any angle in a 16×16 grid).

### 5.2 Custom subjects (family-added)

Family can add subjects from Family Settings: name + word list (textarea, one word per line). Stored as JSON in `@AppStorage("customSubjects")`. Same validation as bundled. Custom subjects appear in the subject picker marked with a small heart (❤) to signal personal meaning.

Example use cases Rich called out:
- Grandkids' names
- Vacation destinations the family has been to
- Names of relatives / friends / pets

### 5.3 Settings

All `@AppStorage`-backed:

```swift
@AppStorage("momsName")      var momsName: String = ""           // drives greeting
@AppStorage("inputMode")     var inputMode: InputMode = .both    // .drag | .tapTap | .both
@AppStorage("directionSet")  var directionSet: DirectionSet = .eightWay  // .fourWay | .sixWay | .eightWay
@AppStorage("lastSubjectID") var lastSubjectID: String = ""      // hybrid opening flow
```

Greeting fallback when `momsName` is empty: "Hello, friend". (See §9 open questions.)

## 6. Gameplay

### 6.1 Puzzle generation

`GridGenerator.generate(words:size:directions:seed:) -> (grid, placements)` is a pure function.

Algorithm:
1. Shuffle candidate words; sort longest-first.
2. For each word, try random positions × random allowed directions up to N attempts (N ≈ 100). A placement succeeds if every target cell is either empty or already holds the same letter (crossings allowed).
3. If a word cannot be placed, drop it and draw another from the subject's pool. Continue until 12 words are placed.
4. Fill remaining empty cells with random uppercase letters. Avoid producing obvious unintended words where practical (nice-to-have, not required for v1).
5. Return the grid and a `[WordPlacement]` describing each placed word's start cell and direction.

Seed is stored in `GameState` (not exposed to Mom) so puzzles are reproducible during development.

### 6.2 Input

Grid cells are identified as `GridCell { row, col }`. `GridScene` maintains:

```swift
struct Selection {
    var startCell: GridCell?
    var endCell: GridCell?
    var liveEnd: GridCell?   // while dragging
}
```

**Drag mode:**
- `touchesBegan` → sets `startCell`; shows a "waiting" pulse on that cell.
- `touchesMoved` → updates `liveEnd`; draws a highlight line from start to liveEnd, **snapped** to the nearest allowed direction (8-way angle snap).
- `touchesEnded` → sets `endCell`; validate.

**Tap-tap mode:**
- First tap (touchesBegan/Ended on same cell with no movement) → sets `startCell`; "waiting" pulse.
- Second tap on a different cell → sets `endCell`; validate.
- Second tap on the same cell → cancel, clear selection.

**Both mode (default):** whichever gesture the finger does first wins for that interaction. Mode is controlled by `Settings.inputMode`.

**Validation (shared by both modes):**
- Given `startCell` and `endCell`, compute the straight line between them (same row/col/diagonal). If not straight, reject.
- Walk the letters along the line. If the resulting string (or its reverse, if `directionSet` allows) equals any un-found placement, it's a find.
- On success: lock the cells to that word's per-word soft color, fire feedback (6.4), update `GameState.foundWords`.
- On failure: briefly pulse the selection in a soft warning tint (warm amber, not harsh red) then fade; clear selection. The tone is "not quite" — never scolding.

### 6.3 Idle hint

`GameState` runs a 10-second idle timer. Any touch resets it. Timer is paused during settings, subject picker, and completion sheet.

When the timer fires:
1. Pick the **shortest** un-found word from the remaining list (gentler first hint).
2. Pulse that word's row in `WordListView` — brighten its per-word color dot, gently animate row background.
3. Make `GridScene` apply a soft, slow-pulsing glow along the full placement path (~0.4 alpha breathing between 0.3 and 0.5, tinted the word's per-word color).
4. Glow stays until Mom finds that word, starts a new selection elsewhere, or taps the hinted word's row to dismiss.
5. Only one hint active at a time.

### 6.4 Found-word feedback

On successful validation:
- Grid cells for the word lock into the word's per-word soft pastel color (12 distinct colors, assigned at puzzle generation).
- `WordListView` row for the word: strike-through, checkmark appears, fade to ~60% opacity.
- Play a soft "ding" (one of 2–3 bundled `.caf` tones, cycled).
- Fire a gentle haptic: `UIImpactFeedbackGenerator(style: .light)`.

### 6.5 Completion (all 12 found)

- Trigger **dramatic, multi-burst confetti** — Rich specifically noted Mom loves confetti. Target: full-screen coverage, multiple emitter positions across the screen, 4–6 seconds duration, bigger confetti pieces than a typical shower, with a gentle celebratory sound. Do not tone down in the name of minimalism.
- Present `CompletionSheet` (SwiftUI sheet) over the game:
  - "🎉 Great job, Carm! 🎉" (or her set name)
  - "You found all 12 words!"
  - Two large (≥60pt tall) buttons side-by-side: **New Puzzle (same subject)** and **Change Subject**.
- Confetti continues behind the sheet for full effect.

## 7. UI & screens

### 7.1 Orientation

**Both portrait and landscape supported.** Portrait is primary (Mom's usual hold). SwiftUI handles re-flow via size classes.

**Rotation behavior:**
- `GridScene` recomputes cell size on size-change and re-lays-out letter nodes. Per-word color locks, found-word state, and active hints persist across rotation.
- Confetti / glow emitters are re-anchored.
- Mid-selection rotation cancels the in-progress selection (simpler than translating partial drags; rare in practice).

### 7.2 Start screen (first launch, or after "Change Subject")

Greeting at top + grid of large subject tiles (not a dropdown — dropdowns are harder with dementia than visible tiles). Each tile: subject name + simple icon/emoji. Custom subjects appear after bundled ones, marked with ❤.

### 7.3 Main game screen

**Portrait layout:** greeting + Change Subject button at top; 12 words in **2 columns × 6 rows**; 16×16 grid below fills the remaining space; small gear icon in bottom-right (long-press).

**Landscape layout:** greeting + Change Subject at top; 12 words in **2 rows × 6 columns**; 16×16 grid below fills the remaining space; gear in bottom-right.

- Greeting text ("Good morning, Carm") fades out after ~3 seconds to give the grid room.
- Word list entries: filled per-word color dot + the word. Found words strike through and fade to 60%.
- Change Subject button is always visible so Mom is never trapped.
- Gear icon requires a **1.5-second long-press** to open Family Settings — deliberately gated to prevent accidental entry.

### 7.4 Family Settings sheet

SwiftUI sheet. Contents:
- Mom's Name (text field; explanation text: "Drives the greeting: Good morning, Carm").
- Input: radio — Drag only / Tap-tap only / Both (recommended, default).
- Difficulty: radio — Easy (4 directions) / Medium (6 directions) / Classic (8 directions, default).
- Custom Subjects: list with Edit/Delete per subject + "+ Add Subject" button; adding opens a name + words editor.
- Done button.

### 7.5 Opening flow

Hybrid:
- **First launch** (`lastSubjectID` empty): show Start Screen → she picks a subject → jump to Game Screen.
- **Subsequent launches:** jump straight to Game Screen on the last-played subject with a fresh puzzle. "Change Subject" returns to the Start Screen.

### 7.6 Greeting

Time-of-day + configured name:
- Before 12:00 → "Good morning, {name}"
- 12:00–16:59 → "Good afternoon, {name}"
- 17:00+ → "Good evening, {name}"
- Empty name → "Hello, friend".

## 8. Testing

### 8.1 Unit-testable (XCTest)

- **`GridGenerator`**:
  - All input words are findable at their reported placements.
  - Same seed → same grid (deterministic).
  - Handles unfit words gracefully — drops and draws another until 12 placed (or raises a clear error if the subject's pool is insufficient).
  - Respects `directionSet`: 4-way produces no diagonals; 6-way produces no backwards placements; 8-way is unconstrained.
  - Word crossings (shared letters) are allowed.
- **Selection validation**: forward and reverse matches when allowed; non-straight lines rejected; angle-snap produces the correct direction from a wobbly drag.
- **`WordBank`**: bundled JSON loads; custom subjects round-trip through `@AppStorage` encoding; input validation (uppercase, letters only, 2–10) rejects bad input.
- **Greeting logic**: correct string at the 12:00 and 17:00 boundaries; empty-name fallback.
- **Idle timer**: resets on simulated touches; fires at 10s; paused during settings/completion states.

### 8.2 Manual device testing

- Drag accuracy at grid edges with a real finger (finger occlusion).
- Glow pulse visibility in bright / dim room light.
- Confetti performance — no frame drops on the oldest-supported iPad target.
- Rotation mid-puzzle preserves state visually.
- Ding + haptic together feel gentle, not jarring.
- Long-press duration (1.5s) — tune so accidents don't happen but family doesn't get impatient.

### 8.3 Test scaffolding

- Test-only fixture JSON for subjects so tests don't depend on shipped content.
- Fixed seeds for deterministic `GridGenerator` assertions.

### 8.4 Out of scope for v1 tests

- UI snapshot testing (manual review sufficient at this scale).
- VoiceOver / accessibility beyond tap-target size and contrast (already baked in). The game is intrinsically visual.

## 9. Open questions / future work

- Nice-to-have: `GridGenerator` avoids producing obvious unintended words in random fill letters. Not required for v1.
- Nice-to-have: additional gentle ambient sound during play (off by default, toggleable in Family Settings).
- Nice-to-have: "Reveal Word" button as an explicit escape hatch if escalating hints aren't enough. Not included in v1 — the current single-level hint plus persistent glow was judged sufficient.
- Empty-name greeting fallback string: confirm "Hello, friend" or pick something else.

## 10. Explicitly out of scope

- Multiplayer / cross-device sync.
- Cloud backup of custom subjects (local-only for v1).
- iPhone or Mac Catalyst support.
- Localization beyond English.
- Leaderboards, timers, scoring. Carms Word Search is not a competition — it is a calm activity.
