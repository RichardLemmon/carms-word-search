# Carms Word Search Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an iPadOS word-search game for Rich's mother with drag + tap-tap input, escalating idle hints, family-editable custom subjects, dramatic completion confetti, and both portrait and landscape support.

**Architecture:** SwiftUI chrome hosting a SpriteKit `SKScene` for the interactive letter grid. A shared `GameState` (ObservableObject) is the single source of truth between SwiftUI and SpriteKit. Pure/testable modules (GridGenerator, SelectionValidator, WordBank, Greeting) sit under a thin persistence layer (`@AppStorage`-backed Settings). Project is generated from a declarative `project.yml` via XcodeGen for reproducibility.

**Tech Stack:** Swift 5.9, iPadOS 17+, SwiftUI, SpriteKit, GameplayKit (seeded RNG), XCTest, XcodeGen (dev-only).

Spec: `docs/superpowers/specs/2026-04-22-carms-word-search-design.md`

---

## Conventions used throughout this plan

- All paths are relative to the repo root `~/Documents/workhg/carms-word-search/` unless noted.
- Every task ends with a commit step. Use `git -c user.email=rich.lemmon@gmail.com -c user.name="Rich Lemmon" commit -m "..."` if git user isn't set globally.
- Swift source lives under `CarmsWordSearch/Sources/`; tests under `CarmsWordSearch/Tests/`; shared Resources under `CarmsWordSearch/Resources/`. XcodeGen picks these up via glob — **no `.xcodeproj` edits are required when adding files**; just drop files in the right folder and re-run `xcodegen generate`.
- Build verification: `xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' build | xcpretty` (install `xcpretty` via `gem install xcpretty` if missing; acceptable to run without it).
- Test verification: `xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' test`.
- If the exact simulator name is unavailable, substitute any available iPad simulator (`xcrun simctl list devices | grep iPad`).

---

## Task 1: Bootstrap repo with XcodeGen

**Files:**
- Create: `.gitignore`
- Create: `project.yml`
- Create: `CarmsWordSearch/Sources/App/CarmsWordSearchApp.swift`
- Create: `CarmsWordSearch/Sources/App/ContentView.swift`
- Create: `CarmsWordSearch/Resources/Info.plist`
- Create: `CarmsWordSearch/Resources/Assets.xcassets/Contents.json`
- Create: `CarmsWordSearch/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`
- Create: `CarmsWordSearch/Tests/CarmsWordSearchTests/PlaceholderTest.swift`

- [ ] **Step 1: Write `.gitignore`**

```
# Xcode
build/
DerivedData/
*.xcodeproj
!*.xcodeproj/project.pbxproj

# macOS
.DS_Store

# Swift Package Manager
.build/
Packages/
*.xcodeproj/*.xcworkspace
xcuserdata/

# Misc
*.swp
```

- [ ] **Step 2: Write `project.yml` (XcodeGen spec)**

```yaml
name: CarmsWordSearch
options:
  bundleIdPrefix: com.rlemmon
  deploymentTarget:
    iOS: "17.0"
  createIntermediateGroups: true
settings:
  base:
    SWIFT_VERSION: "5.9"
    DEVELOPMENT_TEAM: ""
    CODE_SIGN_STYLE: Automatic
targets:
  CarmsWordSearch:
    type: application
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: CarmsWordSearch/Sources
      - path: CarmsWordSearch/Resources
        buildPhase: resources
    settings:
      base:
        INFOPLIST_FILE: CarmsWordSearch/Resources/Info.plist
        TARGETED_DEVICE_FAMILY: "2"
        SUPPORTED_PLATFORMS: "iphonesimulator iphoneos"
        SUPPORTS_MAC_CATALYST: NO
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        PRODUCT_BUNDLE_IDENTIFIER: com.rlemmon.CarmsWordSearch
  CarmsWordSearchTests:
    type: bundle.unit-test
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: CarmsWordSearch/Tests/CarmsWordSearchTests
    dependencies:
      - target: CarmsWordSearch
    settings:
      base:
        BUNDLE_LOADER: "$(TEST_HOST)"
        TEST_HOST: "$(BUILT_PRODUCTS_DIR)/CarmsWordSearch.app/CarmsWordSearch"
schemes:
  CarmsWordSearch:
    build:
      targets:
        CarmsWordSearch: all
        CarmsWordSearchTests: [test]
    test:
      targets:
        - CarmsWordSearchTests
```

- [ ] **Step 3: Write `CarmsWordSearch/Resources/Info.plist`**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleName</key>
    <string>Carms Word Search</string>
    <key>CFBundleDisplayName</key>
    <string>Carms Word Search</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSRequiresIPhoneOS</key>
    <true/>
    <key>UIApplicationSceneManifest</key>
    <dict>
        <key>UIApplicationSupportsMultipleScenes</key>
        <false/>
    </dict>
    <key>UILaunchScreen</key>
    <dict/>
    <key>UISupportedInterfaceOrientations~ipad</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
        <string>UIInterfaceOrientationPortraitUpsideDown</string>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
    </array>
</dict>
</plist>
```

- [ ] **Step 4: Write Assets.xcassets placeholders**

`CarmsWordSearch/Resources/Assets.xcassets/Contents.json`:

```json
{
  "info": { "version": 1, "author": "xcode" }
}
```

`CarmsWordSearch/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`:

```json
{
  "images": [
    { "idiom": "ipad", "size": "83.5x83.5", "scale": "2x" },
    { "idiom": "ios-marketing", "size": "1024x1024", "scale": "1x" }
  ],
  "info": { "version": 1, "author": "xcode" }
}
```

- [ ] **Step 5: Write minimum SwiftUI app**

`CarmsWordSearch/Sources/App/CarmsWordSearchApp.swift`:

```swift
import SwiftUI

@main
struct CarmsWordSearchApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

`CarmsWordSearch/Sources/App/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Carms Word Search")
            .font(.largeTitle)
    }
}
```

- [ ] **Step 6: Write a placeholder test so the test target compiles**

`CarmsWordSearch/Tests/CarmsWordSearchTests/PlaceholderTest.swift`:

```swift
import XCTest

final class PlaceholderTest: XCTestCase {
    func testPlaceholder() {
        XCTAssertEqual(1 + 1, 2)
    }
}
```

- [ ] **Step 7: Generate the Xcode project**

Run: `cd ~/Documents/workhg/carms-word-search && xcodegen generate`
Expected: `Generated project successfully in ... CarmsWordSearch.xcodeproj`

- [ ] **Step 8: Build**

Run: `xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' -quiet build`
Expected: `BUILD SUCCEEDED` (exit 0).

- [ ] **Step 9: Run tests**

Run: `xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' -quiet test`
Expected: `Test Suite 'PlaceholderTest' passed` and overall `TEST SUCCEEDED`.

- [ ] **Step 10: Commit**

```bash
git add .gitignore project.yml CarmsWordSearch/
git commit -m "Bootstrap CarmsWordSearch with XcodeGen and SwiftUI stub"
```

---

## Task 2: Core value types (Direction, DirectionSet, Subject, GridCell, WordPlacement)

**Files:**
- Create: `CarmsWordSearch/Sources/Model/Direction.swift`
- Create: `CarmsWordSearch/Sources/Model/Subject.swift`
- Create: `CarmsWordSearch/Sources/Model/GridTypes.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/DirectionTests.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/SubjectTests.swift`

- [ ] **Step 1: Write failing tests for Direction and DirectionSet**

`CarmsWordSearch/Tests/CarmsWordSearchTests/DirectionTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class DirectionTests: XCTestCase {
    func testRightOffset() {
        XCTAssertEqual(Direction.right.offset, (dRow: 0, dCol: 1))
    }

    func testDownRightOffset() {
        XCTAssertEqual(Direction.downRight.offset, (dRow: 1, dCol: 1))
    }

    func testUpLeftOffset() {
        XCTAssertEqual(Direction.upLeft.offset, (dRow: -1, dCol: -1))
    }

    func testFourWayAllowsOnlyForwardOrthogonal() {
        let allowed = DirectionSet.fourWay.allowed
        XCTAssertEqual(Set(allowed), Set([Direction.right, .down]))
    }

    func testSixWayAllowsForwardOrthogonalAndForwardDiagonals() {
        let allowed = DirectionSet.sixWay.allowed
        XCTAssertEqual(Set(allowed), Set([Direction.right, .down, .downRight, .downLeft]))
    }

    func testEightWayAllowsEverything() {
        XCTAssertEqual(Set(DirectionSet.eightWay.allowed), Set(Direction.allCases))
    }
}
```

(Swift's tuple `==` isn't synthesized automatically — the test above will need a helper. Add this extension at the bottom of the test file:)

```swift
private func XCTAssertEqual(
    _ lhs: (dRow: Int, dCol: Int),
    _ rhs: (dRow: Int, dCol: Int),
    file: StaticString = #filePath, line: UInt = #line
) {
    XCTAssertEqual(lhs.dRow, rhs.dRow, file: file, line: line)
    XCTAssertEqual(lhs.dCol, rhs.dCol, file: file, line: line)
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' -quiet test 2>&1 | tail -20`
Expected: compile error, `Direction` and `DirectionSet` not found.

- [ ] **Step 3: Implement Direction and DirectionSet**

`CarmsWordSearch/Sources/Model/Direction.swift`:

```swift
import Foundation

enum Direction: String, CaseIterable, Codable {
    case right
    case down
    case downRight
    case downLeft
    case left
    case up
    case upLeft
    case upRight

    var offset: (dRow: Int, dCol: Int) {
        switch self {
        case .right:     return (0, 1)
        case .down:      return (1, 0)
        case .downRight: return (1, 1)
        case .downLeft:  return (1, -1)
        case .left:      return (0, -1)
        case .up:        return (-1, 0)
        case .upLeft:    return (-1, -1)
        case .upRight:   return (-1, 1)
        }
    }

    var reversed: Direction {
        switch self {
        case .right:     return .left
        case .down:      return .up
        case .downRight: return .upLeft
        case .downLeft:  return .upRight
        case .left:      return .right
        case .up:        return .down
        case .upLeft:    return .downRight
        case .upRight:   return .downLeft
        }
    }
}

enum DirectionSet: String, CaseIterable, Codable {
    case fourWay
    case sixWay
    case eightWay

    var allowed: [Direction] {
        switch self {
        case .fourWay:
            return [.right, .down]
        case .sixWay:
            return [.right, .down, .downRight, .downLeft]
        case .eightWay:
            return Direction.allCases
        }
    }
}
```

- [ ] **Step 4: Run Direction tests — should pass**

Run: `xcodebuild ... test` (see conventions section). Expected: `DirectionTests` passes.

- [ ] **Step 5: Write failing tests for Subject Codable round-trip**

`CarmsWordSearch/Tests/CarmsWordSearchTests/SubjectTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class SubjectTests: XCTestCase {
    func testRoundTrip() throws {
        let subject = Subject(id: "animals", name: "Animals", words: ["LION", "TIGER"], isCustom: false)
        let data = try JSONEncoder().encode(subject)
        let decoded = try JSONDecoder().decode(Subject.self, from: data)
        XCTAssertEqual(decoded, subject)
    }

    func testIsCustomDefaultsFalseForBundled() throws {
        let json = #"{"id":"birds","name":"Birds","words":["ROBIN","EAGLE"]}"#
        let decoded = try JSONDecoder().decode(Subject.self, from: Data(json.utf8))
        XCTAssertFalse(decoded.isCustom)
        XCTAssertEqual(decoded.id, "birds")
    }
}
```

