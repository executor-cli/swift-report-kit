import Foundation
import GitProviderModel
import ReportKit
import ReportKitCI
import Testing
@testable import ReportKitPullRequest

@Suite("InlineDiagnosticsDestination")
struct InlineDiagnosticsDestinationTests {
    private func diagnostic(_ line: Int, _ message: String = "m") -> ReportDiagnostic {
        ReportDiagnostic(
            severity: .warning,
            message: message,
            location: ReportLocation(file: "A.swift", line: line)
        )
    }

    private func report(_ diagnostics: [ReportDiagnostic]) -> CIReport {
        CIReport(title: "CI", status: .warning, sections: [], diagnostics: diagnostics)
    }

    @Test("Creates one comment per located diagnostic")
    func createsComments() async throws {
        let mock = DiffCommentsMock()
        let destination = InlineDiagnosticsDestination(comments: mock, number: 3)
        try await destination.publish(report([diagnostic(1), diagnostic(2)]))
        #expect(mock.created.map(\.line) == [1, 2])
        #expect(mock.created.first?.body.hasPrefix(InlineDiagnosticsDestination.markerPrefix) == true)
    }

    @Test("Posts every comment again and deletes the marked ones of the previous run")
    func replacesComments() async throws {
        let kept = diagnostic(1)
        let mock = DiffCommentsMock()
        mock.existing = [
            DiffComment(id: 10, body: InlineDiagnosticsDestination.body(for: kept), path: "A.swift", line: 1),
            DiffComment(id: 11, body: "<!-- executor-report:dead -->\nold", path: "A.swift", line: 9),
            DiffComment(id: 12, body: "human comment", path: "A.swift", line: 4)
        ]
        let destination = InlineDiagnosticsDestination(comments: mock, number: 3)
        try await destination.publish(report([kept, diagnostic(2), kept]))
        #expect(mock.created.map(\.line) == [1, 2])
        #expect(mock.deleted == [10, 11])
    }

    @Test("Stops at the limit")
    func respectsLimit() async throws {
        let mock = DiffCommentsMock()
        let destination = InlineDiagnosticsDestination(comments: mock, number: 3, limit: 2)
        try await destination.publish(report((1 ... 5).map { diagnostic($0) }))
        #expect(mock.created.count == 2)
    }

    @Test("A failing comment is reported and the others are still created")
    func isolatesFailure() async throws {
        let mock = DiffCommentsMock()
        mock.failingLines = [1]
        let lines = LinesBox()
        let destination = InlineDiagnosticsDestination(comments: mock, number: 3, warn: { lines.add($0) })
        try await destination.publish(report([diagnostic(1), diagnostic(2)]))
        #expect(mock.created.map(\.line) == [2])
        #expect(lines.values.count == 1)
    }

    @Test("Reads the fingerprint of a marker")
    func parsesFingerprint() {
        let body = InlineDiagnosticsDestination.body(for: diagnostic(1))
        #expect(InlineDiagnosticsDestination.fingerprint(in: body) == diagnostic(1).fingerprint)
        #expect(InlineDiagnosticsDestination.fingerprint(in: "plain") == nil)
    }
}

final class LinesBox: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []
    var values: [String] {
        lock.withLock { storage }
    }

    func add(_ line: String) {
        lock.withLock { storage.append(line) }
    }
}
