import Foundation

public enum APIError: Error, Sendable, Equatable {
    case invalidAPIKey
    case missingAPIKey
    case forbiddenScope(String)
    case forbiddenOrg
    case modelNotFound(String)
    case modelSunset(replacement: String?)
    case rateLimited(retryAfter: TimeInterval?)
    case sessionRequired
    case integrityMismatch(expected: String, actual: String)
    case http(status: Int, code: String?, message: String?)
    case transport(underlying: String)

    public struct ServerError: Decodable, Sendable {
        public let error: Body
        public struct Body: Decodable, Sendable {
            public let code: String
            public let message: String?
            public let details: [String: AnyCodable]?
        }
    }

    public struct AnyCodable: Decodable, Sendable {
        public let value: String
        public init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let s = try? c.decode(String.self) {
                self.value = s
            } else if let i = try? c.decode(Int.self) {
                self.value = String(i)
            } else if let d = try? c.decode(Double.self) {
                self.value = String(d)
            } else if let b = try? c.decode(Bool.self) {
                self.value = String(b)
            } else {
                self.value = ""
            }
        }
    }
}
