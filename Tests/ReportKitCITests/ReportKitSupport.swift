import Foundation
import ReportKit
@testable import ReportKitCI

/// A destination that records the reports it receives and can fail.
final class ReportDestinationMock: ReportDestination, @unchecked Sendable {
    let name: String
    private let error: (any Error)?
    private let lock = NSLock()
    private var reports: [CIReport] = []

    init(name: String, error: (any Error)? = nil) {
        self.name = name
        self.error = error
    }

    var published: [CIReport] {
        lock.withLock { reports }
    }

    func publish(_ report: CIReport) async throws {
        lock.withLock { reports.append(report) }
        if let error {
            throw error
        }
    }
}

struct FailureMock: Error, CustomStringConvertible {
    let description: String
}

/// Collects the lines sent to a `@Sendable (String) -> Void`.
final class LinesMock: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []

    var lines: [String] {
        lock.withLock { storage }
    }

    func add(_ line: String) {
        lock.withLock { storage.append(line) }
    }
}

/// A folder that is removed when the test ends.
struct TemporaryFolder {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    func file(_ name: String) -> URL {
        url.appendingPathComponent(name)
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}

enum Sample {
    static let location = ReportLocation(file: "Sources/A.swift", line: 3)
    static let warning = ReportDiagnostic(severity: .warning, message: "unused", location: location)
    static let error = ReportDiagnostic(severity: .error, message: "broken", location: location)
    static let report = CIReport(
        title: "CI",
        status: .warning,
        sections: [CIReportSection(title: "Build", status: .warning, blocks: [.text("done")])],
        diagnostics: [warning]
    )
}
