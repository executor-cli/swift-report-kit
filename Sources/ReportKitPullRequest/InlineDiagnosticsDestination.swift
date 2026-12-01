import Foundation
import GitProviderModel
import GitProviderNetwork
import ReportKit
import ReportKitCI

/// Publishes each error and warning as a comment on its line of the diff, like Danger.
///
/// Every comment starts with a marker, a hidden HTML comment made of the diagnostic fingerprint. Every run
/// posts the comments again, then deletes the marked comments of the previous runs.
/// A diagnostic that gets no comment (over the limit, line outside the diff) stays in the
/// "Diagnostics" table of the summary, which links to the line.
public struct InlineDiagnosticsDestination: ReportDestination {
    /// The prefix of the marker of an inline comment.
    public static let markerPrefix = "<!-- executor-report:"

    public let name = "inline comments"
    private let comments: any DiffCommentsRepository
    private let number: Int
    private let limit: Int
    private let warn: @Sendable (String) -> Void

    /// Creates the destination.
    ///
    /// - Parameters:
    ///   - comments: The repository of the diff comments.
    ///   - number: The pull request number, or the merge request IID.
    ///   - limit: The most comments a run creates. The default is 50.
    ///   - warn: Receives a line when one comment cannot be created or deleted.
    public init(
        comments: any DiffCommentsRepository,
        number: Int,
        limit: Int = 50,
        warn: @escaping @Sendable (String) -> Void = { _ in }
    ) {
        self.comments = comments
        self.number = number
        self.limit = limit
        self.warn = warn
    }

    public func publish(_ report: CIReport) async throws {
        let previous = try await comments.list(mergeRequestIID: number)
            .filter { Self.fingerprint(in: $0.body) != nil }
        var posted = Set<String>()
        for diagnostic in report.diagnostics {
            guard posted.count < limit,
                  let location = diagnostic.location,
                  posted.insert(diagnostic.fingerprint).inserted
            else { continue }

            let request = DiffCommentRequest(
                path: location.file,
                line: location.line,
                body: Self.body(for: diagnostic)
            )
            do {
                _ = try await comments.create(mergeRequestIID: number, requestBody: request)
            } catch {
                warn("warning: no inline comment for \(location.file):\(location.line): \(error)")
            }
        }
        for comment in previous {
            do {
                try await comments.delete(mergeRequestIID: number, objectID: comment.id)
            } catch {
                warn("warning: inline comment \(comment.id) not deleted: \(error)")
            }
        }
    }

    static func body(for diagnostic: ReportDiagnostic) -> String {
        let label = diagnostic.severity == .error ? "Error" : "Warning"
        return "\(markerPrefix)\(diagnostic.fingerprint) -->\n**\(label)**: \(diagnostic.message)"
    }

    static func fingerprint(in body: String) -> String? {
        guard body.hasPrefix(markerPrefix) else { return nil }

        let rest = body.dropFirst(markerPrefix.count)
        guard let end = rest.range(of: " -->") else { return nil }

        return String(rest[rest.startIndex ..< end.lowerBound])
    }
}
