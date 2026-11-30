import Foundation

/// Builds links to a line of a file from the variables of the CI environment.
public protocol SourceLinker: Sendable {
    /// The link to a line of a file of the commit being built.
    /// - Parameters:
    ///   - file: The path of the file, relative to the root of the repository.
    ///   - line: The 1-based line number.
    /// - Returns: `nil` when no link can be built, for example when running locally.
    func link(file: String, line: Int) -> String?
}

/// Creates the ``SourceLinker`` matching an environment.
public enum SourceLinkerFactory {
    /// Reads `GITHUB_SERVER_URL`, `GITHUB_REPOSITORY` and `GITHUB_SHA` (GitHub Actions), then
    /// `CI_PROJECT_URL` and `CI_COMMIT_SHA` (GitLab CI). Any other environment gets a linker without links.
    public static func make(environment: [String: String]) -> any SourceLinker {
        SourceLinkerDefault(environment: environment)
    }
}

struct SourceLinkerDefault: SourceLinker {
    /// `<repository url>/blob/<sha>` on GitHub, `<project url>/-/blob/<sha>` on GitLab.
    private let blobURL: String?

    init(environment: [String: String]) {
        func value(_ key: String) -> String? {
            guard let raw = environment[key], !raw.isEmpty else { return nil }
            return raw.hasSuffix("/") ? String(raw.dropLast()) : raw
        }

        if let server = value("GITHUB_SERVER_URL"),
           let repository = value("GITHUB_REPOSITORY"),
           let sha = value("GITHUB_SHA") {
            blobURL = "\(server)/\(repository)/blob/\(sha)"
        } else if let project = value("CI_PROJECT_URL"), let sha = value("CI_COMMIT_SHA") {
            blobURL = "\(project)/-/blob/\(sha)"
        } else {
            blobURL = nil
        }
    }

    func link(file: String, line: Int) -> String? {
        guard let blobURL else { return nil }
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
