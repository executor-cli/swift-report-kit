import ReportKit
import Testing
@testable import ReportKitCI

struct CIReportTests {
    @Test
    func rendersAsMarkdownWithADiagnosticsTable() {
        let renderer = ReportRendererFactory.make(.markdown, environment: [:], isTerminal: false)

        let output = renderer.render(Sample.report.blocks)

        let expected = [
            "# CI",
            "",
            "\u{26A0}\u{FE0F} Passed with warnings",
            "",
            "## Build",
            "",
            "done",
            "",
            "## Diagnostics",
            "",
            "| Severity | Location | Message |",
            "| --- | --- | --- |",
            "| warning | Sources/A.swift:3 | unused |"
        ]
        #expect(output == expected.joined(separator: "\n") + "\n")
    }

    @Test
    func omitsTheDiagnosticsWhenThereAreNone() {
        let report = CIReport(title: "CI")

        #expect(report.blocks == [.heading(level: 1, text: "CI"), .status(.passed, text: "Passed")])
    }

    @Test
    func givesTheSameFingerprintToTheSameDiagnostic() {
        let same = ReportDiagnostic(severity: .warning, message: "unused", location: Sample.location)
        let moved = ReportDiagnostic(
            severity: .warning,
            message: "unused",
            location: ReportLocation(file: "Sources/A.swift", line: 4)
        )

        #expect(Sample.warning.fingerprint == same.fingerprint)
        #expect(Sample.warning.fingerprint != moved.fingerprint)
        #expect(Sample.warning.fingerprint != Sample.error.fingerprint)
        #expect(Sample.warning.fingerprint.count == 16)
    }
}
