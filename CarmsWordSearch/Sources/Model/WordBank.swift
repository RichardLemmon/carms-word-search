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
