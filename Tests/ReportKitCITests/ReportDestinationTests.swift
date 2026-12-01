import Foundation
import ReportKit
import Testing
@testable import ReportKitCI

struct ReportDestinationTests {
    @Test
    func consolePrintsTheRenderedReport() async throws {
        let output = LinesMock()
        let renderer = ReportRendererFactory.make(.plain, environment: [:], isTerminal: false)
        let destination = ReportDestinationFactory.console(renderer: renderer) { output.add($0) }

        try await destination.publish(Sample.report)

        #expect(output.lines == [renderer.render(Sample.report.blocks)])
        #expect(destination.name == "console")
    }

    @Test
    func jsonWritesTheWholeReport() async throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let fileURL = folder.file("out/report.json")

        try await ReportDestinationFactory.json(fileURL: fileURL).publish(Sample.report)

        let decoded = try JSONDecoder().decode(CIReport.self, from: Data(contentsOf: fileURL))
        #expect(decoded == Sample.report)
    }
}
