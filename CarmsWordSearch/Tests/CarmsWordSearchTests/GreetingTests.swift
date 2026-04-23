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
