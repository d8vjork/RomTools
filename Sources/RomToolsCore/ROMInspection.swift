import Foundation

public struct ROMInspection: Sendable {
    public struct Field: Identifiable, Sendable {
        public let id: Int
        public let name: String
        public let value: String
    }

    public let system: String
    public let fileType: String
    public let fields: [Field]
    public let metadataJSON: Data
    public let iconPNG: Data?

    public init(metadataJSON: Data, iconPNG: Data?) throws {
        guard let documents = try? JSONSerialization.jsonObject(with: metadataJSON) as? [[String: Any]],
              documents.count == 1, let document = documents.first else {
            throw ROMInspectionError.invalidResult
        }
        if let message = document["error"] as? String {
            switch message {
            case "rom is not supported": throw ROMInspectionError.unsupportedFile
            case "couldn't open file": throw ROMInspectionError.unreadableFile
            default: throw ROMInspectionError.invalidResult
            }
        }
        guard let system = document["system"] as? String,
              let fileType = document["filetype"] as? String else {
            throw ROMInspectionError.invalidResult
        }
        self.system = system
        self.fileType = fileType
        self.metadataJSON = metadataJSON
        self.iconPNG = iconPNG
        let fields = document["fields"] as? [[String: Any]] ?? []
        self.fields = fields.enumerated().compactMap { index, field in
            guard let description = field["desc"] as? [String: Any],
                  let name = description["name"] as? String,
                  let data = field["data"] else { return nil }
            let value = Self.display(data)
            guard !value.isEmpty else { return nil }
            return Field(id: index, name: name, value: value)
        }
    }

    private static func display(_ value: Any) -> String {
        switch value {
        case let text as String:
            text
        case let number as NSNumber:
            number.stringValue
        case let rows as [[Any]]:
            rows.map { $0.map(display).joined(separator: " · ") }.joined(separator: "\n")
        case let items as [Any]:
            items.map(display).joined(separator: ", ")
        case let translations as [String: Any]:
            translations.keys.sorted().map { key in
                "\(key): \(display(translations[key] ?? NSNull()))"
            }.joined(separator: "\n")
        default:
            ""
        }
    }
}
