import Foundation

public enum ROMInspectionError: LocalizedError {
    case parserUnavailable
    case unsupportedFile
    case unreadableFile
    case invalidResult
    case outputLimitExceeded

    public var errorDescription: String? {
        switch self {
        case .parserUnavailable: "The ROM Properties parser is missing or could not start."
        case .unsupportedFile: "ROM Properties did not recognize this file."
        case .unreadableFile: "RomTools could not read this file."
        case .invalidResult: "ROM Properties did not return valid metadata."
        case .outputLimitExceeded: "The file returned more metadata than RomTools can display."
        }
    }
}
