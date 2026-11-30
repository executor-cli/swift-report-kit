/// The console layout without colors, for files and logs.
struct ReportRendererPlain: ReportRenderer {
    func render(_ blocks: [ReportBlock]) -> String {
        ReportTextLayout(colored: false).render(blocks)
    }
}
