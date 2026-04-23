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
