import Foundation
import ReportKit
import ReportKitCI
import Testing
@testable import ReportKitGitLab

struct GitLabReportFactoryTests {
    private let environment = [
        "CI_PROJECT_URL": "https://gitlab.com/group/project",
        "CI_COMMIT_SHA": "def456"
    ]
    private let location = ReportLocation(file: "Sources/A.swift", line: 3)

    @Test
    func buildsLinks() {
        let linker = GitLabReportFactory.sourceLinker(environment: environment)

        #expect(
            linker.link(file: "Sources/Foo.swift", line: 12)
                == "https://gitlab.com/group/project/-/blob/def456/Sources/Foo.swift#L12"
        )
    }

    @Test
    func buildsNoLinkWhenAVariableIsMissingOrEmpty() {
        var empty = environment
        empty["CI_COMMIT_SHA"] = ""

        #expect(GitLabReportFactory.sourceLinker(environment: [:]).link(file: "A.swift", line: 1) == nil)
        #expect(GitLabReportFactory.sourceLinker(environment: empty).link(file: "A.swift", line: 1) == nil)
    }

    @Test
    func showsColorsInJobLogsWithoutATerminal() {
        #expect(GitLabReportFactory.showsColors(environment: ["GITLAB_CI": "true"], isTerminal: false))
        #expect(!GitLabReportFactory.showsColors(environment: ["GITLAB_CI": "false"], isTerminal: false))
        #expect(GitLabReportFactory.showsColors(environment: [:], isTerminal: true))
    }

    @Test
    func codeQualityWritesOneIssueForEachLocatedDiagnostic() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fileURL = folder.appendingPathComponent("gl-code-quality-report.json")
        let error = ReportDiagnostic(severity: .error, message: "broken", location: location)
        let warning = ReportDiagnostic(severity: .warning, message: "unused", location: location)
        let report = CIReport(
            title: "CI",
            diagnostics: [error, warning, ReportDiagnostic(severity: .error, message: "none")]
        )

        try await GitLabReportFactory.codeQuality(fileURL: fileURL).publish(report)

        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL))
        let issues = try #require(json as? [[String: Any]])
        #expect(issues.count == 2)
        let first = issues[0]
        #expect(first["description"] as? String == "broken")
        #expect(first["check_name"] as? String == "executor")
        #expect(first["engine_name"] as? String == "executor")
        #expect(first["type"] as? String == "issue")
        #expect(first["severity"] as? String == "MAJOR")
        #expect(first["fingerprint"] as? String == error.fingerprint)
        let place = try #require(first["location"] as? [String: Any])
        #expect(place["path"] as? String == "Sources/A.swift")
        #expect((place["lines"] as? [String: Int])?["begin"] == 3)
        #expect(issues[1]["severity"] as? String == "MINOR")
    }

    @Test
    func codeClimateIssueRoundTripsWithTheSnakeCaseKeys() throws {
        let issue = CodeClimateIssue(
            checkName: "unused",
            description: "unused import",
            engineName: "swiftlint",
            fingerprint: "abc",
            severity: "MINOR",
            location: CodeClimateLocation(lines: CodeClimateLines(begin: 3, end: 4), path: "A.swift")
        )

        let data = try JSONEncoder().encode(issue)

        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(json.keys) == [
            "check_name",
            "description",
            "engine_name",
            "fingerprint",
            "severity",
            "type",
            "location"
        ])
        #expect(try JSONDecoder().decode(CodeClimateIssue.self, from: data) == issue)
    }

    @Test
    func codeQualityWritesTheFileNameGitLabRecognizesByDefault() throws {
        let destination = try #require(GitLabReportFactory.codeQuality() as? GitLabCodeQualityDestination)

        #expect(GitLabReportFactory.codeQualityFileName == "gl-code-quality-report.json")
        #expect(destination.fileURL.path == FileManager.default
            .currentDirectoryPath + "/gl-code-quality-report.json")
    }

    @Test
    func codeQualityWritesAnEmptyListWithoutDiagnostics() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fileURL = folder.appendingPathComponent("report.json")

        try await GitLabReportFactory.codeQuality(fileURL: fileURL).publish(CIReport(title: "CI"))

        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL))
        #expect((json as? [Any])?.isEmpty == true)
    }
}
