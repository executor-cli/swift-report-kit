import Foundation

/// Creates the destinations that need no network.
public enum ReportDestinationFactory {
    /// Prints the report.
    /// - Parameters:
    ///   - kind: How the report is drawn.
    ///   - environment: The environment variables, read for colors and source links.
    ///   - isTerminal: Whether the output is a terminal.
    ///   - output: Receives the text. It prints to the standard output by default.
    public static func console(
        kind: ReportRendererKind = .console,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        isTerminal: Bool = isatty(STDOUT_FILENO) != 0,
        output: @escaping @Sendable (String) -> Void = { text in print(text, terminator: "") }
    ) -> any ReportDestination {
        ReportDestinationConsole(
            renderer: ReportRendererFactory.make(kind, environment: environment, isTerminal: isTerminal),
            output: output
        )
    }

    /// Adds the report, as Markdown, to the summary of the GitHub Actions step (`GITHUB_STEP_SUMMARY`).
    public static func gitHubStepSummary(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> any ReportDestination {
        ReportDestinationGitHubSummary(
            environment: environment,
            renderer: ReportRendererFactory.make(.markdown, environment: environment, isTerminal: false)
        )
    }

    /// Writes the diagnostics that have a location as a GitLab Code Quality report.
    public static func codeQuality(fileURL: URL) -> any ReportDestination {
        ReportDestinationCodeQuality(fileURL: fileURL)
    }

    /// Writes the report as JSON.
    public static func json(fileURL: URL) -> any ReportDestination {
        ReportDestinationJSON(fileURL: fileURL)
    }
}

struct ReportDestinationConsole: ReportDestination {
    let name = "console"
    let renderer: any ReportRenderer
    let output: @Sendable (String) -> Void

    func publish(_ report: CIReport) async throws {
        output(renderer.render(report.blocks))
    }
}

struct ReportDestinationGitHubSummary: ReportDestination {
    let name = "github-summary"
    let environment: [String: String]
    let renderer: any ReportRenderer

    func publish(_ report: CIReport) async throws {
        guard let path = environment["GITHUB_STEP_SUMMARY"], !path.isEmpty else {
            throw ReportDestinationError.unavailable("GITHUB_STEP_SUMMARY is not set")
        }
        try ReportFiles.append(renderer.render(report.blocks) + "\n", toFileAt: path)
    }
}

struct ReportDestinationJSON: ReportDestination {
    let name = "json"
    let fileURL: URL

    func publish(_ report: CIReport) async throws {
        try ReportFiles.write(ReportJSON.encode(report), to: fileURL)
    }
}

struct ReportDestinationCodeQuality: ReportDestination {
    let name = "code-quality"
    let fileURL: URL

    func publish(_ report: CIReport) async throws {
        let issues = report.diagnostics.compactMap(CodeQualityIssue.init)
        try ReportFiles.write(ReportJSON.encode(issues), to: fileURL)
    }
}

/// An entry of the GitLab Code Quality report.
struct CodeQualityIssue: Encodable {
    struct Location: Encodable {
        struct Lines: Encodable {
            let begin: Int
        }

        let path: String
        let lines: Lines
    }

    let description: String
    let checkName: String
    let fingerprint: String
    let severity: String
    let location: Location

    enum CodingKeys: String, CodingKey {
        case description
        case checkName = "check_name"
        case fingerprint
        case severity
        case location
    }

    init?(_ diagnostic: ReportDiagnostic) {
        guard let place = diagnostic.location else { return nil }
        description = diagnostic.message
        checkName = "executor"
        fingerprint = diagnostic.fingerprint
        severity = diagnostic.severity == .error ? "major" : "minor"
        location = Location(path: place.file, lines: Location.Lines(begin: place.line))
    }
}
