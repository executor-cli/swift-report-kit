import Foundation
import ReportKit

/// A place a ``CIReport`` is published to: the console, a file, a pull request...
public protocol ReportDestination: Sendable {
    /// A short name, used in warnings.
    var name: String { get }
    /// Publishes the report. A failure is reported by the ``ReportPublisher``, it never stops the others.
    func publish(_ report: CIReport) async throws
}

/// Why a destination cannot publish.
public enum ReportDestinationError: Error, Equatable, CustomStringConvertible {
    /// The environment lacks something the destination needs.
    case unavailable(String)

    /// A readable explanation.
    public var description: String {
        switch self {
        case let .unavailable(reason): reason
        }
    }
}
