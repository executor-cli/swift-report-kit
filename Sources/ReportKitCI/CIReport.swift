import Foundation
import ReportKit

/// How serious a ``ReportDiagnostic`` is.
public enum ReportDiagnosticSeverity: String, Codable, Sendable, Equatable {
    /// Makes the job fail.
    case error
    /// Needs attention but does not fail the job.
    case warning
}

/// An error or a warning, with the source line it comes from when known.
public struct ReportDiagnostic: Codable, Sendable, Equatable {
    /// How serious the diagnostic is.
    public var severity: ReportDiagnosticSeverity
    /// What is wrong.
    public var message: String
    /// The source line, relative to the root of the repository.
    public var location: ReportLocation?

    /// Creates a diagnostic.
    public init(severity: ReportDiagnosticSeverity, message: String, location: ReportLocation? = nil) {
        self.severity = severity
        self.message = message
        self.location = location
    }

    /// A stable identifier: the same diagnostic gets the same value on every run.
    public var fingerprint: String {
        let text = [severity.rawValue, location?.file ?? "", location.map { String($0.line) } ?? "", message]
            .joined(separator: "|")
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01B3
        }
        let hex = String(hash, radix: 16)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }
}

/// A titled part of a ``CIReport``, added by one command.
public struct CIReportSection: Codable, Sendable, Equatable {
    /// The title of the section.
    public var title: String
    /// The outcome of the section.
    public var status: ReportStatus
    /// The content of the section.
    public var blocks: [ReportBlock]

    /// Creates a section.
    public init(title: String, status: ReportStatus = .passed, blocks: [ReportBlock]) {
        self.title = title
        self.status = status
        self.blocks = blocks
    }
}

/// What a CI job reports: sections written by the commands and the diagnostics they found.
public struct CIReport: Codable, Sendable, Equatable {
    /// The title of the report.
    public var title: String
    /// The worst outcome of the sections and diagnostics.
    public var status: ReportStatus
    /// The sections, in the order the commands added them.
    public var sections: [CIReportSection]
    /// Every error and warning found.
    public var diagnostics: [ReportDiagnostic]

    /// Creates a report.
    public init(
        title: String,
        status: ReportStatus = .passed,
        sections: [CIReportSection] = [],
        diagnostics: [ReportDiagnostic] = []
    ) {
        self.title = title
        self.status = status
        self.sections = sections
        self.diagnostics = diagnostics
    }

    /// The report as blocks, ready for any `ReportRenderer`.
    public var blocks: [ReportBlock] {
        var blocks: [ReportBlock] = [.heading(level: 1, text: title), .status(status, text: statusText)]
        for section in sections {
            blocks.append(.heading(level: 2, text: section.title))
            blocks += section.blocks
        }
        if !diagnostics.isEmpty {
            blocks.append(.heading(level: 2, text: "Diagnostics"))
            blocks.append(.table(diagnosticsTable))
        }
        return blocks
    }

    static let maxDiagnosticRows = 50

    var computedStatus: ReportStatus {
        let hasFailedSection = sections.contains { $0.status == .failed }
        if hasFailedSection || diagnostics.contains(where: { $0.severity == .error }) {
            return .failed
        }
        if sections.contains(where: { $0.status == .warning }) || !diagnostics.isEmpty {
            return .warning
        }
        return .passed
    }

    private var statusText: String {
        switch status {
        case .passed: "Passed"
        case .failed: "Failed"
        case .warning: "Passed with warnings"
        }
    }

    private var diagnosticsTable: ReportTable {
        let rows = diagnostics.map { diagnostic in
            let place = diagnostic.location.map { ReportCell("\($0.file):\($0.line)", location: $0) }
            return [
                ReportCell(diagnostic.severity.rawValue),
                place ?? ReportCell(""),
                ReportCell(diagnostic.message)
            ]
        }
        return ReportTable(
            columns: ["Severity", "Location", "Message"],
            rows: rows,
            maxRows: Self.maxDiagnosticRows
        )
    }
}
