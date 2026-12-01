import Foundation
import ReportKit

/// The outcome of one destination.
public struct ReportPublishResult: Sendable, Equatable {
    /// The name of the destination.
    public let destination: String
    /// What went wrong, with the secrets hidden, or `nil` when the report was published.
    public let failure: String?

    /// Creates a result.
    public init(destination: String, failure: String?) {
        self.destination = destination
        self.failure = failure
    }
}

/// Publishes a report to every registered destination. A destination that fails is reported as a warning
/// and the others still run.
public actor ReportPublisher {
    private var destinations: [any ReportDestination] = []
    private let secrets: [String]
    private let warn: @Sendable (String) -> Void

    /// - Parameters:
    ///   - secrets: Tokens to hide from warnings. They are replaced by `***`.
    ///   - warn: Receives each warning. It prints to the standard error by default.
    public init(
        secrets: [String] = [],
        warn: @escaping @Sendable (String) -> Void = { message in
            FileHandle.standardError.write(Data((message + "\n").utf8))
        }
    ) {
        self.secrets = secrets.filter { !$0.isEmpty }
        self.warn = warn
    }

    /// Adds a destination.
    public func register(_ destination: any ReportDestination) {
        destinations.append(destination)
    }

    /// Publishes the report to every destination, one after the other.
    @discardableResult
    public func publish(_ report: CIReport) async -> [ReportPublishResult] {
        var results: [ReportPublishResult] = []
        for destination in destinations {
            do {
                try await destination.publish(report)
                results.append(ReportPublishResult(destination: destination.name, failure: nil))
            } catch {
                let reason = redact("\(error)")
                warn("warning: report destination \(destination.name) failed: \(reason)")
                results.append(ReportPublishResult(destination: destination.name, failure: reason))
            }
        }
        return results
    }

    private func redact(_ text: String) -> String {
        secrets.reduce(text) { $0.replacingOccurrences(of: $1, with: "***") }
    }
}
