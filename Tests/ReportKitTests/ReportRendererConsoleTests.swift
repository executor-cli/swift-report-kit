import Testing
@testable import ReportKit

struct ReportRendererConsoleTests {
    private let reset = "\u{1B}[0m"

    @Test
    func colorsTheStatusSymbols() {
        let output = ReportRendererConsole(colored: true).render([
            .status(.passed, text: "ok"),
            .status(.failed, text: "ko"),
            .status(.warning, text: "hm")
        ])

        let expected = "\u{1B}[32m\u{2714}\(reset) ok\n\n"
            + "\u{1B}[31m\u{2716}\(reset) ko\n\n"
            + "\u{1B}[33m\u{26A0}\(reset) hm\n"
        #expect(output == expected)
    }

    @Test
    func printsHeadingsAndTableHeadersInBold() {
        let table = ReportTable(columns: ["N"], rows: [["1"]])

        let output = ReportRendererConsole(colored: true).render([
            .heading(level: 1, text: "Title"),
            .table(table)
        ])

        #expect(output == "\u{1B}[1mTitle\(reset)\n=====\n\n\u{1B}[1mN\(reset)\n-\n1\n")
    }

    @Test
    func padsColumnsByVisibleTextNotByEscapeCodes() {
        let table = ReportTable(
            columns: ["Name", "Hits"],
            rows: [["a", "10"]],
            alignments: [.leading, .trailing]
        )

        let output = ReportRendererConsole(colored: true).render([.table(table)])

        #expect(output == "\u{1B}[1mName  Hits\(reset)\n----  ----\na       10\n")
    }

    @Test
    func printsTheSameLayoutAsPlainWithoutColors() {
        let table = ReportTable(
            columns: ["File", "%"],
            rows: [["Foo.swift", "95"]],
            alignments: [.leading, .trailing]
        )
        let blocks: [ReportBlock] = [
            .heading(level: 2, text: "Coverage"),
            .table(table),
            .status(.warning, text: "low"),
            .details(summary: "More", blocks: [.text("inner")])
        ]

        let console = ReportRendererConsole(colored: false)

        #expect(console.render(blocks) == ReportRendererPlain().render(blocks))
    }
}
