import Testing
@testable import ReportKit

struct ReportRendererMarkdownTests {
    private let local = ReportRendererMarkdown(linker: nil)
    private let linked = ReportRendererMarkdown(linker: SourceLinkerMock())
    private let location = ReportLocation(file: "Sources/Foo.swift", line: 12)

    @Test
    func rendersNothingWithoutBlocks() {
        #expect(local.render([]) == "")
    }

    @Test
    func rendersHeadingsTextAndLists() {
        let output = local.render([
            .heading(level: 1, text: "Title"),
            .heading(level: 2, text: "Sub"),
            .text("Some text"),
            .list(["a", "b"])
        ])

        #expect(output == "# Title\n\n## Sub\n\nSome text\n\n- a\n- b\n")
    }

    @Test
    func keepsHeadingLevelsBetweenOneAndSix() {
        #expect(local.render([.heading(level: 0, text: "A")]) == "# A\n")
        #expect(local.render([.heading(level: 9, text: "A")]) == "###### A\n")
    }

    @Test
    func rendersAStandardTableWithAlignments() {
        let table = ReportTable(
            columns: ["File", "Coverage", "Status"],
            rows: [["Foo.swift", "95%", "\u{2705}"]],
            alignments: [.leading, .trailing, .center]
        )

        let output = local.render([.table(table)])

        let expected = [
            "| File | Coverage | Status |",
            "| --- | ---: | :---: |",
            "| Foo.swift | 95% | \u{2705} |"
        ]
        #expect(output == expected.joined(separator: "\n") + "\n")
    }

    @Test
    func escapesPipesAndNewLinesInCells() {
        let table = ReportTable(columns: ["A|B", "C"], rows: [["x|y", "1\n2"]])

        #expect(local.render([.table(table)]) == "| A\\|B | C |\n| --- | --- |\n| x\\|y | 1<br>2 |\n")
    }

    @Test
    func completesShortRows() {
        let table = ReportTable(columns: ["A", "B"], rows: [["1"]])

        #expect(local.render([.table(table)]) == "| A | B |\n| --- | --- |\n| 1 |  |\n")
    }

    @Test
    func replacesRowsBeyondMaxRowsWithAMoreLine() {
        let table = ReportTable(columns: ["N"], rows: [["1"], ["2"], ["3"]], maxRows: 2)

        #expect(local.render([.table(table)]) == "| N |\n| --- |\n| 1 |\n| 2 |\n\n_+1 more_\n")
    }

    @Test
    func linksCellsToTheSourceLine() {
        let table = ReportTable(columns: ["Where"], rows: [[ReportCell("Foo.swift:12", location: location)]])

        let output = linked.render([.table(table)])

        let link = "https://example.com/Sources/Foo.swift#L12"
        #expect(output == "| Where |\n| --- |\n| [Foo.swift:12](\(link)) |\n")
    }

    @Test
    func leavesCellsWithoutLinkWithoutALinker() {
        let table = ReportTable(columns: ["Where"], rows: [[ReportCell("Foo.swift:12", location: location)]])

        #expect(local.render([.table(table)]) == "| Where |\n| --- |\n| Foo.swift:12 |\n")
    }

    @Test
    func leavesCellsWithoutLocationUnlinked() {
        let table = ReportTable(columns: ["Where"], rows: [["Foo.swift:12"]])

        #expect(linked.render([.table(table)]) == "| Where |\n| --- |\n| Foo.swift:12 |\n")
    }

    @Test
    func rendersStatusWithEmoji() {
        let output = local.render([
            .status(.passed, text: "ok"),
            .status(.failed, text: "ko"),
            .status(.warning, text: "hm")
        ])

        #expect(output == "\u{2705} ok\n\n\u{274C} ko\n\n\u{26A0}\u{FE0F} hm\n")
    }

    @Test
    func rendersNestedDetails() {
        let output = local.render([
            .details(summary: "More", blocks: [
                .text("inner"),
                .details(summary: "Deep", blocks: [.list(["x"])])
            ])
        ])

        let expected = [
            "<details>",
            "<summary>More</summary>",
            "",
            "inner",
            "",
            "<details>",
            "<summary>Deep</summary>",
            "",
            "- x",
            "",
            "</details>",
            "",
            "</details>"
        ]
        #expect(output == expected.joined(separator: "\n") + "\n")
    }

    @Test
    func rendersEmptyDetails() {
        let output = local.render([.details(summary: "S", blocks: [])])

        #expect(output == "<details>\n<summary>S</summary>\n</details>\n")
    }

    @Test
    func fencesCode() {
        #expect(local.render([.code("let x = 1")]) == "```\nlet x = 1\n```\n")
    }

    @Test
    func usesALongerFenceThanTheBackticksOfTheCode() {
        #expect(local.render([.code("a ``` b")]) == "````\na ``` b\n````\n")
    }
}
