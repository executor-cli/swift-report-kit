import Foundation

/// The text layout shared by the console and the plain renderers.
struct ReportTextLayout {
    let colored: Bool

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
            style(text, .bold) + "\n" + String(repeating: level <= 1 ? "=" : "-", count: text.count)
        case let .text(text):
            text
        case let .list(items):
            items.map { "- \($0)" }.joined(separator: "\n")
        case let .table(table):
            renderTable(table)
        case let .status(status, text):
            "\(symbol(for: status)) \(text)"
        case let .details(summary, blocks):
            renderDetails(summary: summary, blocks: blocks)
        case let .code(code):
            indent(code, by: 4)
        }
    }

    /// Details cannot collapse in a terminal: the summary, then the content indented.
    private func renderDetails(summary: String, blocks: [ReportBlock]) -> String {
        let body = renderBody(blocks)
        guard !body.isEmpty else { return style(summary, .bold) }

        return style(summary, .bold) + "\n" + indent(body, by: 2)
    }

    private func renderTable(_ table: ReportTable) -> String {
        guard !table.columns.isEmpty else { return "" }

        let titles = table.columns.map(flatten)
        let rows = table.normalizedRows.map { $0.map { flatten($0.text) } }
        let widths = titles.indices.map { column in
            ([titles[column]] + rows.map { $0[column] }).reduce(1) { max($0, $1.count) }
        }

        func line(_ cells: [String]) -> String {
            let padded = cells.indices.map { column in
                pad(cells[column], to: widths[column], alignment: table.alignment(ofColumn: column))
            }
            return trimmingTrailingSpaces(padded.joined(separator: "  "))
        }

        var lines = [style(line(titles), .bold)]
        lines.append(widths.map { String(repeating: "-", count: $0) }.joined(separator: "  "))
        lines += rows.map(line)
        if table.hiddenRowCount > 0 {
            lines.append(table.moreLine)
        }
        return lines.joined(separator: "\n")
    }

    private func pad(_ text: String, to width: Int, alignment: ReportAlignment) -> String {
        let missing = max(0, width - text.count)
        switch alignment {
        case .leading:
            return text + spaces(missing)
        case .trailing:
            return spaces(missing) + text
        case .center:
            return spaces(missing / 2) + text + spaces(missing - missing / 2)
        }
    }

    private func spaces(_ count: Int) -> String {
        String(repeating: " ", count: count)
    }

    private func flatten(_ text: String) -> String {
        text.replacingOccurrences(of: "\n", with: " ")
    }

    private func trimmingTrailingSpaces(_ text: String) -> String {
        var result = text
        while result.hasSuffix(" ") {
            result.removeLast()
        }
        return result
    }

    private func indent(_ text: String, by count: Int) -> String {
        let prefix = spaces(count)
        return text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.isEmpty ? "" : prefix + $0 }
            .joined(separator: "\n")
    }

    private func symbol(for status: ReportStatus) -> String {
        switch status {
        case .passed: style("\u{2714}", .green)
        case .failed: style("\u{2716}", .red)
        case .warning: style("\u{26A0}", .yellow)
        }
    }

    private enum Style: String {
        case bold = "1"
        case red = "31"
        case green = "32"
        case yellow = "33"
    }

    private func style(_ text: String, _ style: Style) -> String {
        colored ? "\u{1B}[\(style.rawValue)m\(text)\u{1B}[0m" : text
    }
}
