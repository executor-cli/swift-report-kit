import Foundation

/// Draws ``ReportBlock``s as text.
public protocol ReportRenderer: Sendable {
    /// Renders the blocks, separated by an empty line. The text ends with a newline unless there is no block.
    func render(_ blocks: [ReportBlock]) -> String
}

/// The available renderers.
public enum ReportRendererKind: Sendable, Equatable {
    /// Padded columns and colored ✔ ✖ ⚠ symbols when the output supports colors.
    case console
    /// The console layout without colors, for files and logs.
    case plain
    /// Markdown, with links to source lines when a ``SourceLinker`` is given.
    case markdown
}

/// Creates the renderer of a kind.
public enum ReportRendererFactory {
    /// - Parameters:
    ///   - kind: The renderer to create.
    ///   - environment: The environment variables, read for `NO_COLOR`.
    ///   - isTerminal: Whether the output supports colors. Colors are never used with `NO_COLOR`.
    ///   - linker: Builds the links of cells that have a location, for Markdown. No link when `nil`.
    public static func make(
        _ kind: ReportRendererKind,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        isTerminal: Bool = isatty(STDOUT_FILENO) != 0,
        linker: (any SourceLinker)? = nil
    ) -> any ReportRenderer {
        switch kind {
        case .console:
            ReportRendererConsole(colored: isColored(environment: environment, isTerminal: isTerminal))
        case .plain:
            ReportRendererPlain()
        case .markdown:
            ReportRendererMarkdown(linker: linker)
        }
    }

    static func isColored(environment: [String: String], isTerminal: Bool) -> Bool {
        isTerminal && environment["NO_COLOR"] == nil
    }
}