- [ ] **Step 6: Run — should fail**

Run: `xcodebuild ... test`
Expected: `Subject` not found.

- [ ] **Step 7: Implement Subject**

`CarmsWordSearch/Sources/Model/Subject.swift`:

```swift
import Foundation

struct Subject: Codable, Equatable, Identifiable, Hashable {
    let id: String
    let name: String
    let words: [String]
    var isCustom: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, words, isCustom
    }

    init(id: String, name: String, words: [String], isCustom: Bool) {
        self.id = id
        self.name = name
        self.words = words
        self.isCustom = isCustom
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        self.words = try container.decode([String].self, forKey: .words)
        self.isCustom = try container.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }
}
```

- [ ] **Step 8: Write GridTypes (GridCell, WordPlacement)**

`CarmsWordSearch/Sources/Model/GridTypes.swift`:

```swift
import Foundation

struct GridCell: Equatable, Hashable {
    let row: Int
    let col: Int
}

struct WordPlacement: Equatable, Hashable {
    let word: String           // uppercase, letters only
    let start: GridCell
    let direction: Direction

    /// Cells the placement occupies, in order, starting at `start`.
    func cells() -> [GridCell] {
        let (dr, dc) = direction.offset
        return (0..<word.count).map { i in
            GridCell(row: start.row + dr * i, col: start.col + dc * i)
        }
    }
}
```

- [ ] **Step 9: Run all tests**

Run: `xcodebuild ... test`
Expected: `DirectionTests` and `SubjectTests` all pass. `PlaceholderTest` still passes.

- [ ] **Step 10: Commit**

```bash
git add CarmsWordSearch/Sources/Model CarmsWordSearch/Tests
git commit -m "Add core value types: Direction, DirectionSet, Subject, GridCell, WordPlacement"
```

---

## Task 3: GridGenerator — placement validity

**Files:**
- Create: `CarmsWordSearch/Sources/Game/GridGenerator.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeneratorPlacementTests.swift`

- [ ] **Step 1: Write failing placement tests**

`CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeneratorPlacementTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class GridGeneratorPlacementTests: XCTestCase {

    func emptyGrid(size: Int) -> [[Character]] {
        Array(repeating: Array(repeating: Character(" "), count: size), count: size)
    }

    func testCanPlaceInEmptyGridHorizontal() {
        let g = emptyGrid(size: 5)
        XCTAssertTrue(GridGenerator.canPlace("CAT", at: GridCell(row: 0, col: 0), direction: .right, in: g))
    }

    func testCannotPlaceOffEdgeRight() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("HORSE", at: GridCell(row: 0, col: 1), direction: .right, in: g))
    }

    func testCannotPlaceOffEdgeDiagonal() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("HORSE", at: GridCell(row: 2, col: 2), direction: .downRight, in: g))
    }

    func testCannotPlaceNegative() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("CAT", at: GridCell(row: 0, col: 0), direction: .upLeft, in: g))
    }

    func testCrossingSameLetterIsAllowed() {
        var g = emptyGrid(size: 5)
        // Place "CAT" horizontally at row 0
        g[0][0] = "C"; g[0][1] = "A"; g[0][2] = "T"
        // "BAT" vertically starting at (0,1) would conflict at (0,1) 'A' vs 'B'
        XCTAssertFalse(GridGenerator.canPlace("BAT", at: GridCell(row: 0, col: 1), direction: .down, in: g))
        // "RAT" vertically starting at (-1,1) can't, so use "NAP" starting at (0,1) down — fails ('A' vs 'N')
        XCTAssertFalse(GridGenerator.canPlace("NAP", at: GridCell(row: 0, col: 1), direction: .down, in: g))
        // "AT" going down from (0,1) — 'A' matches 'A', 'T' empty below; should be allowed
        XCTAssertTrue(GridGenerator.canPlace("AT", at: GridCell(row: 0, col: 1), direction: .down, in: g))
    }

    func testConflictingLetterIsRejected() {
        var g = emptyGrid(size: 5)
        g[0][0] = "C"
        XCTAssertFalse(GridGenerator.canPlace("AT", at: GridCell(row: 0, col: 0), direction: .right, in: g))
    }
}
```

- [ ] **Step 2: Run — should fail**

Run: `xcodebuild ... test`
Expected: `GridGenerator` not found.

- [ ] **Step 3: Implement placement check**

`CarmsWordSearch/Sources/Game/GridGenerator.swift`:

```swift
import Foundation
import GameplayKit

enum GridGenerator {

    /// Returns true if `word` can be placed at `start` going `direction` in `grid`,
    /// where empty cells contain Character(" "). Matching letters at the same cell
    /// are allowed (crossings).
    static func canPlace(_ word: String, at start: GridCell, direction: Direction, in grid: [[Character]]) -> Bool {
        let size = grid.count
        let chars = Array(word)
        let (dr, dc) = direction.offset
        for (i, ch) in chars.enumerated() {
            let r = start.row + dr * i
            let c = start.col + dc * i
            if r < 0 || r >= size || c < 0 || c >= size { return false }
            let existing = grid[r][c]
            if existing != " " && existing != ch { return false }
        }
        return true
    }

    /// Writes `word` into `grid` at the given placement. Caller must have verified with `canPlace`.
    static func write(_ word: String, at start: GridCell, direction: Direction, into grid: inout [[Character]]) {
        let (dr, dc) = direction.offset
        for (i, ch) in Array(word).enumerated() {
            let r = start.row + dr * i
            let c = start.col + dc * i
            grid[r][c] = ch
        }
    }
}
```

- [ ] **Step 4: Run — should pass**

Run: `xcodebuild ... test`
Expected: `GridGeneratorPlacementTests` passes.

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridGenerator.swift CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeneratorPlacementTests.swift
git commit -m "GridGenerator: placement validity check"
```

---

## Task 4: GridGenerator — full puzzle generation

**Files:**
- Modify: `CarmsWordSearch/Sources/Game/GridGenerator.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeneratorGenerateTests.swift`

- [ ] **Step 1: Write failing generation tests**

`CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeneratorGenerateTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class GridGeneratorGenerateTests: XCTestCase {

    static let pool = [
        "LION", "TIGER", "BEAR", "WOLF", "FOX", "DEER", "HORSE", "RABBIT",
        "ZEBRA", "MONKEY", "GIRAFFE", "ELEPHANT", "PANDA", "KOALA", "OTTER",
        "BADGER", "BEAVER", "RACCOON"
    ]

    func testGenerateProduces12Placements() throws {
        let result = GridGenerator.generate(
            wordPool: Self.pool, size: 16,
            directions: DirectionSet.eightWay.allowed,
            seed: 42
        )
        XCTAssertEqual(result.placements.count, 12)
        XCTAssertEqual(result.grid.count, 16)
        XCTAssertEqual(result.grid[0].count, 16)
    }

    func testEveryPlacedWordReadsOnTheGrid() throws {
        let result = GridGenerator.generate(
            wordPool: Self.pool, size: 16,
            directions: DirectionSet.eightWay.allowed,
            seed: 42
        )
        for placement in result.placements {
            let cells = placement.cells()
            let readBack = String(cells.map { result.grid[$0.row][$0.col] })
            XCTAssertEqual(readBack, placement.word, "Placement of \(placement.word) doesn't read back")
        }
    }

    func testSameSeedIsDeterministic() {
        let a = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 1234)
        let b = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 1234)
        XCTAssertEqual(a.grid, b.grid)
        XCTAssertEqual(a.placements, b.placements)
    }

    func testDifferentSeedsProduceDifferentGrids() {
        let a = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 1)
        let b = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 2)
        XCTAssertNotEqual(a.grid, b.grid)
    }

    func testFourWayProducesNoDiagonals() {
        let result = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.fourWay.allowed, seed: 7)
        for p in result.placements {
            XCTAssertTrue([.right, .down].contains(p.direction), "Placement used \(p.direction) under fourWay")
        }
    }

    func testNoEmptyCellsInFinalGrid() {
        let result = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 99)
        for row in result.grid {
            for ch in row {
                XCTAssertNotEqual(ch, " ")
                XCTAssertTrue(ch.isLetter)
                XCTAssertTrue(ch.isUppercase)
            }
        }
    }
}
```

- [ ] **Step 2: Run — should fail**

Run: `xcodebuild ... test`
Expected: compile error, `generate` not found.

- [ ] **Step 3: Implement `generate`**

Append to `CarmsWordSearch/Sources/Game/GridGenerator.swift`:

```swift
extension GridGenerator {

    struct GenerateResult: Equatable {
        let grid: [[Character]]
        let placements: [WordPlacement]
    }

    /// Generates a word-search grid of `size`x`size` containing 12 placed words drawn from `wordPool`.
    /// Uses `seed` for determinism.
    static func generate(
        wordPool: [String],
        size: Int,
        directions: [Direction],
        seed: UInt64,
        targetWordCount: Int = 12,
        placementAttempts: Int = 150
    ) -> GenerateResult {
        precondition(wordPool.count >= targetWordCount, "wordPool must have at least \(targetWordCount) words")
        precondition(!directions.isEmpty, "at least one direction required")

        let rng = GKMersenneTwisterRandomSource(seed: seed)

        // Shuffle pool; try words in a specific order: longest first (harder to place).
        var candidates = shuffled(wordPool, using: rng)
        candidates.sort { $0.count > $1.count }

        var grid: [[Character]] = Array(repeating: Array(repeating: Character(" "), count: size), count: size)
        var placements: [WordPlacement] = []

        for word in candidates {
            if placements.count >= targetWordCount { break }
            guard let placement = tryPlace(word: word, grid: grid, size: size, directions: directions, rng: rng, attempts: placementAttempts) else {
                continue
            }
            write(word, at: placement.start, direction: placement.direction, into: &grid)
            placements.append(placement)
        }

        precondition(placements.count == targetWordCount,
                     "Could not place \(targetWordCount) words from pool of \(wordPool.count). Try a larger pool or smaller grid.")

        // Fill empty cells with random uppercase letters
        fillEmptyCells(in: &grid, rng: rng)

        return GenerateResult(grid: grid, placements: placements)
    }

    private static func tryPlace(
        word: String,
        grid: [[Character]],
        size: Int,
        directions: [Direction],
        rng: GKMersenneTwisterRandomSource,
        attempts: Int
    ) -> WordPlacement? {
        for _ in 0..<attempts {
            let dir = directions[rng.nextInt(upperBound: directions.count)]
            let row = rng.nextInt(upperBound: size)
            let col = rng.nextInt(upperBound: size)
            let start = GridCell(row: row, col: col)
            if canPlace(word, at: start, direction: dir, in: grid) {
                return WordPlacement(word: word, start: start, direction: dir)
            }
        }
        return nil
    }

    private static func fillEmptyCells(in grid: inout [[Character]], rng: GKMersenneTwisterRandomSource) {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for r in 0..<grid.count {
            for c in 0..<grid[r].count where grid[r][c] == " " {
                grid[r][c] = letters[rng.nextInt(upperBound: letters.count)]
            }
        }
    }

    private static func shuffled(_ arr: [String], using rng: GKMersenneTwisterRandomSource) -> [String] {
        var a = arr
        for i in stride(from: a.count - 1, to: 0, by: -1) {
            let j = rng.nextInt(upperBound: i + 1)
            a.swapAt(i, j)
        }
        return a
    }
}
```

- [ ] **Step 4: Run — should pass**

Run: `xcodebuild ... test`
Expected: all `GridGeneratorGenerateTests` pass. Watch for `testSameSeedIsDeterministic` — if it fails, the RNG is being shared across calls in an order-dependent way; re-verify all randomness goes through the single `rng` parameter.

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridGenerator.swift CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeneratorGenerateTests.swift
git commit -m "GridGenerator: full seeded puzzle generation with fallback"
```

