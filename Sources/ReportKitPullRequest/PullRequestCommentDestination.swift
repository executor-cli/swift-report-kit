import Foundation
import GitProviderModel
import GitProviderNetwork
import ReportKit
import ReportKitCI

/// Publishes a report as one comment on a pull request or merge request.
///
/// The comment starts with ``marker``. The next run finds it again and updates it,
/// so a pull request never collects one comment per run.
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
        let body = Self.marker + "\n" + renderer.render(report.blocks)
        let request = NotesMergeRequestRequest.create(body: body)
        // Oldest first: the comment of the first run stays on the first page.
        let page = try await notes.list(
            mergeRequestIID: number,
            queryParameters: QueryParametersNotesMergeRequest(orderBy: "created_at", sort: "asc")
        )
        if let existing = page.data.first(where: { $0.body.hasPrefix(Self.marker) }) {
            _ = try await notes.update(mergeRequestIID: number, objectID: existing.id, requestBody: request)
        } else {
            _ = try await notes.create(mergeRequestIID: number, requestBody: request)
        }
    }
}
