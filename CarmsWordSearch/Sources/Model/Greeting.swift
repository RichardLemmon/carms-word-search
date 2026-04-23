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