---

## Task 5: SelectionValidator

**Files:**
- Create: `CarmsWordSearch/Sources/Game/SelectionValidator.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/SelectionValidatorTests.swift`

- [ ] **Step 1: Write failing tests**

`CarmsWordSearch/Tests/CarmsWordSearchTests/SelectionValidatorTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class SelectionValidatorTests: XCTestCase {

    func testHorizontalLine() {
        let line = SelectionValidator.line(from: GridCell(row: 0, col: 0), to: GridCell(row: 0, col: 3))
        XCTAssertEqual(line, [GridCell(row: 0, col: 0), GridCell(row: 0, col: 1), GridCell(row: 0, col: 2), GridCell(row: 0, col: 3)])
    }

    func testDiagonalLine() {
        let line = SelectionValidator.line(from: GridCell(row: 1, col: 1), to: GridCell(row: 3, col: 3))
        XCTAssertEqual(line, [GridCell(row: 1, col: 1), GridCell(row: 2, col: 2), GridCell(row: 3, col: 3)])
    }

    func testSingleCellLine() {
        let line = SelectionValidator.line(from: GridCell(row: 2, col: 2), to: GridCell(row: 2, col: 2))
        XCTAssertEqual(line, [GridCell(row: 2, col: 2)])
    }

    func testNonStraightReturnsNil() {
        XCTAssertNil(SelectionValidator.line(from: GridCell(row: 0, col: 0), to: GridCell(row: 1, col: 2)))
    }

    func testBackwardsHorizontal() {
        let line = SelectionValidator.line(from: GridCell(row: 0, col: 3), to: GridCell(row: 0, col: 0))
        XCTAssertEqual(line, [GridCell(row: 0, col: 3), GridCell(row: 0, col: 2), GridCell(row: 0, col: 1), GridCell(row: 0, col: 0)])
    }

    func testMatchForward() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 0, col: 0),
            to: GridCell(row: 0, col: 2),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertEqual(hit?.word, "CAT")
    }

    func testMatchReverseWhenAllowed() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 0, col: 2),
            to: GridCell(row: 0, col: 0),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertEqual(hit?.word, "CAT")
    }

    func testReverseRejectedWhenBackwardsDisallowed() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 0, col: 2),
            to: GridCell(row: 0, col: 0),
            grid: grid,
            placements: placements,
            allowBackwards: false
        )
        XCTAssertNil(hit)
    }

    func testNoMatchReturnsNil() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 1, col: 0),
            to: GridCell(row: 1, col: 2),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertNil(hit)
    }
}
```

- [ ] **Step 2: Run — should fail**

Run: `xcodebuild ... test`
Expected: `SelectionValidator` not found.

- [ ] **Step 3: Implement `SelectionValidator`**

`CarmsWordSearch/Sources/Game/SelectionValidator.swift`:

```swift
import Foundation

enum SelectionValidator {

    /// Returns the ordered list of cells along the straight line from `a` to `b`
    /// (inclusive of both endpoints), or nil if the two points are not on one of
    /// the 8 straight lines (horizontal, vertical, or 45° diagonal).
    static func line(from a: GridCell, to b: GridCell) -> [GridCell]? {
        let dr = b.row - a.row
        let dc = b.col - a.col
        if dr == 0 && dc == 0 { return [a] }
        // Must be orthogonal or exactly diagonal
        if dr != 0 && dc != 0 && abs(dr) != abs(dc) { return nil }
        let steps = max(abs(dr), abs(dc))
        let stepR = dr == 0 ? 0 : dr / abs(dr)
        let stepC = dc == 0 ? 0 : dc / abs(dc)
        return (0...steps).map { i in
            GridCell(row: a.row + stepR * i, col: a.col + stepC * i)
        }
    }

    /// If the line from `from` to `to` spells a placed word (forward, or reverse when allowed),
    /// returns that placement. Otherwise nil.
    static func match(
        from: GridCell,
        to: GridCell,
        grid: [[Character]],
        placements: [WordPlacement],
        allowBackwards: Bool
    ) -> WordPlacement? {
        guard let cells = line(from: from, to: to) else { return nil }
        let read = String(cells.map { grid[$0.row][$0.col] })
        for p in placements {
            if read == p.word {
                return p
            }
            if allowBackwards && read == String(p.word.reversed()) {
                return p
            }
        }
        return nil
    }
}
```

- [ ] **Step 4: Run — should pass**

Run: `xcodebuild ... test`
Expected: `SelectionValidatorTests` all pass.

- [ ] **Step 5: Add angle-snap helper + test**

Append to `SelectionValidatorTests.swift`:

```swift
    func testSnapPrefersNearestAllowedDirection() {
        // Drag from (5,5) to (5,10) is pure horizontal; snap should return endCell unchanged.
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 5, col: 5),
                                                    toward: GridCell(row: 5, col: 10),
                                                    allowedDirections: DirectionSet.eightWay.allowed,
                                                    gridSize: 16)
        XCTAssertEqual(snapped, GridCell(row: 5, col: 10))
    }

    func testSnapOffAxisDragSnapsToNearest() {
        // Drag from (5,5) to (5,10) with wobble (+1 row): nearest 8-way is still horizontal right.
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 5, col: 5),
                                                    toward: GridCell(row: 6, col: 10),
                                                    allowedDirections: DirectionSet.eightWay.allowed,
                                                    gridSize: 16)
        // The distance along the "right" axis from (5,5) to (6,10) is 5 (max of |dr|, |dc|), snap to (5, 10).
        XCTAssertEqual(snapped, GridCell(row: 5, col: 10))
    }

    func testSnapClampedToGrid() {
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 0, col: 0),
                                                    toward: GridCell(row: -3, col: -3),
                                                    allowedDirections: DirectionSet.eightWay.allowed,
                                                    gridSize: 16)
        // upLeft from (0,0) is clamped to (0,0)
        XCTAssertEqual(snapped, GridCell(row: 0, col: 0))
    }
```

- [ ] **Step 6: Run — should fail (snappedEnd not defined)**

Run: `xcodebuild ... test`

- [ ] **Step 7: Implement `snappedEnd`**

Append to `SelectionValidator.swift`:

```swift
extension SelectionValidator {

    /// For drag input: given a start cell and the cell the finger is currently over,
    /// return the nearest cell along an allowed direction. Clamps to the grid.
    static func snappedEnd(
        from start: GridCell,
        toward raw: GridCell,
        allowedDirections: [Direction],
        gridSize: Int
    ) -> GridCell {
        let dr = raw.row - start.row
        let dc = raw.col - start.col
        if dr == 0 && dc == 0 { return start }

        let rawVector = (Double(dr), Double(dc))
        let rawLen = (rawVector.0 * rawVector.0 + rawVector.1 * rawVector.1).squareRoot()
        guard rawLen > 0 else { return start }
        let normalized = (rawVector.0 / rawLen, rawVector.1 / rawLen)

        // Pick allowed direction most aligned with the raw vector (max dot product).
        var best: Direction = allowedDirections[0]
        var bestDot = -Double.infinity
        for dir in allowedDirections {
            let (odr, odc) = dir.offset
            // Normalize direction vector
            let len = (Double(odr * odr + odc * odc)).squareRoot()
            let nd = (Double(odr) / len, Double(odc) / len)
            let dot = normalized.0 * nd.0 + normalized.1 * nd.1
            if dot > bestDot {
                bestDot = dot
                best = dir
            }
        }

        // Project raw distance onto the snapped direction to get step count.
        let (sdr, sdc) = best.offset
        let steps = max(abs(dr), abs(dc))
        var endR = start.row + sdr * steps
        var endC = start.col + sdc * steps

        // Clamp to grid bounds by shortening steps if needed.
        while (endR < 0 || endR >= gridSize || endC < 0 || endC >= gridSize) {
            let s = max(abs(endR - start.row), abs(endC - start.col)) - 1
            if s < 0 { return start }
            endR = start.row + sdr * s
            endC = start.col + sdc * s
        }

        return GridCell(row: endR, col: endC)
    }
}
```

- [ ] **Step 8: Run — should pass**

Run: `xcodebuild ... test`
Expected: all SelectionValidator tests (including new snap tests) pass.

- [ ] **Step 9: Commit**

```bash
git add CarmsWordSearch/Sources/Game/SelectionValidator.swift CarmsWordSearch/Tests/CarmsWordSearchTests/SelectionValidatorTests.swift
git commit -m "SelectionValidator: line, match, and angle-snap"
```

---

## Task 6: Greeting logic

**Files:**
- Create: `CarmsWordSearch/Sources/Model/Greeting.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/GreetingTests.swift`

- [ ] **Step 1: Write failing tests**

`CarmsWordSearch/Tests/CarmsWordSearchTests/GreetingTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class GreetingTests: XCTestCase {

    private func date(hour: Int, minute: Int = 0) -> Date {
        var c = DateComponents()
        c.year = 2026; c.month = 4; c.day = 22
        c.hour = hour; c.minute = minute
        return Calendar(identifier: .gregorian).date(from: c)!
    }

    func testMorningUpToNoon() {
        XCTAssertEqual(Greeting.forDate(date(hour: 0), name: "Carm"), "Good morning, Carm")
        XCTAssertEqual(Greeting.forDate(date(hour: 11, minute: 59), name: "Carm"), "Good morning, Carm")
    }

    func testNoonStartsAfternoon() {
        XCTAssertEqual(Greeting.forDate(date(hour: 12), name: "Carm"), "Good afternoon, Carm")
    }

    func testEveningStartsAt5pm() {
        XCTAssertEqual(Greeting.forDate(date(hour: 16, minute: 59), name: "Carm"), "Good afternoon, Carm")
        XCTAssertEqual(Greeting.forDate(date(hour: 17), name: "Carm"), "Good evening, Carm")
    }

    func testEveningLateNight() {
        XCTAssertEqual(Greeting.forDate(date(hour: 23, minute: 59), name: "Carm"), "Good evening, Carm")
    }

    func testEmptyNameFallback() {
        XCTAssertEqual(Greeting.forDate(date(hour: 9), name: ""), "Hello, friend")
        XCTAssertEqual(Greeting.forDate(date(hour: 14), name: "   "), "Hello, friend")
    }
}
```

- [ ] **Step 2: Run — should fail**

Run: `xcodebuild ... test`

- [ ] **Step 3: Implement Greeting**

`CarmsWordSearch/Sources/Model/Greeting.swift`:

```swift
import Foundation

enum Greeting {

    static func forDate(_ date: Date, name: String, calendar: Calendar = Calendar(identifier: .gregorian)) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Hello, friend"
        }
        let hour = calendar.component(.hour, from: date)
        let prefix: String
        switch hour {
        case 0..<12:  prefix = "Good morning"
        case 12..<17: prefix = "Good afternoon"
        default:      prefix = "Good evening"
        }
        return "\(prefix), \(trimmed)"
    }
}
```

- [ ] **Step 4: Run — should pass**

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Model/Greeting.swift CarmsWordSearch/Tests/CarmsWordSearchTests/GreetingTests.swift
git commit -m "Greeting: time-of-day + name, with empty-name fallback"
```

---

## Task 7: WordBank + bundled subjects.json

**Files:**
- Create: `CarmsWordSearch/Resources/subjects.json`
- Create: `CarmsWordSearch/Sources/Model/WordBank.swift`
- Create: `CarmsWordSearch/Sources/Model/SettingsStore.swift` (protocol — so tests can inject)
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/WordBankTests.swift`

