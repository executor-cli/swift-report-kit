import Foundation
import ReportKit
import ReportKitCI

/// Creates what reports need on GitLab CI.
public enum GitLabReportFactory {
    /// Builds `<project>/-/blob/<sha>/<path>#L<line>` links from `CI_PROJECT_URL` and `CI_COMMIT_SHA`.
    /// It builds no link when one of them is missing.
    public static func sourceLinker(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> any SourceLinker {
        GitLabSourceLinker(environment: environment)
    }

    /// Whether the output shows colors: GitLab job logs do without a terminal (`GITLAB_CI=true`).
    /// Pass it as `isTerminal` to `ReportRendererFactory.make`.
    public static func showsColors(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        isTerminal: Bool = isatty(STDOUT_FILENO) != 0
    ) -> Bool {
        isTerminal || environment["GITLAB_CI"] == "true"
    }

    /// The file name GitLab's Code Quality template uses, the same as `assay`.
    public static let codeQualityFileName = "gl-code-quality-report.json"

    /// Writes the diagnostics that have a location as a Code Quality report: a JSON array of
    /// ``CodeClimateIssue``, to declare as `artifacts:reports:codequality` in `.gitlab-ci.yml`.
    /// - Parameter fileURL: ``codeQualityFileName`` in the working directory by default. Give each job
    ///   its own name when several jobs of a pipeline publish a report: GitLab merges them.
    public static func codeQuality(
        fileURL: URL = URL(fileURLWithPath: codeQualityFileName)
    ) -> any ReportDestination {
        GitLabCodeQualityDestination(fileURL: fileURL)
    }
}

struct GitLabSourceLinker: SourceLinker {
    private let blobURL: String?

    init(environment: [String: String]) {
        if let project = SourceLink.value("CI_PROJECT_URL", in: environment),
           let sha = SourceLink.value("CI_COMMIT_SHA", in: environment) {
            self.blobURL = "\(project)/-/blob/\(sha)"
        } else {
            self.blobURL = nil
        }
    }

    func link(file: String, line: Int) -> String? {
        blobURL.map { SourceLink.make(blobURL: $0, file: file, line: line) }
    }
}

struct GitLabCodeQualityDestination: ReportDestination {
    let name = "code-quality"
    let fileURL: URL

    func publish(_ report: CIReport) async throws {
        let issues = report.diagnostics.compactMap { CodeClimateIssue($0) }
        try ReportFiles.write(ReportJSON.encode(issues), to: fileURL)
    }
}
