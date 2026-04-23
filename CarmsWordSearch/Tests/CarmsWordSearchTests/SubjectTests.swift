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
