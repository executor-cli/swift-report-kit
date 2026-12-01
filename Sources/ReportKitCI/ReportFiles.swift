import Foundation
import ReportKit

/// JSON encoding shared by the CI destinations.
package enum ReportJSON {
    /// Pretty-printed JSON with sorted keys.
    package static func encode(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(value)
    }
}

/// File writing shared by the CI destinations.
package enum ReportFiles {
    /// Replaces the file, creating its folder when needed.
    package static func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url, options: .atomic)
    }

    /// Adds text at the end of the file, creating it when needed.
    package static func append(_ text: String, toFileAt path: String) throws {
        if !FileManager.default.fileExists(atPath: path) {
            FileManager.default.createFile(atPath: path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: URL(fileURLWithPath: path))
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }
}

/// Builds `<blobURL>/<path>#L<line>` links, shared by the CI source linkers.
package enum SourceLink {
    /// Removes a trailing `/` and returns `nil` for a missing or empty variable.
    package static func value(_ key: String, in environment: [String: String]) -> String? {
        guard let raw = environment[key], !raw.isEmpty else { return nil }

        return raw.hasSuffix("/") ? String(raw.dropLast()) : raw
    }

    /// The link to a line, with the path made relative to the root of the repository.
    package static func make(blobURL: String, file: String, line: Int) -> String {
        var path = file
        while path.hasPrefix("./") {
            path.removeFirst(2)
        }
        while path.hasPrefix("/") {
            path.removeFirst()
        }
        let encoded = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        return "\(blobURL)/\(encoded)#L\(line)"
    }
}
