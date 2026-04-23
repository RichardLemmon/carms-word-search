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
