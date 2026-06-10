import XCTest
@testable import Manashiki

final class ModelsDecodingTests: XCTestCase {
    func testDecodesPublishingFirstParty() throws {
        let json = """
        {
          "modelId": "whisper-medical-ja-fp16",
          "version": "1.0",
          "size": 1572864000,
          "sha256": "ab1c",
          "card": {
            "task": "medical-stt",
            "license": "MIT",
            "provider": "manashiki",
            "organizationId": null
          },
          "lineage": { "base_model_id": null },
          "format": { "type": "coreml-bundle", "files": [], "archive_format": "tar.gz" },
          "compatibility": { "platforms": ["ios"] },
          "lifecycle": {
            "status": "production",
            "private": false,
            "released_at": "2026-05-11T00:00:00Z",
            "deprecated_at": null,
            "sunset_at": null,
            "replacement_model_id": null
          },
          "publishing": { "mode": "first-party", "publisher_org_id": null }
        }
        """.data(using: .utf8)!
        let rec = try JSONDecoder().decode(ModelRecord.self, from: json)
        XCTAssertEqual(rec.modelId, "whisper-medical-ja-fp16")
        XCTAssertEqual(rec.publishing.mode, .firstParty)
        XCTAssertEqual(rec.lifecycle.status, .production)
    }

    func testDecodesPublishingCommunityPublic() throws {
        let json = """
        {
          "modelId": "vendor-foo-1",
          "version": "1.0",
          "size": 100,
          "sha256": "abc",
          "card": { "task": "x", "license": "MIT", "provider": "vendor", "organizationId": "org_1" },
          "lineage": { "base_model_id": null },
          "format": { "type": "raw", "files": [], "archive_format": "none" },
          "compatibility": { "platforms": ["android"] },
          "lifecycle": { "status": "production", "private": false, "released_at": null, "deprecated_at": null, "sunset_at": null, "replacement_model_id": null },
          "publishing": { "mode": "community-public", "publisher_org_id": "org_1" }
        }
        """.data(using: .utf8)!
        let rec = try JSONDecoder().decode(ModelRecord.self, from: json)
        XCTAssertEqual(rec.publishing.mode, .communityPublic)
        XCTAssertEqual(rec.publishing.publisherOrgId, "org_1")
    }

    func testDecodesStringAndObjectModelFiles() throws {
        let json = """
        {
          "type": "coreml-bundle",
          "files": [
            "legacy/path.bin",
            { "path": "model.mlmodelc/weights.bin", "size": 7, "sha256": "sha-weights", "content_type": "application/octet-stream" }
          ],
          "archive_format": "none"
        }
        """.data(using: .utf8)!
        let format = try JSONDecoder().decode(ModelFormat.self, from: json)
        XCTAssertEqual(format.files.count, 2)
        if case .path(let path) = format.files[0] {
            XCTAssertEqual(path, "legacy/path.bin")
        } else {
            XCTFail("expected legacy string file entry")
        }
        if case .file(let file) = format.files[1] {
            XCTAssertEqual(file.path, "model.mlmodelc/weights.bin")
            XCTAssertEqual(file.size, 7)
            XCTAssertEqual(file.sha256, "sha-weights")
            XCTAssertEqual(file.contentType, "application/octet-stream")
        } else {
            XCTFail("expected object file entry")
        }
    }
}
