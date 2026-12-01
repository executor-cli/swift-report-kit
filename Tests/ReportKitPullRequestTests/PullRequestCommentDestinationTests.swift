import ReportKit
import ReportKitCI
import Testing
@testable import ReportKitPullRequest

@Suite("PullRequestCommentDestination")
struct PullRequestCommentDestinationTests {
    private let report = CIReport(title: "CI", status: .passed, sections: [], diagnostics: [])

    @Test("Creates the comment with the marker when none exists")
    func createsComment() async throws {
        let notes = NotesMock()
        let destination = PullRequestCommentDestination(notes: notes, number: 7)
        try await destination.publish(report)
        #expect(notes.created.count == 1)
        #expect(notes.created.first?.hasPrefix(PullRequestCommentDestination.marker) == true)
        #expect(notes.updated.isEmpty)
    }

    @Test("Updates the comment that carries the marker")
    func updatesComment() async throws {
        let notes = NotesMock()
        notes.existing = [
            NotesMock.note(id: 1, body: "hello"),
            NotesMock.note(id: 2, body: PullRequestCommentDestination.marker + "\nold")
        ]
        let destination = PullRequestCommentDestination(notes: notes, number: 7)
        try await destination.publish(report)
        #expect(notes.created.isEmpty)
        #expect(notes.updated.map(\.0) == [2])
    }
}
