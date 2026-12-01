import Foundation
import ReportKit

/// Creates the destinations that work on any CI.
public enum ReportDestinationFactory {
    /// Prints the report.
    /// - Parameters:
    ///   - renderer: How the report is drawn. Give it the source linker and colors of the CI.
    ///   - output: Receives the text. It prints to the standard output by default.
    public static func console(
        renderer: any ReportRenderer = ReportRendererFactory.make(.console),
        output: @escaping @Sendable (String) -> Void = { text in print(text, terminator: "") }
    ) -> any ReportDestination {
        ReportDestinationConsole(renderer: renderer, output: output)
    }

    /// Writes the report as JSON.
    public static func json(fileURL: URL) -> any ReportDestination {
        ReportDestinationJSON(fileURL: fileURL)
    }
}

struct ReportDestinationConsole: ReportDestination {
    let name = "console"
    let renderer: any ReportRenderer
    let output: @Sendable (String) -> Void

    func publish(_ report: CIReport) async throws {
        output(renderer.render(report.blocks))
    }
}

struct ReportDestinationJSON: ReportDestination {
    let name = "json"
    let fileURL: URL

    func publish(_ report: CIReport) async throws {
        try ReportFiles.write(ReportJSON.encode(report), to: fileURL)
    }
}
