import Foundation
import RomToolsCore
import RomToolsParser

enum NativeROMInspector {
    private static let queue = DispatchQueue(label: "com.d8vjork.RomTools.parser", qos: .userInitiated)

    static func inspect(_ url: URL) async throws -> ROMInspection {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(with: Result {
                    try read(url, metadata: true) { result in
                        var count = 0
                        guard let bytes = rtp_metadata_json(result, &count), count > 0 else {
                            throw ROMInspectionError.invalidResult
                        }
                        return try ROMInspection(metadataJSON: Data(bytes: bytes, count: count),
                            iconPNG: iconData(result))
                    }
                })
            }
        }
    }

    static func icon(_ url: URL) throws -> Data? {
        try queue.sync { try read(url, metadata: false, body: iconData) }
    }

    private static func read<Value>(_ url: URL, metadata: Bool, body: (OpaquePointer) throws -> Value) throws -> Value {
        guard url.isFileURL else { throw ROMInspectionError.unreadableFile }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else {
            throw ROMInspectionError.unreadableFile
        }

        var result: OpaquePointer?
        let status = url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return RTP_STATUS_UNREADABLE }
            return rtp_inspect(path, metadata, &result)
        }
        switch status {
        case RTP_STATUS_OK:
            guard let result else { throw ROMInspectionError.invalidResult }
            defer { rtp_release(result) }
            return try body(result)
        case RTP_STATUS_UNREADABLE: throw ROMInspectionError.unreadableFile
        case RTP_STATUS_UNSUPPORTED: throw ROMInspectionError.unsupportedFile
        case RTP_STATUS_OUTPUT_LIMIT: throw ROMInspectionError.outputLimitExceeded
        default: throw ROMInspectionError.invalidResult
        }
    }

    private static func iconData(_ result: OpaquePointer) -> Data? {
        var count = 0
        guard let bytes = rtp_icon_png(result, &count), count > 0 else { return nil }
        return Data(bytes: bytes, count: count)
    }
}
