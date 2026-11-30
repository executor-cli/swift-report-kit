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

Colors are used when the output is a terminal or `GITLAB_CI=true`, and never when `NO_COLOR` is set.

## Source links

`SourceLinkerFactory.make(environment:)` builds `…/blob/<sha>/<path>#L<line>` links from
`GITHUB_SERVER_URL`, `GITHUB_REPOSITORY` and `GITHUB_SHA` (GitHub), or
`…/-/blob/<sha>/<path>#L<line>` from `CI_PROJECT_URL` and `CI_COMMIT_SHA` (GitLab).
Locally there is no link. File paths must be relative to the root of the repository.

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
