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
        set { inputModeRaw = newValue.rawValue }
    }

    var directionSet: DirectionSet {
        get { DirectionSet(rawValue: directionSetRaw) ?? .eightWay }
        set { directionSetRaw = newValue.rawValue }
    }
}
