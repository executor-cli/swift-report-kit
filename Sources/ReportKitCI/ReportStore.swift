import Foundation
import ReportKit

/// Keeps the report of a job in a file, so every command of the job adds its part to it.
public protocol ReportStore: Sendable {
    /// The report, or `nil` when nothing has been added yet.
    func load() throws -> CIReport?
    /// Adds a section and its diagnostics, and updates the status of the report.
    func append(_ section: CIReportSection, diagnostics: [ReportDiagnostic]) throws
    /// Forgets the report.
    func reset() throws
}

/// Creates a ``ReportStore``.
public enum ReportStoreFactory {
    /// - Parameters:
    ///   - fileURL: The JSON file, for example `.executor/report.json`. Its folder is created when needed.
    ///   - title: The title of the report when the first section is added.
    public static func make(fileURL: URL, title: String = "Report") -> any ReportStore {
        ReportStoreDefault(fileURL: fileURL, title: title)
    }
}

struct ReportStoreDefault: ReportStore {
    let fileURL: URL
    let title: String

    func load() throws -> CIReport? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }

        return try JSONDecoder().decode(CIReport.self, from: Data(contentsOf: fileURL))
    }

    func append(_ section: CIReportSection, diagnostics: [ReportDiagnostic]) throws {
        var report = try load() ?? CIReport(title: title)
        report.sections.append(section)
        report.diagnostics += diagnostics
        report.status = report.computedStatus
        try ReportFiles.write(ReportJSON.encode(report), to: fileURL)
    }

    func reset() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }

        try FileManager.default.removeItem(at: fileURL)
    }
}
