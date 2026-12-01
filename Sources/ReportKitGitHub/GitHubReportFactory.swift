import Foundation
import ReportKit
import ReportKitCI

/// Creates what reports need on GitHub Actions.
public enum GitHubReportFactory {
    /// Builds `<server>/<repository>/blob/<sha>/<path>#L<line>` links from `GITHUB_SERVER_URL`,
    /// `GITHUB_REPOSITORY` and `GITHUB_SHA`. It builds no link when one of them is missing.
    public static func sourceLinker(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> any SourceLinker {
        GitHubSourceLinker(environment: environment)
    }

    /// Adds the report, as Markdown with source links, to the summary of the step (`GITHUB_STEP_SUMMARY`).
    public static func stepSummary(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> any ReportDestination {
        GitHubStepSummaryDestination(
            environment: environment,
            renderer: ReportRendererFactory.make(
                .markdown,
                environment: environment,
                isTerminal: false,
                linker: sourceLinker(environment: environment)
            )
        )
    }
}

struct GitHubSourceLinker: SourceLinker {
    private let blobURL: String?

    init(environment: [String: String]) {
        if let server = SourceLink.value("GITHUB_SERVER_URL", in: environment),
           let repository = SourceLink.value("GITHUB_REPOSITORY", in: environment),
           let sha = SourceLink.value("GITHUB_SHA", in: environment) {
            self.blobURL = "\(server)/\(repository)/blob/\(sha)"
        } else {
            self.blobURL = nil
        }
    }

    func link(file: String, line: Int) -> String? {
        blobURL.map { SourceLink.make(blobURL: $0, file: file, line: line) }
    }
}

struct GitHubStepSummaryDestination: ReportDestination {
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
