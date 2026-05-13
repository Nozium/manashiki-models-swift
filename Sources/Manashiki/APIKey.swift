import Foundation

/// A validated `manashiki-models` API key.
///
/// Two flavors:
///  - `pk_live_<orgSlug>_*` / `pk_test_<orgSlug>_*` — client keys, safe to embed in apps.
///  - `sk_live_<orgSlug>_*` / `sk_test_<orgSlug>_*` — server-side secrets. Must never
///    ship in an app binary.
public struct APIKey: Sendable, Equatable {
    public enum Tier: Sendable, Equatable { case client, server }
    public enum Environment: Sendable, Equatable { case live, test }

    public let tier: Tier
    public let environment: Environment
    public let orgSlug: String
    public let plaintext: String

    public init(plaintext: String) throws {
        guard let parsed = APIKey.parse(plaintext) else {
            throw APIError.invalidAPIKey
        }
        self.plaintext = plaintext
        self.tier = parsed.tier
        self.environment = parsed.environment
        self.orgSlug = parsed.orgSlug
    }

    public var displayPrefix: String {
        String(plaintext.prefix(18))
    }

    static func parse(_ s: String) -> (tier: Tier, environment: Environment, orgSlug: String)? {
        // pk|sk _ live|test _ orgSlug _ random32+
        let parts = s.split(separator: "_", maxSplits: 3, omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        let tier: Tier
        switch parts[0] {
        case "pk": tier = .client
        case "sk": tier = .server
        default: return nil
        }
        let env: Environment
        switch parts[1] {
        case "live": env = .live
        case "test": env = .test
        default: return nil
        }
        let slug = String(parts[2])
        guard slug.count >= 1, slug.count <= 24,
              slug.allSatisfy({ $0.isASCII && (($0.isLetter && $0.isLowercase) || $0.isNumber || $0 == "-") })
        else { return nil }
        let rand = String(parts[3])
        guard rand.count >= 20 else { return nil }
        return (tier, env, slug)
    }
}
