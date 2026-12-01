# swift-report-kit

Describe a report once as data, render it as a console table, plain text or Markdown.
No dependency besides Foundation; builds on macOS and Linux.

```swift
import Foundation
import ReportKit

let location = ReportLocation(file: "Sources/Foo.swift", line: 12)
let blocks: [ReportBlock] = [
    .heading(level: 2, text: "Coverage"),
    .table(ReportTable(
        columns: ["File", "Coverage", "Status"],
        rows: [
            [ReportCell("Foo.swift", location: location), "95%", "ok"]
        ],
        alignments: [.leading, .trailing, .center],
        maxRows: 20
    )),
    .status(.warning, text: "1 file below 80%")
]

let renderer = ReportRendererFactory.make(.markdown, environment: ProcessInfo.processInfo.environment)
print(renderer.render(blocks))
```

## Installation

```swift
.package(url: "https://github.com/executor-cli/swift-report-kit.git", from: "1.0.0")
// then add .product(name: "ReportKit", package: "swift-report-kit") to your target
```

## Content

`ReportBlock` is a `Codable` enum: `heading`, `text`, `list`, `table`, `status`, `details`, `code`.
A `ReportTable` has column titles, rows, one alignment per column and an optional `maxRows`
(the rows beyond it become a "+N more" line). A `ReportCell` can carry a `ReportLocation`
(file and line).

## Renderers

| Kind | Output |
| --- | --- |
| `.console` | Columns padded to the widest value, colored ✔ ✖ ⚠ symbols, `details` printed in full. |
| `.plain` | The console layout without colors, for files and logs. |
| `.markdown` | Markdown tables (`\|` escaped), `<details>`, ✅ ❌ ⚠️ for status, links to source lines. |

Colors are used when `isTerminal` is true (it checks the standard output by default), and never when
`NO_COLOR` is set.

## Source links

Pass a `SourceLinker` to `ReportRendererFactory.make(.markdown, linker:)` to turn cells that have a
`ReportLocation` into links. Without one, cells stay plain text. ReportKit reads no CI variable:
the CI libraries below build the links for each provider.

## CI libraries

Each library is a separate product, so a tool only links what it uses. Only `ReportKitPullRequest`
depends on `swift-git-provider-kit`.

| Product | Content |
| --- | --- |
| `ReportKit` | Blocks and renderers. Foundation only. |
| `ReportKitCI` | `CIReport`, `ReportStore`, `ReportPublisher`, console and JSON destinations. |
| `ReportKitGitHub` | `GitHubReportFactory`: source links, step summary (`GITHUB_STEP_SUMMARY`). |
| `ReportKitGitLab` | `GitLabReportFactory`: source links, Code Quality report, colors in job logs. |
| `ReportKitPullRequest` | One summary comment and inline diagnostics on a pull or merge request. |

```swift
import ReportKit
import ReportKitCI
import ReportKitGitLab

let renderer = ReportRendererFactory.make(
    .console,
    isTerminal: GitLabReportFactory.showsColors(),
    linker: GitLabReportFactory.sourceLinker()
)
let publisher = ReportPublisher()
await publisher.register(ReportDestinationFactory.console(renderer: renderer))
await publisher.register(GitLabReportFactory.codeQuality()) // gl-code-quality-report.json
```

## Add a renderer

1. Add an internal `struct ReportRendererFoo: ReportRenderer` in `Sources/ReportKit/`. Its `render(_:)`
   must handle every `ReportBlock` case: the compiler fails on a missing one.
2. Add a case to `ReportRendererKind`.
3. Create it in `ReportRendererFactory.make`.
4. Test it with the exact expected text: padding, escaping, `maxRows`, nested `details`, links.

## Development

```bash
mise run test   # swift test
mise run lint   # format + code + documentation lint
```