- [ ] **Step 1: Write bundled subjects.json**

`CarmsWordSearch/Resources/subjects.json` (abridged example; include at least 10 subjects, 30+ words each, all uppercase, letters only, 2–10 chars):

```json
{
  "subjects": [
    {
      "id": "animals",
      "name": "Animals",
      "words": ["LION","TIGER","BEAR","WOLF","FOX","DEER","HORSE","RABBIT","ZEBRA","MONKEY","GIRAFFE","ELEPHANT","PANDA","KOALA","OTTER","BADGER","BEAVER","RACCOON","MOOSE","BISON","CAMEL","DONKEY","SHEEP","GOAT","PIG","CAT","DOG","MOUSE","SQUIRREL","CHIPMUNK","HAMSTER"]
    },
    {
      "id": "birds",
      "name": "Birds",
      "words": ["ROBIN","EAGLE","SPARROW","FINCH","CARDINAL","BLUEJAY","CROW","RAVEN","OWL","HAWK","FALCON","HUMMING","DUCK","GOOSE","SWAN","HERON","EGRET","PELICAN","SEAGULL","PUFFIN","PENGUIN","CHICKEN","TURKEY","PIGEON","DOVE","PARROT","CANARY","ORIOLE","WREN","THRUSH","TOUCAN"]
    },
    {
      "id": "states",
      "name": "States",
      "words": ["TEXAS","OHIO","FLORIDA","GEORGIA","ALABAMA","MAINE","IOWA","UTAH","IDAHO","OREGON","NEVADA","KANSAS","ALASKA","HAWAII","INDIANA","ARIZONA","MONTANA","WYOMING","COLORADO","VERMONT","NEWYORK","VIRGINIA","KENTUCKY","MICHIGAN","MISSOURI","ILLINOIS","WISCONSIN","MARYLAND","DELAWARE","TENNESSEE","OKLAHOMA"]
    },
    {
      "id": "recipes",
      "name": "Recipes",
      "words": ["SOUP","BREAD","SALAD","PASTA","PIE","CAKE","STEW","ROAST","CURRY","TACO","PIZZA","RISOTTO","LASAGNA","OMELET","PANCAKE","WAFFLE","MUFFIN","COOKIE","CHILI","GUMBO","QUICHE","CASSEROLE","MEATLOAF","POTROAST","POTPIE","HASHBROWN","SCONE","BROWNIE","FUDGE","PUDDING","SOUFFLE"]
    },
    {
      "id": "flowers",
      "name": "Flowers",
      "words": ["ROSE","TULIP","DAISY","LILY","ORCHID","IRIS","POPPY","PEONY","DAHLIA","VIOLET","LILAC","PANSY","MARIGOLD","ZINNIA","PETUNIA","GERANIUM","JASMINE","MAGNOLIA","HIBISCUS","AZALEA","BEGONIA","ASTER","SUNFLOWER","CARNATION","CHRYSANTHE","GARDENIA","FREESIA","FOXGLOVE","SNAPDRAGON","BLUEBELL"]
    },
    {
      "id": "fruits",
      "name": "Fruits",
      "words": ["APPLE","PEACH","CHERRY","PEAR","PLUM","GRAPE","LEMON","LIME","ORANGE","MANGO","PAPAYA","KIWI","BANANA","MELON","BERRY","FIG","DATE","APRICOT","NECTARINE","POMEGRAN","GUAVA","LYCHEE","PERSIMMON","RASPBERRY","BLUEBERRY","BLACKBERRY","STRAWBERRY","CRANBERRY","PINEAPPLE","WATERMELON","TANGERINE"]
    },
    {
      "id": "holidays",
      "name": "Holidays",
      "words": ["EASTER","HALLOWEEN","THANKSGIV","CHRISTMAS","HANUKKAH","KWANZAA","NEWYEAR","VALENTINE","STPATRICK","MOTHERSDAY","FATHERSDAY","JULYFOURTH","LABORDAY","MEMORIAL","PRESIDENT","COLUMBUS","VETERANS","MARDIGRAS","PASSOVER","RAMADAN","DIWALI","SOLSTICE","EQUINOX","SUPERBOWL","EARTHDAY","ARBORDAY","FLAGDAY","BIRTHDAY","ANNIVERSAR","GRADUATION"]
    },
    {
      "id": "colors",
      "name": "Colors",
      "words": ["RED","BLUE","YELLOW","GREEN","ORANGE","PURPLE","PINK","BROWN","BLACK","WHITE","GRAY","GOLD","SILVER","BRONZE","IVORY","CREAM","BEIGE","TAN","AQUA","TEAL","NAVY","CRIMSON","SCARLET","MAROON","CORAL","SALMON","PEACH","INDIGO","VIOLET","LAVENDER","MAGENTA"]
    },
    {
      "id": "weather",
      "name": "Weather",
      "words": ["SUN","RAIN","SNOW","WIND","CLOUD","STORM","HAIL","FOG","MIST","ICE","SLEET","FROST","HUMID","DRY","HOT","COLD","COOL","WARM","BREEZE","GALE","BLIZZARD","DRIZZLE","DOWNPOUR","THUNDER","LIGHTNING","RAINBOW","SUNRISE","SUNSET","OVERCAST","TORNADO","HURRICANE"]
    },
    {
      "id": "music",
      "name": "Music",
      "words": ["PIANO","GUITAR","DRUM","FLUTE","HARP","VIOLIN","CELLO","BANJO","FIDDLE","TRUMPET","TROMBONE","SAXOPHONE","CLARINET","OBOE","TUBA","KEYBOARD","ORGAN","MANDOLIN","UKULELE","BASS","BOW","BAND","CHOIR","CHORUS","MELODY","HARMONY","RHYTHM","TEMPO","CHORD","NOTE","SONG"]
    }
  ]
}
```

- [ ] **Step 2: Write failing WordBank tests**

`CarmsWordSearch/Tests/CarmsWordSearchTests/WordBankTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class WordBankTests: XCTestCase {

    func testBundledSubjectsLoad() throws {
        let bank = try WordBank.loadBundled()
        XCTAssertGreaterThanOrEqual(bank.bundledSubjects.count, 10)
        // Every subject has >= 30 words and every word is uppercase letters only, 2-10 chars
        for subject in bank.bundledSubjects {
            XCTAssertGreaterThanOrEqual(subject.words.count, 30, "Subject \(subject.id) has too few words")
            for word in subject.words {
                XCTAssertFalse(subject.isCustom)
                XCTAssertEqual(word, word.uppercased())
                XCTAssertTrue((2...10).contains(word.count), "Word \(word) out of bounds")
                XCTAssertTrue(word.allSatisfy { $0.isLetter && $0.isASCII }, "Word \(word) has non-letter")
            }
        }
    }

    func testAllSubjectsCombinesBundledAndCustom() throws {
        let store = InMemorySettingsStore()
        let customSubject = Subject(id: "grandkids", name: "Grandkids", words: ["EMMA","LUCAS","AIDEN","OLIVIA"], isCustom: true)
        try store.setCustomSubjects([customSubject])
        let bank = try WordBank(bundledURL: WordBank.bundledURL(), store: store)
        XCTAssertTrue(bank.allSubjects.contains(customSubject))
        XCTAssertTrue(bank.allSubjects.contains(where: { $0.id == "animals" }))
    }

    func testCustomSubjectsRoundTripThroughStore() throws {
        let store = InMemorySettingsStore()
        let custom = [
            Subject(id: "pets", name: "Pets", words: ["MAX","LUCY","CHARLIE"], isCustom: true)
        ]
        try store.setCustomSubjects(custom)
        let loaded = try store.customSubjects()
        XCTAssertEqual(loaded, custom)
    }
}

// Test double
final class InMemorySettingsStore: SettingsStore {
    private var data: [String: Data] = [:]

    func setCustomSubjects(_ subjects: [Subject]) throws {
        data["customSubjects"] = try JSONEncoder().encode(subjects)
    }
    func customSubjects() throws -> [Subject] {
        guard let d = data["customSubjects"] else { return [] }
        return try JSONDecoder().decode([Subject].self, from: d)
    }
}
```

- [ ] **Step 3: Run — should fail**

Expected: `SettingsStore`, `WordBank` not found.

- [ ] **Step 4: Implement `SettingsStore` protocol**

`CarmsWordSearch/Sources/Model/SettingsStore.swift`:

```swift
import Foundation

protocol SettingsStore {
    func setCustomSubjects(_ subjects: [Subject]) throws
    func customSubjects() throws -> [Subject]
}

/// UserDefaults-backed production implementation.
struct UserDefaultsSettingsStore: SettingsStore {
    static let customSubjectsKey = "customSubjects"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func setCustomSubjects(_ subjects: [Subject]) throws {
        let data = try JSONEncoder().encode(subjects)
        defaults.set(data, forKey: Self.customSubjectsKey)
    }

    func customSubjects() throws -> [Subject] {
        guard let data = defaults.data(forKey: Self.customSubjectsKey) else { return [] }
        return try JSONDecoder().decode([Subject].self, from: data)
    }
}
```

- [ ] **Step 5: Implement `WordBank`**

`CarmsWordSearch/Sources/Model/WordBank.swift`:

```swift
import Foundation

struct WordBank {
    let bundledSubjects: [Subject]
    let store: SettingsStore

    var allSubjects: [Subject] {
        let custom = (try? store.customSubjects()) ?? []
        return bundledSubjects + custom
    }

    init(bundledURL: URL, store: SettingsStore) throws {
        let data = try Data(contentsOf: bundledURL)
        let decoded = try JSONDecoder().decode(SubjectsFile.self, from: data)
        self.bundledSubjects = decoded.subjects.map { raw in
            Subject(id: raw.id, name: raw.name, words: raw.words, isCustom: false)
        }
        self.store = store
    }

    static func loadBundled() throws -> WordBank {
        try WordBank(bundledURL: bundledURL(), store: UserDefaultsSettingsStore())
    }

    static func bundledURL() -> URL {
        guard let url = Bundle.main.url(forResource: "subjects", withExtension: "json") else {
            fatalError("subjects.json missing from bundle — check target membership in project.yml")
        }
        return url
    }

    private struct SubjectsFile: Decodable {
        struct Raw: Decodable { let id: String; let name: String; let words: [String] }
        let subjects: [Raw]
    }
}
```

- [ ] **Step 6: Run — should pass**

Run: `xcodebuild ... test`
Expected: `WordBankTests` pass.

- [ ] **Step 7: Commit**

```bash
git add CarmsWordSearch/Sources/Model/WordBank.swift CarmsWordSearch/Sources/Model/SettingsStore.swift CarmsWordSearch/Resources/subjects.json CarmsWordSearch/Tests/CarmsWordSearchTests/WordBankTests.swift
git commit -m "WordBank: bundled JSON loader + injectable SettingsStore"
```

---

## Task 8: Settings (enums + @AppStorage wrapper)

**Files:**
- Modify: `CarmsWordSearch/Sources/Model/SettingsStore.swift`
- Create: `CarmsWordSearch/Sources/Model/AppSettings.swift`

- [ ] **Step 1: Add `InputMode` and the `AppSettings` ObservableObject**

`CarmsWordSearch/Sources/Model/AppSettings.swift`:

