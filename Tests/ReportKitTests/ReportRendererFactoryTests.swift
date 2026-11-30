import Testing
@testable import ReportKit

struct ReportRendererFactoryTests {
    private let colored = "\u{1B}[32m\u{2714}\u{1B}[0m ok\n"
    private let uncolored = "\u{2714} ok\n"
    private let blocks: [ReportBlock] = [.status(.passed, text: "ok")]
    private let gitLab = ["GITLAB_CI": "true"]

    @Test
    func colorsOnATerminal() {
        #expect(ReportRendererFactory.isColored(environment: [:], isTerminal: true))
    }

    @Test
    func doesNotColorWithoutATerminal() {
        #expect(!ReportRendererFactory.isColored(environment: [:], isTerminal: false))
    }

    @Test
    func colorsOnGitLabCIWithoutATerminal() {
        #expect(ReportRendererFactory.isColored(environment: gitLab, isTerminal: false))
        #expect(!ReportRendererFactory.isColored(environment: ["GITLAB_CI": "false"], isTerminal: false))
    }

    @Test
    func neverColorsWithNoColor() {
        #expect(!ReportRendererFactory.isColored(environment: ["NO_COLOR": "1"], isTerminal: true))
        #expect(!ReportRendererFactory.isColored(
            environment: ["GITLAB_CI": "true", "NO_COLOR": "1"],
            isTerminal: false
        ))
    }

    @Test
    func consoleRendererFollowsTheColorRule() {
        let onTerminal = ReportRendererFactory.make(.console, environment: [:], isTerminal: true)
        let inFile = ReportRendererFactory.make(.console, environment: [:], isTerminal: false)
        let onGitLab = ReportRendererFactory.make(.console, environment: gitLab, isTerminal: false)
        let noColor = ReportRendererFactory.make(.console, environment: ["NO_COLOR": "1"], isTerminal: true)

        #expect(onTerminal.render(blocks) == colored)
        #expect(inFile.render(blocks) == uncolored)
        #expect(onGitLab.render(blocks) == colored)
        #expect(noColor.render(blocks) == uncolored)
    }

    @Test
    func createsTheRendererOfEachKind() {
        func make(_ kind: ReportRendererKind) -> any ReportRenderer {
            ReportRendererFactory.make(kind, environment: [:], isTerminal: false)
        }

        #expect(make(.console) is ReportRendererConsole)
        #expect(make(.plain) is ReportRendererPlain)
        #expect(make(.markdown) is ReportRendererMarkdown)
    }
}
