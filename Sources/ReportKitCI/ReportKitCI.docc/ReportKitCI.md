# ``ReportKitCI``

Build the report of a CI job across several commands and publish it to any destination.

## Overview

ReportKitCI works on any CI and reads no provider variable. The provider libraries add their own
destinations and source links: `ReportKitGitHub`, `ReportKitGitLab` and `ReportKitPullRequest`.

```swift
.product(name: "ReportKitCI", package: "swift-report-kit")
```

### Collect the report of a job

Each command of the job adds a ``CIReportSection`` and its ``ReportDiagnostic``s to a
``ReportStore``. The store keeps the ``CIReport`` in a JSON file and updates its status.

```swift
import ReportKit
import ReportKitCI

let store = ReportStoreFactory.make(fileURL: URL(fileURLWithPath: ".executor/report.json"), title: "CI")

try store.append(
    CIReportSection(title: "Lint", status: .warning, blocks: [.text("2 warnings")]),
    diagnostics: [
        ReportDiagnostic(
            severity: .warning,
            message: "Line too long",
            location: ReportLocation(file: "Sources/App/main.swift", line: 12)
        )
    ]
)
```

Call ``ReportStore/reset()`` at the start of the job so a retried job does not keep the previous run.

### Publish it

A ``ReportPublisher`` sends the report to every registered ``ReportDestination``. A destination that
fails prints a warning, with the secrets hidden, and the others still run.

```swift
let publisher = ReportPublisher(secrets: [token])
await publisher.register(ReportDestinationFactory.console())
await publisher.register(ReportDestinationFactory.json(fileURL: URL(fileURLWithPath: "report.json")))

if let report = try store.load() {
    await publisher.publish(report)
}
```

### Write a destination

```swift
struct SlackDestination: ReportDestination {
    let name = "slack"
    let webhook: URL

    func publish(_ report: CIReport) async throws {
        let text = ReportRendererFactory.make(.plain, isTerminal: false).render(report.blocks)
        var request = URLRequest(url: webhook)
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(["text": text])
        _ = try await URLSession.shared.data(for: request)
    }
}
```

Throw ``ReportDestinationError/unavailable(_:)`` when the environment lacks what the destination needs.

## Topics

### Report

- ``CIReport``
- ``CIReportSection``
- ``ReportDiagnostic``
- ``ReportDiagnosticSeverity``

### Storing

- ``ReportStore``
- ``ReportStoreFactory``

### Publishing

- ``ReportPublisher``
- ``ReportPublishResult``
- ``ReportDestination``
- ``ReportDestinationFactory``
- ``ReportDestinationError``
