import Foundation

/// The outcome shown by a ``ReportBlock/status(_:text:)`` block.
public enum ReportStatus: String, Codable, Sendable, Equatable {
    /// Everything went well.
    case passed
    /// Something failed.
    case failed
    /// Something needs attention but did not fail.
    case warning
}

/// How the text of a table column is aligned.
public enum ReportAlignment: String, Codable, Sendable, Equatable {
    /// Text starts at the left edge of the column.
    case leading
    /// Text is centered in the column.
    case center
    /// Text ends at the right edge of the column.
    case trailing
}

/// A line in a source file, linked to by the Markdown renderer when it has a ``SourceLinker``.
public struct ReportLocation: Codable, Sendable, Equatable {
    /// The path of the file, relative to the root of the repository.
    public var file: String
    /// The 1-based line number.
    public var line: Int

    /// Creates a location.
    public init(file: String, line: Int) {
        self.file = file
        self.line = line
    }
}

/// One cell of a ``ReportTable``.
public struct ReportCell: Codable, Sendable, Equatable, ExpressibleByStringLiteral {
    /// The text of the cell.
    public var text: String
    /// The source line the cell points to, if any.
    public var location: ReportLocation?

    /// Creates a cell, optionally pointing to a source line.
    public init(_ text: String, location: ReportLocation? = nil) {
        self.text = text
        self.location = location
    }

    /// Creates a cell without location from a string literal.
    public init(stringLiteral value: String) {
        self.init(value)
    }
}

/// A table described as data: renderers decide how to draw it.
public struct ReportTable: Codable, Sendable, Equatable {
    /// The column titles.
    public var columns: [String]
    /// The rows. A short row is completed with empty cells, extra cells are ignored.
    public var rows: [[ReportCell]]
    /// The alignment of each column. A missing entry means ``ReportAlignment/leading``.
    public var alignments: [ReportAlignment]
    /// The number of rows shown. The other rows are replaced by a "+N more" line.
    public var maxRows: Int?

    /// Creates a table.
    public init(
        columns: [String],
        rows: [[ReportCell]],
        alignments: [ReportAlignment] = [],
        maxRows: Int? = nil
    ) {
        self.columns = columns
        self.rows = rows
        self.alignments = alignments
        self.maxRows = maxRows
    }
}

/// A piece of content, described once and drawn by any ``ReportRenderer``.
public enum ReportBlock: Codable, Sendable, Equatable {
    /// A title. `level` goes from 1 (biggest) to 6.
    case heading(level: Int, text: String)
    /// A paragraph.
    case text(String)
    /// A bullet list.
    case list([String])
    /// A table.
    case table(ReportTable)
    /// A line starting with a passed, failed or warning symbol.
    case status(ReportStatus, text: String)
    /// A collapsible section. Renderers that cannot collapse print it in full.
    case details(summary: String, blocks: [ReportBlock])
    /// A block of code or raw output.
    case code(String)
}

extension ReportTable {
    var visibleRows: [[ReportCell]] {
        guard let maxRows else { return rows }

        return Array(rows.prefix(max(0, maxRows)))
    }

    var hiddenRowCount: Int {
        rows.count - visibleRows.count
    }

    var moreLine: String {
        "+\(hiddenRowCount) more"
    }

    func alignment(ofColumn index: Int) -> ReportAlignment {
        alignments.indices.contains(index) ? alignments[index] : .leading
    }

    /// The visible rows with exactly one cell per column.
    var normalizedRows: [[ReportCell]] {
        visibleRows.map { row in
            columns.indices.map { row.indices.contains($0) ? row[$0] : ReportCell("") }
        }
    }
}
