@testable import ReportKit

struct SourceLinkerMock: SourceLinker {
    func link(file: String, line: Int) -> String? {
        "https://example.com/\(file)#L\(line)"
    }
}
