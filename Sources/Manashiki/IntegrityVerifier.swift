import Foundation
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

/// Streams a file and computes its SHA-256 in 1 MiB chunks without loading
/// the whole thing into memory. Returns the hex digest.
public enum IntegrityVerifier {
    public static func sha256(of fileURL: URL, chunkSize: Int = 1 << 20) throws -> String {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }

        var hasher = SHA256()
        while autoreleasepool(invoking: { () -> Bool in
            guard let chunk = try? handle.read(upToCount: chunkSize), !chunk.isEmpty else {
                return false
            }
            hasher.update(data: chunk)
            return true
        }) {}

        let digest = hasher.finalize()
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func verify(_ fileURL: URL, expected: String) throws {
        let actual = try sha256(of: fileURL)
        guard actual == expected else {
            throw APIError.integrityMismatch(expected: expected, actual: actual)
        }
    }
}
