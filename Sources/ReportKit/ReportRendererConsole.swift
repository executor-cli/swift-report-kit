/// Padded columns and colored ✔ ✖ ⚠ symbols (no emoji: they are two columns wide in a terminal).
struct ReportRendererConsole: ReportRenderer {
    let colored: Bool

    func render(_ blocks: [ReportBlock]) -> String {
        ReportTextLayout(colored: colored).render(blocks)
    }
}
