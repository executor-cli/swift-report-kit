import Foundation

/// Standard Markdown: tables with escaped `|`, `<details>`, ✅ ❌ ⚠️ for status, and links to source lines.
struct ReportRendererMarkdown: ReportRenderer {
    let linker: (any SourceLinker)?

    func render(_ blocks: [ReportBlock]) -> String {
        let body = renderBody(blocks)
        return body.isEmpty ? "" : body + "\n"
    }

    private func renderBody(_ blocks: [ReportBlock]) -> String {
        blocks.map(renderBlock).filter { !$0.isEmpty }.joined(separator: "\n\n")
    }

    private func renderBlock(_ block: ReportBlock) -> String {
        switch block {
        case let .heading(level, text):
            "\(String(repeating: "#", count: min(max(level, 1), 6))) \(text)"
        case let .text(text):
            text
        case let .list(items):
            items.map { "- \($0)" }.joined(separator: "\n")
        case let .table(table):
            renderTable(table)
        case let .status(status, text):
            "\(emoji(for: status)) \(text)"
        case let .details(summary, blocks):
            renderDetails(summary: summary, blocks: blocks)
        case let .code(code):
            fenced(code)
        }
    }

    private func renderDetails(summary: String, blocks: [ReportBlock]) -> String {
        let body = renderBody(blocks)
        let head = "<details>\n<summary>\(summary)</summary>"
        guard !body.isEmpty else { return head + "\n</details>" }

        return head + "\n\n" + body + "\n\n</details>"
    }

    private func renderTable(_ table: ReportTable) -> String {
        guard !table.columns.isEmpty else { return "" }

        func row(_ cells: [String]) -> String {
            "| " + cells.joined(separator: " | ") + " |"
        }

        let separators = table.columns.indices.map { separator(for: table.alignment(ofColumn: $0)) }
        var lines = [row(table.columns.map(escape)), row(separators)]
        lines += table.normalizedRows.map { row($0.map(renderCell)) }
        let markdown = lines.joined(separator: "\n")
        return table.hiddenRowCount > 0 ? "\(markdown)\n\n_\(table.moreLine)_" : markdown
    }

    private func renderCell(_ cell: ReportCell) -> String {
        let text = escape(cell.text)
        guard let location = cell.location,
              let url = linker?.link(file: location.file, line: location.line)
        else { return text }

        return "[\(text)](\(url))"
    }

    private func separator(for alignment: ReportAlignment) -> String {
        switch alignment {
        case .leading: "---"
        case .center: ":---:"
        case .trailing: "---:"
        }
    }

    private func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "|", with: "\\|")
            .replacingOccurrences(of: "\n", with: "<br>")
    }

    private func emoji(for status: ReportStatus) -> String {
        switch status {
        case .passed: "\u{2705}"
        case .failed: "\u{274C}"
        case .warning: "\u{26A0}\u{FE0F}"
        }
    }

    /// A fence longer than any run of backticks in the code, so the code cannot close it.
    private func fenced(_ code: String) -> String {
        var longest = 0
        var current = 0
        for character in code {
            current = character == "`" ? current + 1 : 0
            longest = max(longest, current)
        }
        let fence = String(repeating: "`", count: max(3, longest + 1))
        return "\(fence)\n\(code)\n\(fence)"
    }
}
