import Foundation

public struct ManashikiClient: Sendable {
    public let apiKey: APIKey
    public let baseURL: URL
    public let transport: any HTTPTransport
    public let storageDirectory: URL

    public init(
        apiKey: String,
        baseURL: URL = URL(string: "https://models.manashiki.com")!,
        transport: any HTTPTransport = URLSessionTransport(),
        storageDirectory: URL? = nil
    ) throws {
        self.apiKey = try APIKey(plaintext: apiKey)
        self.baseURL = baseURL
        self.transport = transport
        self.storageDirectory = storageDirectory
            ?? Self.defaultStorageDirectory()
    }

    static func defaultStorageDirectory() -> URL {
        let fm = FileManager.default
        let base = (try? fm.url(for: .applicationSupportDirectory,
                                in: .userDomainMask,
                                appropriateFor: nil,
                                create: true))
            ?? fm.temporaryDirectory
        return base.appendingPathComponent("ManashikiModels", isDirectory: true)
    }

    // MARK: - Catalog

    public func listModels() async throws -> [ModelEntry] {
        struct Response: Decodable { let models: [ModelEntry] }
        let req = try buildRequest(path: "/api/models", method: "GET")
        let (data, _) = try await execute(req)
        return try JSONDecoder().decode(Response.self, from: data).models
    }

    public func getModel(_ modelId: String) async throws -> ModelRecord {
        let req = try buildRequest(path: "/api/models/\(modelId)", method: "GET")
        let (data, _) = try await execute(req)
        return try JSONDecoder().decode(ModelRecord.self, from: data)
    }

    public func resolveDownload(_ modelId: String, session: String? = nil) async throws -> DownloadInfo {
        var req = try buildRequest(path: "/api/download/\(modelId)", method: "GET")
        if let session {
            req.setValue("Bearer \(session)", forHTTPHeaderField: "Authorization")
        }
        let (data, _) = try await execute(req)
        return try JSONDecoder().decode(DownloadInfo.self, from: data)
    }

    public func resolveDownloadFiles(_ modelId: String, session: String? = nil) async throws -> DownloadFilesInfo {
        var req = try buildRequest(path: "/api/download/\(modelId)/files", method: "GET")
        if let session {
            req.setValue("Bearer \(session)", forHTTPHeaderField: "Authorization")
        }
        let (data, _) = try await execute(req)
        return try JSONDecoder().decode(DownloadFilesInfo.self, from: data)
    }

    /// Creates a short-lived signed PUT URL for uploading a model artifact.
    /// Requires a server (`sk_*`) key with `admin:models:write`.
    public func createModelUpload(_ input: ModelUploadRequest) async throws -> ModelUploadInfo {
        guard apiKey.tier == .server else {
            throw APIError.forbiddenScope("admin:models:write (use sk_* key)")
        }
        var req = try buildRequest(path: "/api/uploads/model", method: "POST")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(input)
        let (data, _) = try await execute(req)
        return try JSONDecoder().decode(ModelUploadInfo.self, from: data)
    }

    /// Mints a session token for a principal. Requires a server (`sk_*`) key.
    public func createSession(principalId: String, ttlSec: Int? = nil) async throws -> SessionToken {
        guard apiKey.tier == .server else {
            throw APIError.forbiddenScope("session:create (use sk_* key)")
        }
        var req = try buildRequest(path: "/api/session", method: "POST")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: Any] = ["principalId": principalId]
        if let ttlSec { body["ttlSec"] = ttlSec }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await execute(req)
        return try JSONDecoder().decode(SessionToken.self, from: data)
    }

    // MARK: - Download

    /// Downloads a model to local disk and verifies its SHA-256.
    public func downloadModel(
        _ modelId: String,
        session: String? = nil,
        progress: ((Int64, Int64?) -> Void)? = nil
    ) async throws -> DownloadedModel {
        let info = try await resolveDownload(modelId, session: session)
        let dest = storageDirectory.appendingPathComponent("\(modelId).bin")
        guard let url = URL(string: info.downloadUrl) else {
            throw APIError.transport(underlying: "invalid downloadUrl")
        }
        try await transport.downloadFile(from: url, to: dest, progress: progress)
        if let expected = info.sha256 {
            try IntegrityVerifier.verify(dest, expected: expected)
        }
        return DownloadedModel(modelId: modelId, localURL: dest, sha256: info.sha256 ?? "", size: info.size)
    }

    // MARK: - Internals

    func buildRequest(path: String, method: String) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
            throw APIError.transport(underlying: "could not build URL")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(apiKey.plaintext, forHTTPHeaderField: "X-API-Key")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        return req
    }

    func execute(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, http) = try await transport.send(request)
        if (200..<300).contains(http.statusCode) {
            return (data, http)
        }
        if let server = try? JSONDecoder().decode(APIError.ServerError.self, from: data) {
            switch server.error.code {
            case "missing_api_key": throw APIError.missingAPIKey
            case "invalid_api_key": throw APIError.invalidAPIKey
            case "forbidden_scope":
                throw APIError.forbiddenScope(server.error.message ?? "")
            case "forbidden_org": throw APIError.forbiddenOrg
            case "model_not_found":
                throw APIError.modelNotFound(server.error.message ?? "unknown")
            case "model_sunset":
                throw APIError.modelSunset(replacement: server.error.details?["replacement"]?.value)
            case "session_required": throw APIError.sessionRequired
            case "rate_limit_exceeded":
                let retryStr: String? = server.error.details?["retryAfter"]?.value
                let retry: TimeInterval? = retryStr.flatMap { TimeInterval($0) }
                throw APIError.rateLimited(retryAfter: retry)
            default:
                throw APIError.http(status: http.statusCode,
                                    code: server.error.code,
                                    message: server.error.message)
            }
        }
        throw APIError.http(status: http.statusCode, code: nil, message: String(data: data, encoding: .utf8))
    }
}
