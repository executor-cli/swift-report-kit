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

    @Test("Posts a new comment and deletes the ones that carry the marker")
    func replacesComment() async throws {
        let notes = NotesMock()
        notes.existing = [
            NotesMock.note(id: 1, body: "hello"),
            NotesMock.note(id: 2, body: PullRequestCommentDestination.marker + "\nold"),
            NotesMock.note(id: 3, body: PullRequestCommentDestination.marker + "\nolder")
        ]
        let destination = PullRequestCommentDestination(notes: notes, number: 7)
        try await destination.publish(report)
        #expect(notes.created.count == 1)
        #expect(notes.updated.isEmpty)
        #expect(notes.deleted == [2, 3])
    }
}
