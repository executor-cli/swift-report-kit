import Foundation
import Testing
@testable import ReportKit

struct ReportDestinationTests {
    @Test
    func consolePrintsTheRenderedReport() async throws {
        let output = LinesMock()
        let destination = ReportDestinationFactory.console(
            kind: .plain,
            environment: [:],
            isTerminal: false,
            output: { output.add($0) }
        )

        try await destination.publish(Sample.report)

        let expected = ReportRendererPlain().render(Sample.report.blocks)
        #expect(output.lines == [expected])
        #expect(destination.name == "console")
    }

    @Test
    func gitHubSummaryAppendsMarkdownToTheSummaryFile() async throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        try FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
        let summary = folder.file("summary.md")
        let destination = ReportDestinationFactory.gitHubStepSummary(
            environment: ["GITHUB_STEP_SUMMARY": summary.path]
        )

        try await destination.publish(Sample.report)
        try await destination.publish(Sample.report)

        let markdown = ReportRendererMarkdown(linker: SourceLinkerFactory.make(environment: [:]))
        let once = markdown.render(Sample.report.blocks) + "\n"
        #expect(try String(contentsOf: summary, encoding: .utf8) == once + once)
    }

    @Test
    func gitHubSummaryIsUnavailableOutsideGitHubActions() async {
        let destination = ReportDestinationFactory.gitHubStepSummary(environment: [:])

        await #expect(throws: ReportDestinationError.unavailable("GITHUB_STEP_SUMMARY is not set")) {
            try await destination.publish(Sample.report)
        }
    }

    @Test
    func codeQualityWritesOneIssueForEachLocatedDiagnostic() async throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let fileURL = folder.file("gl-code-quality-report.json")
        let report = CIReport(
            title: "CI",
            diagnostics: [Sample.error, Sample.warning, ReportDiagnostic(severity: .error, message: "none")]
        )

        try await ReportDestinationFactory.codeQuality(fileURL: fileURL).publish(report)

        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL))
        let issues = try #require(json as? [[String: Any]])
        #expect(issues.count == 2)
        let first = issues[0]
        #expect(first["description"] as? String == "broken")
        #expect(first["check_name"] as? String == "executor")
        #expect(first["severity"] as? String == "major")
        #expect(first["fingerprint"] as? String == Sample.error.fingerprint)
        let location = try #require(first["location"] as? [String: Any])
        #expect(location["path"] as? String == "Sources/A.swift")
        #expect((location["lines"] as? [String: Int])?["begin"] == 3)
        #expect(issues[1]["severity"] as? String == "minor")
    }

    @Test
    func codeQualityWritesAnEmptyListWithoutDiagnostics() async throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let fileURL = folder.file("report.json")

        try await ReportDestinationFactory.codeQuality(fileURL: fileURL).publish(CIReport(title: "CI"))

        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL))
        #expect((json as? [Any])?.isEmpty == true)
    }

    @Test
    func jsonWritesTheWholeReport() async throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let fileURL = folder.file("out/report.json")

        try await ReportDestinationFactory.json(fileURL: fileURL).publish(Sample.report)

        let decoded = try JSONDecoder().decode(CIReport.self, from: Data(contentsOf: fileURL))
        #expect(decoded == Sample.report)
    }
}
