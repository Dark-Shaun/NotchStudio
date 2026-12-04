public import Foundation

/// Why a file could not be loaded.
public enum IslandCodecError: Error, Equatable, Sendable {
    /// The file was made by a newer Notch Studio.
    case unsupportedVersion(Int)
    /// The file is not island JSON (or names an unknown widget or a bad color).
    case unreadable(String)
    /// The file is island JSON but breaks the layout rules.
    case invalid([ValidationIssue])
}

/// Reads and writes `.island` files. Writing is stable (sorted keys) so files diff cleanly.
public enum IslandCodec {
    private struct VersionProbe: Decodable {
        let version: Int
    }

    /// Files bigger than this are refused unread. Real islands are a few KB; the limit keeps a
    /// hostile or broken file from using lots of memory.
    public static let maxFileBytes = 1_000_000

    public static func encode(_ document: IslandDocument) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(document)
    }

    /// Decodes and validates. Never returns an island that breaks the rules.
    public static func decode(_ data: Data) throws(IslandCodecError) -> IslandDocument {
        guard data.count <= maxFileBytes else {
            throw .unreadable("This file is too big to be an island.")
        }
        let decoder = JSONDecoder()
        let version: Int
        do {
            version = try decoder.decode(VersionProbe.self, from: data).version
        } catch {
            throw .unreadable("This isn't an island file.")
        }
        guard (IslandDocument.oldestSupportedVersion...IslandDocument.currentVersion).contains(version) else {
            throw .unsupportedVersion(version)
        }
        let document: IslandDocument
        do {
            document = try decoder.decode(IslandDocument.self, from: data)
        } catch {
            throw .unreadable("The island file is damaged or uses something this version doesn't know.")
        }
        let issues = IslandValidator.issues(in: document)
        guard issues.isEmpty else { throw .invalid(issues) }
        return document
    }
}
