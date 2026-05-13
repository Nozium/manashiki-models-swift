import XCTest
@testable import Manashiki

final class APIKeyTests: XCTestCase {
    func testParsesClientLiveKey() throws {
        let key = try APIKey(plaintext: "pk_live_nozium_abcdef0123456789abcdef0123")
        XCTAssertEqual(key.tier, .client)
        XCTAssertEqual(key.environment, .live)
        XCTAssertEqual(key.orgSlug, "nozium")
    }

    func testParsesServerTestKey() throws {
        let key = try APIKey(plaintext: "sk_test_acme-co_XYZabc012345678901234567")
        XCTAssertEqual(key.tier, .server)
        XCTAssertEqual(key.environment, .test)
        XCTAssertEqual(key.orgSlug, "acme-co")
    }

    func testRejectsUppercaseSlug() {
        XCTAssertThrowsError(try APIKey(plaintext: "pk_live_NOZIUM_abcdef0123456789abcdef0123"))
    }

    func testRejectsTooShortRandom() {
        XCTAssertThrowsError(try APIKey(plaintext: "pk_live_foo_short"))
    }

    func testRejectsUnknownPrefix() {
        XCTAssertThrowsError(try APIKey(plaintext: "xx_live_foo_abcdef0123456789abcdef0123"))
    }

    func testDisplayPrefix() throws {
        let key = try APIKey(plaintext: "pk_live_nozium_abcdef0123456789abcdef0123")
        XCTAssertEqual(key.displayPrefix, "pk_live_nozium_abc")
    }
}
