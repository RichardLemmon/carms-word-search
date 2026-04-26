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
        case .fourWay:  return "Easy — forward only"
        case .sixWay:   return "Moderate — forward + diagonals"
        case .eightWay: return "Difficult — includes backwards"
        }
    }
}

/// Paired grid dimension + target word count. Keeps puzzle density consistent across sizes.
enum GridSize: String, CaseIterable, Codable, Identifiable {
    case small, medium, full
    var id: String { rawValue }

    var cellsPerSide: Int {
        switch self {
        case .small:  return 8
        case .medium: return 12
        case .full:   return 16
        }
    }

    var targetWordCount: Int {
        switch self {
        case .small:  return 6
        case .medium: return 9
        case .full:   return 12
        }
    }

    var label: String {
        switch self {
        case .small:  return "Small — 8×8, 6 words"
        case .medium: return "Medium — 12×12, 9 words"
        case .full:   return "Full — 16×16, 12 words"
        }
    }
}

/// Thin ObservableObject over @AppStorage-backed values. SwiftUI views observe this.
final class AppSettings: ObservableObject {
    @AppStorage("momsName") var momsName: String = ""
    @AppStorage("inputModeRaw") var inputModeRaw: String = InputMode.both.rawValue
    @AppStorage("directionSetRaw") var directionSetRaw: String = DirectionSet.sixWay.rawValue
    @AppStorage("gridSizeRaw") var gridSizeRaw: String = GridSize.medium.rawValue
    @AppStorage("lastSubjectID") var lastSubjectID: String = ""

    var inputMode: InputMode {
        get { InputMode(rawValue: inputModeRaw) ?? .both }
        set { inputModeRaw = newValue.rawValue }
    }

    var directionSet: DirectionSet {
        get { DirectionSet(rawValue: directionSetRaw) ?? .sixWay }
        set { directionSetRaw = newValue.rawValue }
    }

    var gridSize: GridSize {
        get { GridSize(rawValue: gridSizeRaw) ?? .medium }
        set { gridSizeRaw = newValue.rawValue }
    }
}
