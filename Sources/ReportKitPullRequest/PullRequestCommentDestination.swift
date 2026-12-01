import Foundation
import GitProviderModel
import GitProviderNetwork
import ReportKit
import ReportKitCI

/// Publishes a report as one comment on a pull request or merge request.
///
/// The comment starts with ``marker``, a hidden HTML comment. Every run posts a new comment, then deletes the
/// ones of the previous runs, so the report is the latest activity and never piles up.
public struct PullRequestCommentDestination: ReportDestination {
    /// The first line of the comment, used to find it again.
    public static let marker = "<!-- executor-report -->"

    public let name = "pull request comment"
    private let notes: any NotesMergeRequestRepository
    private let number: Int
    private let renderer: any ReportRenderer

    /// Creates the destination.
    ///
    /// - Parameters:
    ///   - notes: The repository of the pull request or merge request notes.
    ///   - number: The pull request number, or the merge request IID.
    ///   - renderer: The Markdown renderer. Give it the source linker of the job.
    public init(
        notes: any NotesMergeRequestRepository,
        number: Int,
        renderer: any ReportRenderer = ReportRendererFactory.make(.markdown)
    ) {
        self.notes = notes
        self.number = number
        self.renderer = renderer
    }

    public func publish(_ report: CIReport) async throws {
        // Newest first: with a paged listing, the comment of the previous run is on the first page.
        let page = try await notes.list(
            mergeRequestIID: number,
            queryParameters: QueryParametersNotesMergeRequest(orderBy: "created_at", sort: "desc")
        )
        let previous = page.data.filter { $0.body.hasPrefix(Self.marker) }
        let body = Self.marker + "\n" + renderer.render(report.blocks)
        _ = try await notes.create(mergeRequestIID: number, requestBody: .create(body: body))
        for note in previous {
            try await notes.delete(mergeRequestIID: number, objectID: note.id)
        }
    }
}
