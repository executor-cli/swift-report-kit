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
    /// Markdown for GitHub and GitLab, with links to source lines when the CI environment allows it.
    case markdown
}

/// Creates the renderer of a kind.
public enum ReportRendererFactory {
    /// - Parameters:
    ///   - kind: The renderer to create.
    ///   - environment: The environment variables, read for colors and source links.
    ///   - isTerminal: Whether the output is a terminal. Colors need a terminal or `GITLAB_CI=true`
    ///     (GitLab job logs show colors without a terminal), and are never used with `NO_COLOR`.
    public static func make(
        _ kind: ReportRendererKind,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        isTerminal: Bool = isatty(STDOUT_FILENO) != 0
    ) -> any ReportRenderer {
        switch kind {
        case .console:
            return ReportRendererConsole(colored: isColored(environment: environment, isTerminal: isTerminal))
        case .plain:
            return ReportRendererPlain()
        case .markdown:
            return ReportRendererMarkdown(linker: SourceLinkerFactory.make(environment: environment))
        }
    }

    static func isColored(environment: [String: String], isTerminal: Bool) -> Bool {
        (isTerminal || environment["GITLAB_CI"] == "true") && environment["NO_COLOR"] == nil
    }
}