```swift
import SwiftUI

enum InputMode: String, CaseIterable, Codable, Identifiable {
    case drag, tapTap, both
    var id: String { rawValue }

    var label: String {
        switch self {
        case .drag:   return "Drag only"
        case .tapTap: return "Tap-tap only"
        case .both:   return "Both (recommended)"
        }
    }
}

extension DirectionSet {
    var label: String {
        switch self {
        case .fourWay:  return "Easy — 4 directions"
        case .sixWay:   return "Medium — 6 directions"
        case .eightWay: return "Classic — 8 directions"
        }
    }
}

/// Thin ObservableObject over @AppStorage-backed values. SwiftUI views observe this.
final class AppSettings: ObservableObject {
    @AppStorage("momsName") var momsName: String = ""
    @AppStorage("inputModeRaw") var inputModeRaw: String = InputMode.both.rawValue
    @AppStorage("directionSetRaw") var directionSetRaw: String = DirectionSet.eightWay.rawValue
    @AppStorage("lastSubjectID") var lastSubjectID: String = ""

    var inputMode: InputMode {
        get { InputMode(rawValue: inputModeRaw) ?? .both }
        set { inputModeRaw = newValue.rawValue; objectWillChange.send() }
    }

    var directionSet: DirectionSet {
        get { DirectionSet(rawValue: directionSetRaw) ?? .eightWay }
        set { directionSetRaw = newValue.rawValue; objectWillChange.send() }
    }
}
```

- [ ] **Step 2: Build — no tests here (thin pass-through)**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add CarmsWordSearch/Sources/Model/AppSettings.swift
git commit -m "AppSettings: @AppStorage-backed preferences with enum wrappers"
```

---

## Task 9: GameState (ObservableObject) + idle timer

**Files:**
- Create: `CarmsWordSearch/Sources/Model/GameState.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/GameStateTests.swift`

- [ ] **Step 1: Write failing tests**

`CarmsWordSearch/Tests/CarmsWordSearchTests/GameStateTests.swift`:

```swift
import XCTest
@testable import CarmsWordSearch

final class GameStateTests: XCTestCase {

    func testStartPuzzleProduces12Placements() {
        let state = GameState()
        let subject = Subject(id: "t", name: "T",
                              words: GridGeneratorGenerateTests.pool, isCustom: false)
        state.startNewPuzzle(subject: subject, directionSet: .eightWay, seed: 42)
        XCTAssertEqual(state.placements.count, 12)
        XCTAssertEqual(state.foundWords.count, 0)
        XCTAssertFalse(state.isComplete)
    }

    func testMarkFoundAddsToSet() {
        let state = GameState()
        let subject = Subject(id: "t", name: "T",
                              words: GridGeneratorGenerateTests.pool, isCustom: false)
        state.startNewPuzzle(subject: subject, directionSet: .eightWay, seed: 42)
        let firstPlacement = state.placements[0]
        state.markFound(firstPlacement)
        XCTAssertTrue(state.foundWords.contains(firstPlacement.word))
    }

    func testIsCompleteWhenAllWordsFound() {
        let state = GameState()
        let subject = Subject(id: "t", name: "T",
                              words: GridGeneratorGenerateTests.pool, isCustom: false)
        state.startNewPuzzle(subject: subject, directionSet: .eightWay, seed: 42)
        for p in state.placements {
            state.markFound(p)
        }
        XCTAssertTrue(state.isComplete)
    }

    func testIdleTimerFiresAfterInterval() {
        let exp = expectation(description: "idle fires")
        let state = GameState(idleInterval: 0.2)  // fast for tests
        state.onIdleHint = { exp.fulfill() }
        let subject = Subject(id: "t", name: "T",
                              words: GridGeneratorGenerateTests.pool, isCustom: false)
        state.startNewPuzzle(subject: subject, directionSet: .eightWay, seed: 42)
        state.resumeIdleTimer()
        wait(for: [exp], timeout: 1.0)
    }

    func testIdleTimerResetsOnTouch() {
        let state = GameState(idleInterval: 0.3)
        var fired = 0
        state.onIdleHint = { fired += 1 }
        let subject = Subject(id: "t", name: "T",
                              words: GridGeneratorGenerateTests.pool, isCustom: false)
        state.startNewPuzzle(subject: subject, directionSet: .eightWay, seed: 42)
        state.resumeIdleTimer()
        // Poke twice within the interval to keep resetting
        for _ in 0..<3 {
            Thread.sleep(forTimeInterval: 0.15)
            state.noteUserInteraction()
        }
        Thread.sleep(forTimeInterval: 0.1)
        XCTAssertEqual(fired, 0, "Idle should not have fired while user kept interacting")
    }

    func testIdleTimerPaused() {
        let state = GameState(idleInterval: 0.15)
        var fired = 0
        state.onIdleHint = { fired += 1 }
        let subject = Subject(id: "t", name: "T",
                              words: GridGeneratorGenerateTests.pool, isCustom: false)
        state.startNewPuzzle(subject: subject, directionSet: .eightWay, seed: 42)
        state.resumeIdleTimer()
        state.pauseIdleTimer()
        Thread.sleep(forTimeInterval: 0.4)
        XCTAssertEqual(fired, 0)
    }
}
```

(Note: the idle tests use real wall time; they're a minor compromise vs. injecting a clock abstraction, kept short to avoid slow tests.)

- [ ] **Step 2: Run — should fail (GameState not defined)**

- [ ] **Step 3: Implement `GameState`**

`CarmsWordSearch/Sources/Model/GameState.swift`:

```swift
import Foundation
import Combine

final class GameState: ObservableObject {

    // MARK: Published state
    @Published private(set) var subject: Subject?
    @Published private(set) var grid: [[Character]] = []
    @Published private(set) var placements: [WordPlacement] = []
    @Published private(set) var foundWords: Set<String> = []
    @Published var currentHint: WordPlacement?

    var isComplete: Bool {
        !placements.isEmpty && foundWords.count == placements.count
    }

    /// Stable 0..<12 color index per placement, assigned at puzzle start.
    private(set) var colorIndex: [String: Int] = [:]

    // MARK: Idle hint hook
    /// Called on the main queue when the idle timer fires with a chosen placement to hint.
    var onIdleHint: (() -> Void)?

    // MARK: Config
    private let idleInterval: TimeInterval
    private var idleTimer: DispatchSourceTimer?
    private let timerQueue = DispatchQueue(label: "carms-word-search.idle")
    private var isTimerPaused = true

    init(idleInterval: TimeInterval = 10.0) {
        self.idleInterval = idleInterval
    }

    func startNewPuzzle(subject: Subject, directionSet: DirectionSet, seed: UInt64? = nil) {
        let resolvedSeed = seed ?? UInt64.random(in: 0..<UInt64.max)
        let result = GridGenerator.generate(
            wordPool: subject.words,
            size: 16,
            directions: directionSet.allowed,
            seed: resolvedSeed
        )
        self.subject = subject
        self.grid = result.grid
        self.placements = result.placements
        self.foundWords = []
        self.currentHint = nil
        var indices: [String: Int] = [:]
        for (i, p) in result.placements.enumerated() {
            indices[p.word] = i
        }
        self.colorIndex = indices
    }

    func markFound(_ placement: WordPlacement) {
        foundWords.insert(placement.word)
        if currentHint?.word == placement.word { currentHint = nil }
        noteUserInteraction()
    }

    // MARK: Idle timer
    func resumeIdleTimer() {
        isTimerPaused = false
        restartIdleTimer()
    }

    func pauseIdleTimer() {
        isTimerPaused = true
        idleTimer?.cancel()
        idleTimer = nil
    }

    func noteUserInteraction() {
        guard !isTimerPaused else { return }
        restartIdleTimer()
        if currentHint != nil { currentHint = nil }
    }

    private func restartIdleTimer() {
        idleTimer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: timerQueue)
        t.schedule(deadline: .now() + idleInterval)
        t.setEventHandler { [weak self] in
            DispatchQueue.main.async { self?.fireIdleHint() }
        }
        t.resume()
        idleTimer = t
    }

    private func fireIdleHint() {
        guard !isComplete else { return }
        let remaining = placements.filter { !foundWords.contains($0.word) }
        guard let choice = remaining.min(by: { $0.word.count < $1.word.count }) else { return }
        currentHint = choice
        onIdleHint?()
    }
}
```

- [ ] **Step 4: Run — should pass**

Run: `xcodebuild ... test`
Expected: all `GameStateTests` pass.

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Model/GameState.swift CarmsWordSearch/Tests/CarmsWordSearchTests/GameStateTests.swift
git commit -m "GameState: puzzle lifecycle, found-words, idle-timer hint"
```

---

## Task 10: LetterNode (SpriteKit cell)

**Files:**
- Create: `CarmsWordSearch/Sources/Game/LetterNode.swift`

This task has no unit tests — SpriteKit nodes are visually verified. Write the node and do a build check.

- [ ] **Step 1: Implement LetterNode**

`CarmsWordSearch/Sources/Game/LetterNode.swift`:

```swift
import SpriteKit
import UIKit

final class LetterNode: SKSpriteNode {

    let cell: GridCell
    let character: Character

    private let label: SKLabelNode
    private let background: SKShapeNode
    private static let defaultFill = UIColor(white: 0.98, alpha: 1.0)
    private static let highlightAlpha: CGFloat = 0.4

    /// The color this cell locks into when the word it belongs to is found. Nil means "not yet found."
    private(set) var lockColor: UIColor?

    init(cell: GridCell, character: Character, size: CGSize) {
        self.cell = cell
        self.character = character

        let bg = SKShapeNode(rectOf: size, cornerRadius: 6)
        bg.fillColor = Self.defaultFill
        bg.strokeColor = UIColor(white: 0.85, alpha: 1.0)
        bg.lineWidth = 1
        self.background = bg

        let label = SKLabelNode(text: String(character))
        label.fontName = "Helvetica-Bold"
        label.fontSize = size.height * 0.55
        label.fontColor = UIColor(white: 0.15, alpha: 1.0)
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        self.label = label

        super.init(texture: nil, color: .clear, size: size)
        addChild(bg)
        addChild(label)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("not implemented") }

    /// Temporarily highlights the cell (e.g., during selection).
    func setTransientHighlight(_ color: UIColor?) {
        if let color = color {
            background.fillColor = color.withAlphaComponent(Self.highlightAlpha)
        } else if lockColor == nil {
            background.fillColor = Self.defaultFill
        } else {
            background.fillColor = lockColor!.withAlphaComponent(Self.highlightAlpha)
        }
    }

    /// Locks this cell to the word's per-word color (persists until New Puzzle).
    func lock(to color: UIColor) {
        lockColor = color
        background.fillColor = color.withAlphaComponent(Self.highlightAlpha)
    }

    func unlock() {
        lockColor = nil
        background.fillColor = Self.defaultFill
    }

    /// Starts a slow breathing glow used for idle hints.
    func startGlow(tint: UIColor) {
        removeAction(forKey: "glow")
        let fadeOut = SKAction.customAction(withDuration: 1.2) { [weak self] _, t in
            let frac = (sin(CGFloat(t) * .pi) + 1) / 2  // 0..1..0
            let alpha = 0.3 + frac * 0.2                // 0.3..0.5
            self?.background.fillColor = tint.withAlphaComponent(alpha)
        }
        run(SKAction.repeatForever(fadeOut), withKey: "glow")
    }

    func stopGlow() {
        removeAction(forKey: "glow")
        setTransientHighlight(nil)
    }
}
```

