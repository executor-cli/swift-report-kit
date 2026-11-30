import Foundation
import Testing
@testable import ReportKit

struct ReportBlockTests {
    @Test
    func survivesAJSONRoundTrip() throws {
        let blocks: [ReportBlock] = [
            .heading(level: 2, text: "Title"),
            .text("text"),
            .list(["a", "b"]),
            .table(ReportTable(
                columns: ["A"],
                rows: [[ReportCell("x", location: ReportLocation(file: "f.swift", line: 3))]],
                alignments: [.trailing],
                maxRows: 5
            )),
            .details(summary: "More", blocks: [.status(.warning, text: "careful"), .code("let x = 1")])
        ]

        let data = try JSONEncoder().encode(blocks)
        let decoded = try JSONDecoder().decode([ReportBlock].self, from: data)

        #expect(decoded == blocks)
    }

    @Test
    func buildsCellsFromStringLiterals() {
        let cell: ReportCell = "text"

        #expect(cell == ReportCell("text", location: nil))
    }
}
