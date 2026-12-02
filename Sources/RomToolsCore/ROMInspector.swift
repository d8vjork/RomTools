#if os(macOS)
import Foundation

public struct ROMInspector: Sendable {
    private static let queue = DispatchQueue(label: "org.romtools.inspection", qos: .userInitiated)
    private static let outputLimit = 4 * 1024 * 1024
    private let parserURL: URL

    public init(parserURL: URL) {
        self.parserURL = parserURL
    }

    public func inspect(_ url: URL) async throws -> ROMInspection {
        try await withCheckedThrowingContinuation { continuation in
            Self.queue.async {
                continuation.resume(with: Result { try inspectFile(url) })
            }
        }
    }

    private func inspectFile(_ url: URL) throws -> ROMInspection {
        guard FileManager.default.isExecutableFile(atPath: parserURL.path) else {
            throw ROMInspectionError.parserUnavailable
        }
        guard url.isFileURL else { throw ROMInspectionError.unreadableFile }
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else {
            throw ROMInspectionError.unreadableFile
        }

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("RomTools-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
            attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: directory) }
        let iconURL = directory.appendingPathComponent("icon.png")

        let process = Process()
        let pipe = Pipe()
        process.executableURL = parserURL
        process.arguments = ["-j", "-x0", iconURL.path, url.path]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { throw ROMInspectionError.parserUnavailable }
        // A hung parser must release the serial worker and close its output pipe.
        let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 15, execute: timeout)
        defer {
            timeout.cancel()
            if process.isRunning { process.terminate() }
            process.waitUntilExit()
        }

        let reader = pipe.fileHandleForReading
        var metadata = Data()
        while let chunk = try reader.read(upToCount: 64 * 1024), !chunk.isEmpty {
            guard metadata.count + chunk.count <= Self.outputLimit else {
                throw ROMInspectionError.outputLimitExceeded
            }
            metadata.append(chunk)
        }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw ROMInspectionError.invalidResult }
        let iconSize = try? iconURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
        let icon = iconSize.map { $0 > 0 && $0 <= Self.outputLimit } == true
            ? try Data(contentsOf: iconURL) : nil
        return try ROMInspection(metadataJSON: metadata, iconPNG: icon)
    }
}
#endif