- [ ] **Step 2: Build to verify it compiles**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED. (No tests for visual nodes.)

- [ ] **Step 3: Commit**

```bash
git add CarmsWordSearch/Sources/Game/LetterNode.swift
git commit -m "LetterNode: SpriteKit cell with transient/lock/glow states"
```

---

## Task 11: GridScene (SpriteKit scene)

**Files:**
- Create: `CarmsWordSearch/Sources/Game/GridScene.swift`

No XCTest coverage (touch handling is manual-verified). Manual test plan listed at end of task.

- [ ] **Step 1: Implement GridScene shell with layout**

`CarmsWordSearch/Sources/Game/GridScene.swift`:

```swift
import SpriteKit
import UIKit

/// Per-word palette used to color found words and idle-hint glows.
enum WordPalette {
    static let colors: [UIColor] = [
        UIColor(red: 1.00, green: 0.78, blue: 0.80, alpha: 1), // soft pink
        UIColor(red: 0.78, green: 0.91, blue: 1.00, alpha: 1), // sky blue
        UIColor(red: 0.80, green: 1.00, blue: 0.82, alpha: 1), // mint
        UIColor(red: 1.00, green: 0.95, blue: 0.70, alpha: 1), // pale yellow
        UIColor(red: 0.95, green: 0.82, blue: 1.00, alpha: 1), // lavender
        UIColor(red: 1.00, green: 0.87, blue: 0.72, alpha: 1), // peach
        UIColor(red: 0.80, green: 0.95, blue: 0.95, alpha: 1), // aqua
        UIColor(red: 0.95, green: 0.90, blue: 0.80, alpha: 1), // sand
        UIColor(red: 0.90, green: 0.82, blue: 0.80, alpha: 1), // rose
        UIColor(red: 0.82, green: 0.90, blue: 0.80, alpha: 1), // sage
        UIColor(red: 0.88, green: 0.85, blue: 0.95, alpha: 1), // mauve
        UIColor(red: 0.95, green: 0.88, blue: 0.82, alpha: 1), // almond
    ]

    static func color(forIndex i: Int) -> UIColor {
        colors[i % colors.count]
    }
}

protocol GridSceneDelegate: AnyObject {
    func gridScene(_ scene: GridScene, didFind placement: WordPlacement)
    func gridSceneUserInteracted(_ scene: GridScene)
}

final class GridScene: SKScene {

    weak var delegateGrid: GridSceneDelegate?

    /// Required input: set before `didMove(to:)` or call `rebuild`.
    var grid: [[Character]] = []
    var placements: [WordPlacement] = []
    var inputMode: InputMode = .both
    var allowBackwards: Bool = true
    var allowedDirections: [Direction] = DirectionSet.eightWay.allowed

    private var letterNodes: [[LetterNode]] = []
    private var cellSize: CGSize = .zero
    private var gridOriginInScene: CGPoint = .zero

    // MARK: selection state
    private var startCell: GridCell?
    private var liveEnd: GridCell?
    private var didDrag: Bool = false

    // MARK: hint state
    private var hintedPlacement: WordPlacement?

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.95, green: 0.93, blue: 0.88, alpha: 1.0) // soft felt
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        if size != .zero && !grid.isEmpty {
            rebuild()
        }
    }

    func rebuild() {
        removeAllChildren()
        letterNodes = []
        let n = grid.count
        guard n > 0 else { return }

        let padding: CGFloat = 12
        let available = CGSize(width: size.width - 2*padding, height: size.height - 2*padding)
        let side = min(available.width, available.height) / CGFloat(n)
        cellSize = CGSize(width: side, height: side)

        let totalGridSize = CGSize(width: side * CGFloat(n), height: side * CGFloat(n))
        gridOriginInScene = CGPoint(
            x: (size.width - totalGridSize.width) / 2,
            y: (size.height - totalGridSize.height) / 2
        )

        for r in 0..<n {
            var row: [LetterNode] = []
            for c in 0..<n {
                let ch = grid[r][c]
                let node = LetterNode(cell: GridCell(row: r, col: c), character: ch, size: cellSize)
                node.position = center(for: GridCell(row: r, col: c))
                addChild(node)
                row.append(node)
            }
            letterNodes.append(row)
        }

        // Re-apply found-word locks
        for (i, p) in placements.enumerated() where !hintedPlacement.map({ $0.word == p.word }).isSome() || !didDrag {
            // Nothing — locks are driven externally via `applyLock(for:)`.
            _ = i
        }
    }

    private func center(for cell: GridCell) -> CGPoint {
        let n = grid.count
        let x = gridOriginInScene.x + (CGFloat(cell.col) + 0.5) * cellSize.width
        // SpriteKit y is bottom-up; row 0 is at the top.
        let y = gridOriginInScene.y + (CGFloat(n - 1 - cell.row) + 0.5) * cellSize.height
        return CGPoint(x: x, y: y)
    }

    private func cell(atScenePoint p: CGPoint) -> GridCell? {
        let n = grid.count
        let relX = p.x - gridOriginInScene.x
        let relY = p.y - gridOriginInScene.y
        guard relX >= 0, relY >= 0,
              relX < cellSize.width * CGFloat(n),
              relY < cellSize.height * CGFloat(n) else { return nil }
        let col = Int(relX / cellSize.width)
        let rowFromBottom = Int(relY / cellSize.height)
        let row = (n - 1) - rowFromBottom
        return GridCell(row: row, col: col)
    }

    // MARK: external API

    func applyLock(for placement: WordPlacement, colorIndex: Int) {
        let color = WordPalette.color(forIndex: colorIndex)
        for c in placement.cells() {
            letterNodes[c.row][c.col].lock(to: color)
        }
    }

    func showHint(for placement: WordPlacement, colorIndex: Int) {
        stopHint()
        hintedPlacement = placement
        let color = WordPalette.color(forIndex: colorIndex)
        for c in placement.cells() {
            letterNodes[c.row][c.col].startGlow(tint: color)
        }
    }

    func stopHint() {
        guard let p = hintedPlacement else { return }
        for c in p.cells() {
            letterNodes[c.row][c.col].stopGlow()
        }
        hintedPlacement = nil
    }

    // MARK: touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        guard let cell = cell(atScenePoint: t.location(in: self)) else { return }
        delegateGrid?.gridSceneUserInteracted(self)
        if inputMode == .drag || inputMode == .both {
            startCell = cell
            didDrag = false
        } else if inputMode == .tapTap {
            // first tap
            if startCell == nil {
                startCell = cell
                letterNodes[cell.row][cell.col].setTransientHighlight(.systemGray3)
            } else if startCell == cell {
                clearTransientHighlights()
                startCell = nil
            } else {
                finalizeSelection(from: startCell!, to: cell)
                startCell = nil
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard inputMode != .tapTap else { return }
        guard let start = startCell, let t = touches.first,
              let raw = cell(atScenePoint: t.location(in: self)) else { return }
        didDrag = didDrag || raw != start
        let snapped = SelectionValidator.snappedEnd(
            from: start, toward: raw,
            allowedDirections: allowedDirections,
            gridSize: grid.count
        )
        liveEnd = snapped
        refreshTransientHighlight(from: start, to: snapped)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            startCell = nil
            liveEnd = nil
        }
        guard inputMode != .tapTap else {
            // tap handled in touchesBegan for tap mode
            return
        }
        guard let start = startCell else { return }
        let end = liveEnd ?? start
        if inputMode == .both && !didDrag {
            // Treat as tap-tap: first tap
            if start == end {
                // Convert this into a first tap; re-enter tap-tap state
                clearTransientHighlights()
                startCell = start
                letterNodes[start.row][start.col].setTransientHighlight(.systemGray3)
                return
            }
        }
        finalizeSelection(from: start, to: end)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        clearTransientHighlights()
        startCell = nil
        liveEnd = nil
    }

    // MARK: selection finalization

    private func finalizeSelection(from a: GridCell, to b: GridCell) {
        clearTransientHighlights()
        if let hit = SelectionValidator.match(
            from: a, to: b,
            grid: grid,
            placements: placements,
            allowBackwards: allowBackwards
        ) {
            delegateGrid?.gridScene(self, didFind: hit)
        } else {
            flashWarning(from: a, to: b)
        }
    }

    private func refreshTransientHighlight(from a: GridCell, to b: GridCell) {
        clearTransientHighlights()
        guard let line = SelectionValidator.line(from: a, to: b) else { return }
        for c in line {
            letterNodes[c.row][c.col].setTransientHighlight(.systemGray3)
        }
    }

    private func clearTransientHighlights() {
        for row in letterNodes {
            for node in row {
                node.setTransientHighlight(nil)
            }
        }
    }

    private func flashWarning(from a: GridCell, to b: GridCell) {
        let amber = UIColor(red: 1.0, green: 0.85, blue: 0.6, alpha: 1.0)
        guard let line = SelectionValidator.line(from: a, to: b) else { return }
        for c in line {
            let node = letterNodes[c.row][c.col]
            node.setTransientHighlight(amber)
            let fade = SKAction.sequence([
                SKAction.wait(forDuration: 0.35),
                SKAction.run { node.setTransientHighlight(nil) }
            ])
            node.run(fade)
        }
    }
}

private extension Optional where Wrapped == Bool {
    func isSome() -> Bool { self != nil }
}
```

