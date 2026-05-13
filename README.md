# Manashiki — Swift SDK

SwiftPM package for iOS 17+ / macOS 14+ / visionOS 1+.

## Status

Scaffold only. The implementation will use:

- `URLSession` with a background `URLSessionConfiguration` for resumable
  downloads.
- `CryptoKit` for streaming SHA-256 verification (1 MB chunks).
- `FileProtectionType.completeUntilFirstUserAuthentication` for at-rest
  protection on iOS.
- `Library/Application Support/ManashikiModels/{modelId}.bin` as the canonical
  on-device path; `isExcludedFromBackup = true`.

## Planned API

```swift
import Manashiki

let client = ManashikiClient(apiKey: "pk_live_…")

// Catalog
let models = try await client.listModels(task: .speechToText, platform: .ios)

// Download
let model = try await client.downloadModel("whisper-medical-ja-fp16") { progress in
  print("\(progress.bytesWritten) / \(progress.totalBytes)")
}
print(model.localURL)
```

For private asset downloads:

```swift
let session = try await myBackend.getModelSession()   // app calls its own backend
let model = try await client.downloadPrivateModel(
  "doctor-abc123-lora-whisper-decoder-v3",
  session: session,
)
```

## Layout (planned)

```
sdk/swift/
├── Package.swift
├── Sources/
│   ├── Manashiki/
│   │   ├── ManashikiClient.swift
│   │   ├── Models/
│   │   │   ├── ModelEntry.swift
│   │   │   ├── ModelRecord.swift
│   │   │   └── ModelCard.swift
│   │   ├── Download/
│   │   │   ├── DownloadService.swift
│   │   │   ├── ResumeStore.swift
│   │   │   └── IntegrityVerifier.swift
│   │   ├── Auth/
│   │   │   ├── APIKey.swift
│   │   │   └── SessionToken.swift
│   │   └── Networking/
│   │       ├── APIClient.swift
│   │       └── Endpoints.swift
│   └── ManashikiExamples/
│       └── (sample app glue)
└── Tests/
    └── ManashikiTests/
```
