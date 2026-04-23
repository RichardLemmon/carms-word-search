import XCTest
@testable import CarmsWordSearch

final class WordBankTests: XCTestCase {

    func testBundledSubjectsLoad() throws {
        let bank = try WordBank.loadBundled()
        XCTAssertGreaterThanOrEqual(bank.bundledSubjects.count, 10)
        for subject in bank.bundledSubjects {
            XCTAssertGreaterThanOrEqual(subject.words.count, 30, "Subject \(subject.id) has too few words")
            XCTAssertFalse(subject.isCustom)
            for word in subject.words {
                XCTAssertEqual(word, word.uppercased())
                XCTAssertTrue((2...10).contains(word.count), "Word \(word) out of bounds (count: \(word.count))")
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

    func testEmptyStoreReturnsEmptyCustomList() throws {
        let store = InMemorySettingsStore()
        XCTAssertEqual(try store.customSubjects(), [])
    }
}

// Test double for SettingsStore.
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
