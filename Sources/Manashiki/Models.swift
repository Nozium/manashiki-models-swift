import Foundation

public enum LifecycleStatus: String, Codable, Sendable {
    case draft, staging, production, deprecated, sunset
}

public enum PublishingMode: String, Codable, Sendable {
    case firstParty = "first-party"
    case orgPrivate = "org-private"
    case communityPublic = "community-public"
}

public struct ModelCard: Codable, Sendable {
    public let task: String
    public let language: [String]?
    public let domain: [String]?
    public let license: String
    public let licenseUrl: String?
    public let provider: String
    public let organizationId: String?

    enum CodingKeys: String, CodingKey {
        case task, language, domain, license
        case licenseUrl = "license_url"
        case provider
        case organizationId
    }
}

public struct ModelLineage: Codable, Sendable {
    public let baseModelId: String?
    public let fineTunedFrom: String?

    enum CodingKeys: String, CodingKey {
        case baseModelId = "base_model_id"
        case fineTunedFrom = "fine_tuned_from"
    }
}

public struct ModelFile: Codable, Sendable {
    public let path: String
    public let size: Int64?
    public let sha256: String?
    public let contentType: String?

    enum CodingKeys: String, CodingKey {
        case path, size, sha256
        case contentType = "content_type"
    }
}

public enum ModelFileEntry: Codable, Sendable {
    case path(String)
    case file(ModelFile)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let path = try? container.decode(String.self) {
            self = .path(path)
            return
        }
        self = .file(try container.decode(ModelFile.self))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .path(let path):
            try container.encode(path)
        case .file(let file):
            try container.encode(file)
        }
    }
}

public struct ModelFormat: Codable, Sendable {
    public let type: String
    public let files: [ModelFileEntry]
    public let archiveFormat: String

    enum CodingKeys: String, CodingKey {
        case type, files
        case archiveFormat = "archive_format"
    }
}

public struct ModelCompatibility: Codable, Sendable {
    public let platforms: [String]
    public let minOs: String?
    public let deviceArch: [String]?
    public let aneRequired: Bool?
    public let minRamMb: Int?
    public let minDiskMb: Int?

    enum CodingKeys: String, CodingKey {
        case platforms
        case minOs = "min_os"
        case deviceArch = "device_arch"
        case aneRequired = "ane_required"
        case minRamMb = "min_ram_mb"
        case minDiskMb = "min_disk_mb"
    }
}

public struct ModelLifecycle: Codable, Sendable {
    public let status: LifecycleStatus
    public let `private`: Bool
    public let releasedAt: String?
    public let deprecatedAt: String?
    public let sunsetAt: String?
    public let replacementModelId: String?

    enum CodingKeys: String, CodingKey {
        case status, `private`
        case releasedAt = "released_at"
        case deprecatedAt = "deprecated_at"
        case sunsetAt = "sunset_at"
        case replacementModelId = "replacement_model_id"
    }
}

public struct ModelPublishing: Codable, Sendable {
    public let mode: PublishingMode
    public let publisherOrgId: String?

    enum CodingKeys: String, CodingKey {
        case mode
        case publisherOrgId = "publisher_org_id"
    }
}

public enum DeviceClass: String, Codable, Sendable {
    case phone, tablet, laptop, desktop
}

public enum ThermalState: String, Codable, Sendable {
    case nominal, fair, serious
}

public struct BenchmarkReproducible: Codable, Sendable {
    public let command: String
    public let seed: Int?
    public let env: String?

    public init(command: String, seed: Int? = nil, env: String? = nil) {
        self.command = command
        self.seed = seed
        self.env = env
    }
}

public struct BenchmarkResult: Codable, Sendable {
    public let name: String
    public let metric: String
    public let value: Double
    public let unit: String?
    public let source: String
    public let sourceUrl: String?
    public let datasetId: String?
    public let evaluatedAt: String
    public let reproducible: BenchmarkReproducible?
    public let notes: String?

    enum CodingKeys: String, CodingKey {
        case name, metric, value, unit, source
        case sourceUrl = "source_url"
        case datasetId = "dataset_id"
        case evaluatedAt = "evaluated_at"
        case reproducible, notes
    }
}

public struct DevicePerformance: Codable, Sendable {
    public let device: String
    public let deviceClass: DeviceClass?
    public let chip: String?
    public let os: String
    public let metric: String
    public let value: Double
    public let unit: String
    public let batchSize: Int?
    public let contextLength: Int?
    public let measuredAt: String
    public let thermalState: ThermalState?
    public let notes: String?

    enum CodingKeys: String, CodingKey {
        case device
        case deviceClass = "device_class"
        case chip, os, metric, value, unit
        case batchSize = "batch_size"
        case contextLength = "context_length"
        case measuredAt = "measured_at"
        case thermalState = "thermal_state"
        case notes
    }
}

public struct ModelMetrics: Codable, Sendable {
    public let evalDatasetId: String?
    public let wer: Double?
    public let cer: Double?
    public let rtfx: Double?
    public let evaluatedAt: String?
    public let benchmarks: [BenchmarkResult]?
    public let devicePerformance: [DevicePerformance]?

    enum CodingKeys: String, CodingKey {
        case evalDatasetId = "eval_dataset_id"
        case wer, cer, rtfx
        case evaluatedAt = "evaluated_at"
        case benchmarks
        case devicePerformance = "device_performance"
    }
}

public struct ModelRecord: Codable, Sendable {
    public let modelId: String
    public let version: String
    public let size: Int64
    public let sha256: String
    public let card: ModelCard
    public let lineage: ModelLineage
    public let format: ModelFormat
    public let compatibility: ModelCompatibility
    public let lifecycle: ModelLifecycle
    public let publishing: ModelPublishing
    public let metrics: ModelMetrics?
}

public struct ModelEntry: Codable, Sendable {
    public let modelId: String
    public let version: String
    public let size: Int64
    public let sha256: String
}

public struct DownloadInfo: Codable, Sendable {
    public let downloadUrl: String
    public let sha256: String?
    public let size: Int64
    public let expiresIn: Int
}

public struct DownloadFileInfo: Codable, Sendable {
    public let path: String
    public let downloadUrl: String
    public let sha256: String?
    public let size: Int64
    public let expiresIn: Int
}

public struct DownloadFilesInfo: Codable, Sendable {
    public let modelId: String
    public let archiveFormat: String
    public let files: [DownloadFileInfo]
    public let totalSize: Int64
    public let expiresIn: Int
}

public struct ModelUploadRequest: Encodable, Sendable {
    public let modelId: String
    public let fileName: String?
    public let publishingMode: PublishingMode?

    public init(modelId: String, fileName: String? = nil, publishingMode: PublishingMode? = nil) {
        self.modelId = modelId
        self.fileName = fileName
        self.publishingMode = publishingMode
    }
}

public struct ModelUploadInfo: Codable, Sendable {
    public let uploadUrl: String
    public let r2Key: String
    public let expiresIn: Int
    public let requiredMetadata: [String]
}

public struct SessionToken: Codable, Sendable {
    public let sessionToken: String
    public let expiresIn: Int
    public let expiresAt: String
}

public struct DownloadedModel: Sendable {
    public let modelId: String
    public let localURL: URL
    public let sha256: String
    public let size: Int64
}
