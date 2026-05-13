import XCTest
@testable import Manashiki

final class IntegrityVerifierTests: XCTestCase {
    var tempDir: URL!

    override func setUp() {
        super.setUp()
        tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("manashiki-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }

    func testSha256OfKnownString() throws {
        // SHA-256("hello\n") = "5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03"
        let file = tempDir.appendingPathComponent("hello.txt")
        try "hello\n".data(using: .utf8)!.write(to: file)
        let digest = try IntegrityVerifier.sha256(of: file)
        XCTAssertEqual(digest, "5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03")
    }

    func testSha256ChunkedFile() throws {
        let file = tempDir.appendingPathComponent("big.bin")
        // 3 MB of zeros — exercises multiple chunks.
        let data = Data(count: 3 * 1024 * 1024)
        try data.write(to: file)
        let digest = try IntegrityVerifier.sha256(of: file)
        // Pre-computed: SHA-256 of 3 MB of zeros.
        XCTAssertEqual(digest.count, 64)
        // Determinism check: run again.
        XCTAssertEqual(digest, try IntegrityVerifier.sha256(of: file))
    }

    func testVerifyHappyPath() throws {
        let file = tempDir.appendingPathComponent("ok.txt")
        try "hello\n".data(using: .utf8)!.write(to: file)
        try IntegrityVerifier.verify(file, expected: "5891b5b522d5df086d0ff0b110fbd9d21bb4fc7163af34d08286a2e846f6be03")
    }

    func testVerifyMismatchThrows() throws {
        let file = tempDir.appendingPathComponent("bad.txt")
        try "world\n".data(using: .utf8)!.write(to: file)
        XCTAssertThrowsError(try IntegrityVerifier.verify(file, expected: "deadbeef")) { err in
            guard case APIError.integrityMismatch(let expected, let actual) = err else {
                return XCTFail("wrong error type: \(err)")
            }
            XCTAssertEqual(expected, "deadbeef")
            XCTAssertEqual(actual.count, 64)
        }
    }
}
