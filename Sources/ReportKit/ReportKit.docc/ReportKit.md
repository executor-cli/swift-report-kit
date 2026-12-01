# ``ReportKit``

Describe a report once as data, then render it as a console table, plain text or Markdown.

## Overview

ReportKit depends only on Foundation and builds on macOS and Linux. It knows nothing about CI:
reports for a CI job are in `ReportKitCI`, `ReportKitGitHub`, `ReportKitGitLab` and
`ReportKitPullRequest`.

```swift
.package(url: "https://github.com/executor-cli/swift-report-kit.git", from: "1.0.0")
// then add .product(name: "ReportKit", package: "swift-report-kit") to your target
```

### Describe the content

A report is an array of ``ReportBlock``. A ``ReportCell`` can carry a ``ReportLocation``, which the
Markdown renderer turns into a link when it has a ``SourceLinker``.

```swift
import ReportKit

let blocks: [ReportBlock] = [
    .heading(level: 2, text: "Coverage"),
    .table(ReportTable(
        columns: ["File", "Coverage"],
        rows: [[ReportCell("Foo.swift", location: ReportLocation(file: "Sources/Foo.swift", line: 1)), "95%"]],
        alignments: [.leading, .trailing],
        maxRows: 20
    )),
    .status(.warning, text: "1 file below 80%"),
    .details(summary: "Logs", blocks: [.code("swift test")])
]
```

### Render it

```swift
let console = ReportRendererFactory.make(.console)
print(console.render(blocks), terminator: "")

let markdown = ReportRendererFactory.make(.markdown, isTerminal: false)
try markdown.render(blocks).write(toFile: "report.md", atomically: true, encoding: .utf8)
```

The console renderer uses colors when `isTerminal` is true (standard output by default) and never
when `NO_COLOR` is set.

### Link to source lines

Give the Markdown renderer a ``SourceLinker``. `ReportKitGitHub` and `ReportKitGitLab` provide one
for their CI; any other host only needs to implement ``SourceLinker/link(file:line:)``.

```swift
struct GiteaLinker: SourceLinker {
    let blobURL: String

    func link(file: String, line: Int) -> String? {
        "\(blobURL)/\(file)#L\(line)"
    }
}

let renderer = ReportRendererFactory.make(.markdown, linker: GiteaLinker(blobURL: "https://git.example.com/org/repo/src/commit/abc123"))
```

## Topics

### Content

- ``ReportBlock``
- ``ReportTable``
- ``ReportCell``
- ``ReportLocation``
- ``ReportStatus``
- ``ReportAlignment``

### Rendering

- ``ReportRendererFactory``
- ``ReportRendererKind``
- ``ReportRenderer``
- ``SourceLinker``