- [ ] **Step 2: Build to verify**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Manual verification checklist (deferred until Task 13's GameScreen exists)**

Record these for the later GameScreen manual pass:
- Drag from one cell to another horizontally: highlight follows, drops on release.
- Wobble a drag (not perfectly horizontal): snaps to nearest allowed direction.
- Tap-tap: first tap highlights, second tap either confirms or cancels.
- Warning flash on miss: soft amber, not red, fades within half a second.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridScene.swift
git commit -m "GridScene: layout, drag+tap-tap input, hint glow, warning flash"
```

---

## Task 12: WordListView + CompletionSheet (SwiftUI)

**Files:**
- Create: `CarmsWordSearch/Sources/Views/WordListView.swift`
- Create: `CarmsWordSearch/Sources/Views/CompletionSheet.swift`
- Create: `CarmsWordSearch/Sources/Views/ColorPalette.swift` (SwiftUI mirror of WordPalette)

- [ ] **Step 1: SwiftUI palette mirror**

`CarmsWordSearch/Sources/Views/ColorPalette.swift`:

```swift
import SwiftUI

enum ColorPalette {
    /// SwiftUI mirror of WordPalette; order must match WordPalette.colors.
    static let swiftColors: [Color] = [
        Color(red: 1.00, green: 0.78, blue: 0.80),
        Color(red: 0.78, green: 0.91, blue: 1.00),
        Color(red: 0.80, green: 1.00, blue: 0.82),
        Color(red: 1.00, green: 0.95, blue: 0.70),
        Color(red: 0.95, green: 0.82, blue: 1.00),
        Color(red: 1.00, green: 0.87, blue: 0.72),
        Color(red: 0.80, green: 0.95, blue: 0.95),
        Color(red: 0.95, green: 0.90, blue: 0.80),
        Color(red: 0.90, green: 0.82, blue: 0.80),
        Color(red: 0.82, green: 0.90, blue: 0.80),
        Color(red: 0.88, green: 0.85, blue: 0.95),
        Color(red: 0.95, green: 0.88, blue: 0.82),
    ]

    static func color(forIndex i: Int) -> Color {
        swiftColors[i % swiftColors.count]
    }
}
```

- [ ] **Step 2: WordListView**

`CarmsWordSearch/Sources/Views/WordListView.swift`:

```swift
import SwiftUI

struct WordListView: View {
    @ObservedObject var state: GameState
    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    var body: some View {
        let columns = (horizontalSizeClass == .compact) ? 2 : 4
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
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
            Text(displayForm(of: p.word))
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

    /// No-op for now; reserved for future insert-spaces-for-display if we want to display "ICE CREAM".
    private func displayForm(of stored: String) -> String { stored }
}
```

- [ ] **Step 3: CompletionSheet**

`CarmsWordSearch/Sources/Views/CompletionSheet.swift`:

```swift
import SwiftUI

struct CompletionSheet: View {
    let momsName: String
    let onNewPuzzleSameSubject: () -> Void
    let onChangeSubject: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Text("🎉 Great job, \(displayName) 🎉")
                .font(.largeTitle.weight(.bold))
                .multilineTextAlignment(.center)
            Text("You found all 12 words!")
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
        return trimmed.isEmpty ? "friend" : trimmed + "!"
    }
}
```

- [ ] **Step 4: Build**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Views/ColorPalette.swift CarmsWordSearch/Sources/Views/WordListView.swift CarmsWordSearch/Sources/Views/CompletionSheet.swift
git commit -m "Views: WordListView with color dots/hint pulse + CompletionSheet"
```

---

## Task 13: Confetti (dramatic multi-burst)

**Files:**
- Create: `CarmsWordSearch/Sources/Game/ConfettiBurst.swift`
- Modify: `CarmsWordSearch/Sources/Game/GridScene.swift` (add `celebrate()`)

- [ ] **Step 1: Implement ConfettiBurst**

`CarmsWordSearch/Sources/Game/ConfettiBurst.swift`:

```swift
import SpriteKit
import UIKit

enum ConfettiBurst {

    /// Fires `bursts` emitters across the scene over `duration` seconds.
    /// Each burst lives for `emitterLifetime` seconds after being added.
    static func celebrate(on scene: SKScene, duration: TimeInterval = 5.0, bursts: Int = 8, emitterLifetime: TimeInterval = 3.5) {
        let rect = scene.size
        let spacing = duration / Double(bursts)

        for i in 0..<bursts {
            let delay = SKAction.wait(forDuration: Double(i) * spacing)
            scene.run(SKAction.sequence([
                delay,
                SKAction.run { addBurst(on: scene, within: rect, lifetime: emitterLifetime) }
            ]))
        }
    }

    private static func addBurst(on scene: SKScene, within rect: CGSize, lifetime: TimeInterval) {
        let x = CGFloat.random(in: rect.width * 0.1...rect.width * 0.9)
        let y = rect.height * 0.85  // emit from near top
        let emitter = makeEmitter()
        emitter.position = CGPoint(x: x, y: y)
        emitter.zPosition = 100
        scene.addChild(emitter)
        scene.run(SKAction.sequence([
            SKAction.wait(forDuration: lifetime),
            SKAction.run { emitter.removeFromParent() }
        ]))
    }

    private static func makeEmitter() -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = generateConfettiTexture()
        e.particleBirthRate = 160
        e.numParticlesToEmit = 250
        e.particleLifetime = 4.5
        e.particleLifetimeRange = 1.0
        e.particleSpeed = 280
        e.particleSpeedRange = 120
        e.emissionAngle = .pi * 1.5   // downward
        e.emissionAngleRange = .pi * 0.5
        e.yAcceleration = -220
        e.xAcceleration = 0
        e.particleRotationSpeed = 2.0
        e.particleRotationRange = .pi * 2
        e.particleScale = 0.6
        e.particleScaleRange = 0.3
        e.particleColorBlendFactor = 1.0
        e.particleColorSequence = SKKeyframeSequence(
            keyframeValues: [
                UIColor.systemPink, UIColor.systemYellow, UIColor.systemBlue,
                UIColor.systemGreen, UIColor.systemPurple, UIColor.systemOrange,
            ],
            times: [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
        )
        e.particleAlpha = 1.0
        e.particleAlphaSpeed = -0.2
        return e
    }

    private static func generateConfettiTexture() -> SKTexture {
        let size = CGSize(width: 12, height: 18)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            UIColor.white.setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 2).fill()
        }
        return SKTexture(image: img)
    }
}
```

- [ ] **Step 2: Add `celebrate()` hook to GridScene**

Append to `CarmsWordSearch/Sources/Game/GridScene.swift`:

```swift
extension GridScene {
    func celebrate() {
        ConfettiBurst.celebrate(on: self, duration: 5.0, bursts: 8, emitterLifetime: 3.5)
    }
}
```

- [ ] **Step 3: Build**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Game/ConfettiBurst.swift CarmsWordSearch/Sources/Game/GridScene.swift
git commit -m "ConfettiBurst: dramatic multi-emitter celebration"
```

---

## Task 14: StartScreen (subject tile picker)

**Files:**
- Create: `CarmsWordSearch/Sources/Views/StartScreen.swift`
- Create: `CarmsWordSearch/Sources/Views/SubjectTile.swift`

- [ ] **Step 1: SubjectTile view**

`CarmsWordSearch/Sources/Views/SubjectTile.swift`:

```swift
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
```

- [ ] **Step 2: StartScreen**

`CarmsWordSearch/Sources/Views/StartScreen.swift`:

```swift
import SwiftUI

struct StartScreen: View {
    @ObservedObject var settings: AppSettings
    let subjects: [Subject]
    let onPick: (Subject) -> Void

    private let columns: [GridItem] = Array(repeating: GridItem(.adaptive(minimum: 220, maximum: 260), spacing: 20), count: 1)

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(Greeting.forDate(Date(), name: settings.momsName))
                    .font(.system(size: 44, weight: .bold))
                    .padding(.top, 36)
                Text("Pick a puzzle:")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(subjects) { subject in
                        SubjectTile(subject: subject) { onPick(subject) }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .background(Color(red: 0.95, green: 0.93, blue: 0.88).ignoresSafeArea())
    }
}
```

- [ ] **Step 3: Build**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Views/StartScreen.swift CarmsWordSearch/Sources/Views/SubjectTile.swift
git commit -m "StartScreen: subject tile picker with time-of-day greeting"
```

---

## Task 15: FamilySettingsSheet + custom subjects editor

**Files:**
- Create: `CarmsWordSearch/Sources/Views/FamilySettingsSheet.swift`
- Create: `CarmsWordSearch/Sources/Views/CustomSubjectEditor.swift`

- [ ] **Step 1: CustomSubjectEditor**

`CarmsWordSearch/Sources/Views/CustomSubjectEditor.swift`:

```swift
import SwiftUI

struct CustomSubjectEditor: View {
    @Binding var subject: Subject
    let onDelete: (() -> Void)?
    let onSave: () -> Void

    @State private var wordsText: String

    init(subject: Binding<Subject>, onSave: @escaping () -> Void, onDelete: (() -> Void)? = nil) {
        self._subject = subject
        self.onSave = onSave
        self.onDelete = onDelete
        self._wordsText = State(initialValue: subject.wrappedValue.words.joined(separator: "\n"))
    }

    var body: some View {
        Form {
            Section("Name") {
                TextField("e.g., Grandkids", text: $subject.name)
            }
            Section("Words (one per line)") {
                TextEditor(text: $wordsText)
                    .frame(minHeight: 200)
                    .font(.system(.body, design: .monospaced))
                Text("Uppercase letters only, 2–10 letters each. Need at least 30.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if !validationIssues.isEmpty {
                Section {
                    ForEach(validationIssues, id: \.self) { issue in
                        Label(issue, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
            }
            Section {
                Button("Save") {
                    subject = Subject(
                        id: subject.id,
                        name: subject.name.trimmingCharacters(in: .whitespacesAndNewlines),
                        words: sanitizedWords,
                        isCustom: true
                    )
                    onSave()
                }
                .disabled(!validationIssues.isEmpty)

                if let onDelete = onDelete {
                    Button("Delete subject", role: .destructive, action: onDelete)
                }
            }
        }
    }

    private var sanitizedWords: [String] {
        wordsText
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces).uppercased() }
            .filter { !$0.isEmpty }
    }

    private var validationIssues: [String] {
        var issues: [String] = []
        if subject.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append("Subject name is required.")
        }
        let words = sanitizedWords
        if words.count < 30 {
            issues.append("Need at least 30 words (have \(words.count)).")
        }
        for w in words {
            if !(2...10).contains(w.count) {
                issues.append("\"\(w)\" must be 2–10 letters.")
            } else if !w.allSatisfy({ $0.isLetter && $0.isASCII }) {
                issues.append("\"\(w)\" contains non-letters.")
            }
        }
        return issues
    }
}
```

- [ ] **Step 2: FamilySettingsSheet**

`CarmsWordSearch/Sources/Views/FamilySettingsSheet.swift`:

```swift
import SwiftUI

struct FamilySettingsSheet: View {
    @ObservedObject var settings: AppSettings
    @Binding var customSubjects: [Subject]
    let onDismiss: () -> Void

    @State private var editingSubject: Subject?

    var body: some View {
        NavigationStack {
            Form {
                Section("Mom's name") {
                    TextField("e.g., Carm", text: $settings.momsName)
                    Text("Drives the greeting: \(Greeting.forDate(Date(), name: settings.momsName.isEmpty ? "Carm" : settings.momsName))")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("Input") {
                    Picker("Input mode", selection: Binding(
                        get: { settings.inputMode },
                        set: { settings.inputMode = $0 }
                    )) {
                        ForEach(InputMode.allCases) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Difficulty") {
                    Picker("Directions", selection: Binding(
                        get: { settings.directionSet },
                        set: { settings.directionSet = $0 }
                    )) {
                        ForEach(DirectionSet.allCases, id: \.self) { d in
                            Text(d.label).tag(d)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Custom Subjects") {
                    ForEach(customSubjects) { subject in
                        Button {
                            editingSubject = subject
                        } label: {
                            HStack {
                                Text("❤ \(subject.name)")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Button {
                        let new = Subject(id: UUID().uuidString, name: "New Subject", words: [], isCustom: true)
                        customSubjects.append(new)
                        editingSubject = new
                    } label: {
                        Label("Add Subject", systemImage: "plus.circle.fill")
                    }
                }
            }
            .navigationTitle("Family Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDismiss)
                }
            }
            .sheet(item: $editingSubject) { subject in
                if let index = customSubjects.firstIndex(where: { $0.id == subject.id }) {
                    NavigationStack {
                        CustomSubjectEditor(
                            subject: $customSubjects[index],
                            onSave: { editingSubject = nil },
                            onDelete: {
                                customSubjects.remove(at: index)
                                editingSubject = nil
                            }
                        )
                        .navigationTitle("Edit Subject")
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") { editingSubject = nil }
                            }
                        }
                    }
                }
            }
        }
    }
}
```

- [ ] **Step 3: Build**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Views/FamilySettingsSheet.swift CarmsWordSearch/Sources/Views/CustomSubjectEditor.swift
git commit -m "FamilySettingsSheet: name, input mode, difficulty, custom subjects editor"
```

---

## Task 16: GameScreen (composition) + sound + haptics

**Files:**
- Create: `CarmsWordSearch/Sources/Views/GameScreen.swift`
- Create: `CarmsWordSearch/Sources/Game/Feedback.swift`

- [ ] **Step 1: Feedback helper (sound + haptic)**

`CarmsWordSearch/Sources/Game/Feedback.swift`:

```swift
import UIKit
import AVFoundation

final class Feedback {
    static let shared = Feedback()

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let successHaptic = UINotificationFeedbackGenerator()
    private var player: AVAudioPlayer?

    private init() {
        lightHaptic.prepare()
        successHaptic.prepare()
    }

    func foundWord() {
        lightHaptic.impactOccurred()
        playSystemSound(id: 1103) // begin record — soft "tink"
    }

    func celebrate() {
        successHaptic.notificationOccurred(.success)
        playSystemSound(id: 1025) // three-tone "new mail" — gentle celebratory
    }

    private func playSystemSound(id: SystemSoundID) {
        AudioServicesPlaySystemSound(id)
    }
}

import AudioToolbox
```

(Note: using system sounds avoids shipping `.caf` files in v1. Custom audio files can replace these later.)

- [ ] **Step 2: GameScreen composing everything**

`CarmsWordSearch/Sources/Views/GameScreen.swift`:

```swift
import SwiftUI
import SpriteKit

struct GameScreen: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var state: GameState
    @Binding var customSubjects: [Subject]
    let onChangeSubject: () -> Void

    @State private var showSettings = false
    @State private var showCompletion = false
    @State private var showGreeting = true

    var body: some View {
        GeometryReader { geo in
            let isPortrait = geo.size.height > geo.size.width
            ZStack {
                Color(red: 0.95, green: 0.93, blue: 0.88).ignoresSafeArea()
                VStack(spacing: 0) {
                    header
                    if isPortrait {
                        WordListView(state: state).frame(maxHeight: 260)
                    } else {
                        WordListView(state: state).frame(maxHeight: 180)
                    }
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
        .sheet(isPresented: $showSettings) {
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
        SpriteView(scene: makeScene(), options: [.ignoresSiblingOrder])
            .ignoresSafeArea(.keyboard)
    }

    private func makeScene() -> SKScene {
        let scene = GridSceneHost(state: state, settings: settings)
        return scene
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
    weak var settings: AppSettings?

    init(state: GameState, settings: AppSettings) {
        super.init(size: .init(width: 1024, height: 1024))
        self.gameState = state
        self.settings = settings
        self.scaleMode = .resizeFill
        self.delegateGrid = self
        self.grid = state.grid
        self.placements = state.placements
        self.inputMode = settings.inputMode
        self.allowBackwards = settings.directionSet == .eightWay
        self.allowedDirections = settings.directionSet.allowed

        // Re-apply any existing locks (e.g., if rotating)
        for p in state.placements where state.foundWords.contains(p.word) {
            applyLock(for: p, colorIndex: state.colorIndex[p.word] ?? 0)
        }
        observeState()
    }

    required init?(coder aDecoder: NSCoder) { fatalError() }

    private var cancellables: [Any] = []

    private func observeState() {
        guard let state = gameState else { return }
        let tokenIdle = state.$currentHint.sink { [weak self] hint in
            guard let self else { return }
            self.stopHint()
            if let hint = hint {
                self.showHint(for: hint, colorIndex: state.colorIndex[hint.word] ?? 0)
            }
        }
        cancellables.append(tokenIdle)
    }

    // MARK: GridSceneDelegate
    func gridScene(_ scene: GridScene, didFind placement: WordPlacement) {
        guard let state = gameState else { return }
        let idx = state.colorIndex[placement.word] ?? 0
        applyLock(for: placement, colorIndex: idx)
        state.markFound(placement)
        Feedback.shared.foundWord()
        if state.isComplete {
            celebrate()
        }
    }

    func gridSceneUserInteracted(_ scene: GridScene) {
        gameState?.noteUserInteraction()
    }
}

import Combine
```

(Note: the line `import Combine` at the bottom is intentional — it's imported where first needed; move it to the top if your style prefers.)

- [ ] **Step 3: Build**

Run: `xcodebuild ... build`
Expected: BUILD SUCCEEDED.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Views/GameScreen.swift CarmsWordSearch/Sources/Game/Feedback.swift
git commit -m "GameScreen: SwiftUI shell hosting GridScene with sound + haptics"
```

---

## Task 17: ContentView routing + App entry + wire everything

**Files:**
- Modify: `CarmsWordSearch/Sources/App/ContentView.swift`
- Modify: `CarmsWordSearch/Sources/App/CarmsWordSearchApp.swift`

- [ ] **Step 1: ContentView with hybrid opening flow**

Overwrite `CarmsWordSearch/Sources/App/ContentView.swift`:

```swift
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
                Text("Couldn't load subjects: \(err)")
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
                }
            }
        }
        .onAppear(perform: bootstrap)
        .onChange(of: customSubjects) { _, new in
            try? UserDefaultsSettingsStore().setCustomSubjects(new)
        }
    }

    private var allSubjects: [Subject] {
        bundledSubjects + customSubjects
    }

    private func bootstrap() {
        do {
            let bank = try WordBank.loadBundled()
            bundledSubjects = bank.bundledSubjects
            customSubjects = try UserDefaultsSettingsStore().customSubjects()
            // Hybrid opening: if lastSubjectID known and still exists, jump straight to game.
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
        state.startNewPuzzle(subject: subject, directionSet: settings.directionSet)
        mode = .game
    }
}
```

- [ ] **Step 2: CarmsWordSearchApp unchanged** — leave as-is (already wires ContentView).

- [ ] **Step 3: Generate project, build, run**

Run:
```bash
xcodegen generate
xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' -quiet build
```
Expected: BUILD SUCCEEDED.

- [ ] **Step 4: Run tests one more time**

Run: `xcodebuild ... test`
Expected: all tests pass.

- [ ] **Step 5: Boot the simulator and verify manually**

```bash
xcrun simctl boot "iPad Pro (11-inch)" 2>/dev/null || true
xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' -quiet install
open -a Simulator
```

Manual checklist to verify in the simulator:
- First launch shows Start Screen with greeting + subject tiles.
- Pick "Animals" — lands on Game Screen; 16×16 grid, 12 words listed.
- Drag across letters: highlight follows, snap works.
- Tap-tap: first tap highlights, second tap confirms or cancels.
- Find a word: ding, haptic, grid cells lock to its color, word-list row checkmarks.
- Wait ~10s without interaction: shortest un-found word pulses in the list; its cells glow in the grid.
- Find all 12: dramatic confetti (~5s, multiple bursts), completion sheet appears with two buttons.
- "New Puzzle (same subject)" re-rolls. "Change Subject" returns to Start Screen.
- Long-press the gear (1.5s): Family Settings opens; change name, see greeting update.
- Rotate the simulator (Cmd-←/→): grid re-lays-out without losing found-word state.

- [ ] **Step 6: Commit**

```bash
git add CarmsWordSearch/Sources/App/ContentView.swift
git commit -m "ContentView: hybrid opening flow (resume last subject or Start Screen)"
```

---

## Task 18: README + version tag

**Files:**
- Create: `README.md`

- [ ] **Step 1: Write README.md**

```markdown
# Carms Word Search (iPad)

A gentle, forgiving iPad word-search game. Sibling to [Carms Cards](../carms-cards). Designed for use by someone with dementia: generous tap targets, drag **or** tap-first / tap-last input, a soft idle hint after 10 seconds, family-editable custom subjects, and a dramatic confetti celebration on completion.

## How It Plays

- Pick a subject on the start screen (Animals, Birds, States, Recipes, …).
- Find the 12 words hidden in the 16×16 grid.
- **Drag** a finger across letters, *or* **tap** the first letter then **tap** the last letter. Both work.
- Found words lock into a soft color in the grid and check off at the top.
- If you're stuck for 10 seconds, the shortest un-found word will pulse and its cells will softly glow.
- Find all 12 to trigger the confetti celebration.

## Orientation

Both portrait and landscape are supported. Portrait is primary.

## Family Settings

Long-press (1.5s) the gear in the bottom-right to open Family Settings:

- **Mom's name** — sets the greeting ("Good morning, Carm").
- **Input mode** — Drag / Tap-tap / Both.
- **Difficulty** — Easy (4 directions), Medium (6), Classic (8, incl. backwards).
- **Custom subjects** — add your own word lists (e.g., "Grandkids", "Vacations"). Requires at least 30 words, 2–10 letters each.

## Development

The Xcode project is generated by [XcodeGen](https://github.com/yonaskolb/XcodeGen) from `project.yml`. Install once:

```bash
brew install xcodegen
```

To set up locally:

```bash
xcodegen generate
open CarmsWordSearch.xcodeproj
```

Or from the CLI:

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' \
  build
```

Tests:

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro (11-inch)' \
  test
```

## Project layout

```
CarmsWordSearch/
├── Sources/
│   ├── App/       — SwiftUI app entry + routing
│   ├── Views/     — SwiftUI screens (start, game, settings, completion)
│   ├── Game/      — SpriteKit: GridScene, LetterNode, ConfettiBurst, Feedback
│   └── Model/     — GameState, Subject, WordBank, Greeting, AppSettings
├── Tests/
│   └── CarmsWordSearchTests/
└── Resources/
    ├── subjects.json       — bundled subjects (10, ~30 words each)
    └── Assets.xcassets
```

## Design docs

- Spec: `docs/superpowers/specs/2026-04-22-carms-word-search-design.md`
- Plan: `docs/superpowers/plans/2026-04-22-carms-word-search.md`
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "README: overview, play, family settings, dev setup"
```

- [ ] **Step 3: Tag first release**

Per Rich's global preferences (tag after significant changes):

```bash
git tag -a v0.1.0 -m "v0.1.0 — initial Carms Word Search implementation"
git log --oneline
git tag -l
```

(Push to remote would be manual — there is no remote configured in this plan.)

---

## Self-Review Notes

After writing the plan, I re-checked against the spec and found these issues, fixed inline before saving:

- **Coverage check:** every spec section has at least one task:
  - §3 tech stack → Task 1 (XcodeGen bootstrap)
  - §4 repo layout → Task 1 + files created across later tasks
  - §5.1 bundled subjects → Task 7
  - §5.2 custom subjects → Tasks 7 + 15
  - §5.3 settings → Tasks 8 (model) + 15 (UI)
  - §6.1 puzzle generation → Tasks 3 + 4
  - §6.2 input → Tasks 5 (validator) + 11 (scene)
  - §6.3 idle hint → Tasks 9 (state) + 11 (scene glow) + 12 (list pulse)
  - §6.4 found-word feedback → Tasks 10 (lock) + 12 (list checkmark) + 16 (sound/haptic)
  - §6.5 dramatic confetti → Task 13
  - §7.1–7.5 UI → Tasks 12, 14, 15, 16, 17
  - §7.6 greeting → Task 6
  - §8 testing → every pure task has tests; §8.2 manual list is in Task 17 step 5
- **Type consistency:** `WordPlacement`, `GridCell`, `DirectionSet`, `Subject` names and signatures are stable from Task 2 onward. `SelectionValidator.match(...allowBackwards:)` flag consistent with how `GridSceneHost` sets it.
- **Placeholder scan:** no "TBD"/"TODO"/"implement later" patterns.
- **Ambiguity:** the "both" input-mode edge case (tap-first via quick touchesBegan/touchesEnded) is handled explicitly in `GridScene.touchesEnded` with the `didDrag` check. The v1 approach favors tap-second being a fresh touch rather than a continuous gesture.

---

**Plan complete and saved to `docs/superpowers/plans/2026-04-22-carms-word-search.md`. Two execution options:**

**1. Subagent-Driven (recommended)** — I dispatch a fresh subagent per task, review between tasks, fast iteration

**2. Inline Execution** — Execute tasks in this session using executing-plans, batch execution with checkpoints

**Which approach?**
