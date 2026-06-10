import XCTest
@testable import Manashiki

final class ManashikiClientTests: XCTestCase {
    func testListModelsParsesResponse() async throws {
        let json = """
        {"models":[{"modelId":"a","version":"1.0","size":100,"sha256":"abc"}]}
        """
        let mock = MockTransport(jsonResponse: json)
        let client = try ManashikiClient(
            apiKey: "pk_test_demo_abcdef0123456789abcdef0123",
            transport: mock
        )
        let models = try await client.listModels()
        XCTAssertEqual(models.count, 1)
        XCTAssertEqual(models[0].modelId, "a")
        XCTAssertEqual(mock.lastRequest?.url?.path, "/api/models")
        XCTAssertEqual(mock.lastRequest?.value(forHTTPHeaderField: "X-API-Key"),
                       "pk_test_demo_abcdef0123456789abcdef0123")
    }

    func testResolveDownloadPropagatesSession() async throws {
        let json = """
        {"downloadUrl":"https://r2/abc","sha256":"deadbeef","size":1024,"expiresIn":300}
        """
        let mock = MockTransport(jsonResponse: json)
        let client = try ManashikiClient(
            apiKey: "pk_test_demo_abcdef0123456789abcdef0123",
            transport: mock
        )
        let info = try await client.resolveDownload("model-x", session: "tok-1")
        XCTAssertEqual(info.expiresIn, 300)
        XCTAssertEqual(mock.lastRequest?.value(forHTTPHeaderField: "Authorization"), "Bearer tok-1")
    }

    func testResolveDownloadFilesPropagatesSession() async throws {
        let json = """
        {
          "modelId": "bundle-1",
          "archiveFormat": "none",
          "files": [
            {
              "path": "model.mlmodelc/weights.bin",
              "downloadUrl": "https://r2/weights",
              "sha256": "sha-weights",
              "size": 7,
              "expiresIn": 300
            }
          ],
          "totalSize": 7,
          "expiresIn": 300
        }
        """
        let mock = MockTransport(jsonResponse: json)
        let client = try ManashikiClient(
            apiKey: "pk_test_demo_abcdef0123456789abcdef0123",
            transport: mock
        )
        let info = try await client.resolveDownloadFiles("bundle-1", session: "tok-1")
        XCTAssertEqual(info.files.count, 1)
        XCTAssertEqual(info.files[0].path, "model.mlmodelc/weights.bin")
        XCTAssertEqual(mock.lastRequest?.url?.path, "/api/download/bundle-1/files")
        XCTAssertEqual(mock.lastRequest?.value(forHTTPHeaderField: "Authorization"), "Bearer tok-1")
    }

    func testServerKeyRequiredForSession() async throws {
        let mock = MockTransport(jsonResponse: "{}")
        let client = try ManashikiClient(
            apiKey: "pk_test_demo_abcdef0123456789abcdef0123",
            transport: mock
        )
        do {
            _ = try await client.createSession(principalId: "p")
            XCTFail("expected forbiddenScope")
        } catch APIError.forbiddenScope {
            // pass
        }
    }

    func testServerErrorMapping() async throws {
        let mock = MockTransport(
            jsonResponse: """
            {"error":{"code":"model_not_found","message":"missing"}}
            """,
            status: 404
        )
        let client = try ManashikiClient(
            apiKey: "pk_test_demo_abcdef0123456789abcdef0123",
            transport: mock
        )
        do {
            _ = try await client.getModel("nope")
            XCTFail("expected modelNotFound")
        } catch APIError.modelNotFound {
            // pass
        }
    }

    func testCreateSessionWithServerKey() async throws {
        let json = """
        {"sessionToken":"tok-xyz","expiresIn":3600,"expiresAt":"2026-05-13T01:00:00Z"}
        """
        let mock = MockTransport(jsonResponse: json)
        let client = try ManashikiClient(
            apiKey: "sk_test_demo_abcdef0123456789abcdef0123",
            transport: mock
        )
        let session = try await client.createSession(principalId: "doctor-1", ttlSec: 3600)
        XCTAssertEqual(session.sessionToken, "tok-xyz")
        XCTAssertEqual(mock.lastRequest?.httpMethod, "POST")
        XCTAssertEqual(mock.lastRequest?.url?.path, "/api/session")
    }
}

// MARK: - Mock

final class MockTransport: HTTPTransport, @unchecked Sendable {
    let jsonResponse: String
    let status: Int
    var lastRequest: URLRequest?

    init(jsonResponse: String, status: Int = 200) {
        self.jsonResponse = jsonResponse
        self.status = status
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lastRequest = request
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: status,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
        return (jsonResponse.data(using: .utf8)!, response)
    }

    func downloadFile(from url: URL, to destination: URL, progress: ((Int64, Int64?) -> Void)?) async throws {
        // Synthesize a 16-byte file for tests that exercise downloadModel.
        try "hello-from-mock\n".data(using: .utf8)!.write(to: destination)
        progress?(16, 16)
    }
}
