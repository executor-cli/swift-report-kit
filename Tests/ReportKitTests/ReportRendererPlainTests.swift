import Testing
@testable import ReportKit

struct ReportRendererPlainTests {
    private let renderer = ReportRendererPlain()

    @Test
    func rendersNothingWithoutBlocks() {
        #expect(renderer.render([]) == "")
    }

    @Test
    func underlinesHeadings() {
        let output = renderer.render([.heading(level: 1, text: "Title"), .heading(level: 2, text: "Sub")])

        #expect(output == "Title\n=====\n\nSub\n---\n")
    }

    @Test
    func separatesBlocksWithAnEmptyLine() {
        let output = renderer.render([.text("one"), .list(["a", "b"]), .code("let x = 1\nlet y = 2")])

        #expect(output == "one\n\n- a\n- b\n\n    let x = 1\n    let y = 2\n")
    }

    @Test
    func padsColumnsToTheWidestValueAndAligns() {
        let table = ReportTable(
            columns: ["Name", "Hits"],
            rows: [["a", "10"], ["bcd", "2"]],
            alignments: [.leading, .trailing]
        )

        let output = renderer.render([.table(table)])

        let expected = [
            "Name  Hits",
            "----  ----",
            "a       10",
            "bcd      2"
        ]
        #expect(output == expected.joined(separator: "\n") + "\n")
    }

    @Test
    func centersTextInItsColumn() {
        let table = ReportTable(columns: ["Status"], rows: [["x"]], alignments: [.center])

        #expect(renderer.render([.table(table)]) == "Status\n------\n  x\n")
    }

    @Test
    func completesShortRowsAndFlattensNewLines() {
        let table = ReportTable(columns: ["A", "B"], rows: [["1"], ["2", "x\ny"]])

        #expect(renderer.render([.table(table)]) == "A  B\n-  ---\n1\n2  x y\n")
    }

    @Test
    func replacesRowsBeyondMaxRowsWithAMoreLine() {
        let table = ReportTable(columns: ["N"], rows: [["1"], ["2"], ["3"]], maxRows: 2)

        #expect(renderer.render([.table(table)]) == "N\n-\n1\n2\n+1 more\n")
    }

    @Test
    func showsEveryRowWhenMaxRowsIsNotReached() {
        let table = ReportTable(columns: ["N"], rows: [["1"], ["2"]], maxRows: 2)

        #expect(renderer.render([.table(table)]) == "N\n-\n1\n2\n")
    }

    @Test
    func printsStatusWithoutColorsEvenOnAColorTerminal() {
        let plain = ReportRendererFactory.make(.plain, environment: ["GITLAB_CI": "true"], isTerminal: true)

        let output = plain.render([
            .status(.passed, text: "ok"),
            .status(.failed, text: "ko"),
            .status(.warning, text: "hm")
        ])

        #expect(output == "\u{2714} ok\n\n\u{2716} ko\n\n\u{26A0} hm\n")
    }

    @Test
    func printsNestedDetailsInFull() {
        let output = renderer.render([
            .details(summary: "More", blocks: [
                .text("inner"),
                .details(summary: "Deep", blocks: [.list(["x"])])
            ])
        ])

        #expect(output == "More\n  inner\n\n  Deep\n    - x\n")
    }

    @Test
    func printsEmptyDetailsAsTheirSummary() {
        #expect(renderer.render([.details(summary: "Nothing", blocks: [])]) == "Nothing\n")
    }
}
