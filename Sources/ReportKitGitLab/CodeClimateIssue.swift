import ReportKitCI

/// The lines of a ``CodeClimateLocation``.
public struct CodeClimateLines: Codable, Sendable, Equatable {
    /// The first line, 1-based.
    public let begin: Int?
    /// The last line, 1-based.
    public let end: Int?

    /// Creates the lines.
    public init(begin: Int?, end: Int? = nil) {
        self.begin = begin
        self.end = end
    }
}

/// Where a ``CodeClimateIssue`` is.
public struct CodeClimateLocation: Codable, Sendable, Equatable {
    /// The lines of the issue.
    public let lines: CodeClimateLines
    /// The path of the file, relative to the root of the repository.
    public let path: String?

    /// Creates a location.
    public init(lines: CodeClimateLines, path: String?) {
        self.lines = lines
        self.path = path
    }
}

/// An entry of a Code Climate report, the format of the GitLab Code Quality report.
public struct CodeClimateIssue: Codable, Sendable, Equatable {
    /// The rule that found the issue.
    public let checkName: String
    /// What is wrong.
    public let description: String
    /// The tool that found the issue.
    public let engineName: String
    /// A stable identifier: the same issue gets the same value on every run.
    public let fingerprint: String
    /// `INFO`, `MINOR`, `MAJOR`, `CRITICAL` or `BLOCKER`, uppercased for GitLab.
    public let severity: String
    /// Always `issue` for GitLab.
    public let type: String
    /// Where the issue is.
    public let location: CodeClimateLocation

    enum CodingKeys: String, CodingKey {
        case checkName = "check_name"
        case description
        case engineName = "engine_name"
        case fingerprint
        case severity
        case type
        case location
    }

    /// Creates an issue.
    public init(
        checkName: String,
        description: String,
        engineName: String,
        fingerprint: String,
        severity: String,
        type: String = "issue",
        location: CodeClimateLocation
    ) {
        self.checkName = checkName
        self.description = description
        self.engineName = engineName
        self.fingerprint = fingerprint
        self.severity = severity
        self.type = type
        self.location = location
    }

    /// The issue of a diagnostic, or `nil` when it has no location: GitLab needs one.
    public init?(_ diagnostic: ReportDiagnostic, engineName: String = "executor") {
        guard let place = diagnostic.location else { return nil }

        self.init(
            checkName: engineName,
            description: diagnostic.message,
            engineName: engineName,
            fingerprint: diagnostic.fingerprint,
            severity: diagnostic.severity == .error ? "MAJOR" : "MINOR",
            location: CodeClimateLocation(lines: CodeClimateLines(begin: place.line), path: place.file)
        )
    }
}
