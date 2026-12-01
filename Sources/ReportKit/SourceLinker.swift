/// Builds the link to a line of a file. Given to the Markdown renderer to link cells that have a
/// ``ReportLocation``.
public protocol SourceLinker: Sendable {
    /// The link to a line of a file.
    /// - Parameters:
    ///   - file: The path of the file, relative to the root of the repository.
    ///   - line: The 1-based line number.
    /// - Returns: `nil` when no link can be built.
    func link(file: String, line: Int) -> String?
}
