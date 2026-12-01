import Foundation
import GitProviderModel
import GitProviderNetwork
import ReportKit
import ReportKitCI

/// Publishes each error and warning as a comment on its line of the diff, like Danger.
///
/// Every comment starts with a marker made of the diagnostic fingerprint. A run creates the
/// missing comments, keeps the existing ones and deletes the ones whose diagnostic is gone.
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
    ///   - warn: Receives a line when one comment cannot be created.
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
        let wanted = report.diagnostics.filter { $0.location != nil }
        let existing = try await comments.list(mergeRequestIID: number)
        var known = Set<String>()
        let wantedPrints = Set(wanted.map(\.fingerprint))
        for comment in existing {
            guard let print = Self.fingerprint(in: comment.body) else { continue }

            if wantedPrints.contains(print) {
                known.insert(print)
            } else {
                try await comments.delete(mergeRequestIID: number, objectID: comment.id)
            }
        }
        var created = 0
        for diagnostic in wanted where !known.contains(diagnostic.fingerprint) {
            guard created < limit, let location = diagnostic.location else { continue }

            created += 1
            known.insert(diagnostic.fingerprint)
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
