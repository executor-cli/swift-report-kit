import Foundation
import ReportKit
import ReportKitCI
import Testing
@testable import ReportKitGitHub

struct GitHubReportFactoryTests {
    private let environment = [
        "GITHUB_SERVER_URL": "https://github.com",
        "GITHUB_REPOSITORY": "org/repo",
        "GITHUB_SHA": "abc123"
    ]
    private let location = ReportLocation(file: "Sources/A.swift", line: 3)

    private var report: CIReport {
        CIReport(
            title: "CI",
            status: .warning,
            diagnostics: [ReportDiagnostic(severity: .warning, message: "unused", location: location)]
        )
    }

    @Test
    func buildsLinks() {
        let linker = GitHubReportFactory.sourceLinker(environment: environment)

        #expect(
            linker.link(file: "Sources/Foo.swift", line: 12)
                == "https://github.com/org/repo/blob/abc123/Sources/Foo.swift#L12"
        )
    }

    @Test
    func buildsEnterpriseLinks() {
        var environment = environment
        environment["GITHUB_SERVER_URL"] = "https://github.example.com/"
        let linker = GitHubReportFactory.sourceLinker(environment: environment)

        #expect(
            linker.link(file: "A.swift", line: 1)
                == "https://github.example.com/org/repo/blob/abc123/A.swift#L1"
        )
    }

    @Test
    func buildsNoLinkWhenAVariableIsMissingOrEmpty() {
        var missing = environment
        missing["GITHUB_SHA"] = nil
        var empty = environment
        empty["GITHUB_REPOSITORY"] = ""

        #expect(GitHubReportFactory.sourceLinker(environment: [:]).link(file: "A.swift", line: 1) == nil)
        #expect(GitHubReportFactory.sourceLinker(environment: missing).link(file: "A.swift", line: 1) == nil)
        #expect(GitHubReportFactory.sourceLinker(environment: empty).link(file: "A.swift", line: 1) == nil)
    }

    @Test
    func makesThePathRelativeToTheRepositoryRoot() {
        let linker = GitHubReportFactory.sourceLinker(environment: environment)

        let expected = "https://github.com/org/repo/blob/abc123/A.swift#L1"
        #expect(linker.link(file: "./A.swift", line: 1) == expected)
        #expect(linker.link(file: "/A.swift", line: 1) == expected)
    }

    @Test
    func keepsHiddenFoldersAndEncodesSpaces() {
        let linker = GitHubReportFactory.sourceLinker(environment: environment)

        #expect(
            linker.link(file: ".github/ci.yml", line: 3)
                == "https://github.com/org/repo/blob/abc123/.github/ci.yml#L3"
        )
        #expect(
            linker.link(file: "Sources/My File.swift", line: 1)
                == "https://github.com/org/repo/blob/abc123/Sources/My%20File.swift#L1"
        )
    }

    @Test
    func stepSummaryAppendsLinkedMarkdownToTheSummaryFile() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let summary = folder.appendingPathComponent("summary.md")
        var environment = environment
        environment["GITHUB_STEP_SUMMARY"] = summary.path
        let destination = GitHubReportFactory.stepSummary(environment: environment)

        try await destination.publish(report)
        try await destination.publish(report)

        let markdown = ReportRendererFactory.make(
            .markdown,
            environment: [:],
            isTerminal: false,
            linker: GitHubReportFactory.sourceLinker(environment: environment)
        )
        let once = markdown.render(report.blocks) + "\n"
        let link = "https://github.com/org/repo/blob/abc123/Sources/A.swift#L3"
        #expect(once.contains("| warning | [Sources/A.swift:3](\(link)) | unused |"))
        #expect(try String(contentsOf: summary, encoding: .utf8) == once + once)
    }

    @Test
    func stepSummaryIsUnavailableOutsideGitHubActions() async {
        let destination = GitHubReportFactory.stepSummary(environment: [:])

        await #expect(throws: ReportDestinationError.unavailable("GITHUB_STEP_SUMMARY is not set")) {
            try await destination.publish(report)
        }
    }
}
