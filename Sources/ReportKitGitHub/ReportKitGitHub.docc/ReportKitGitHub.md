# ``ReportKitGitHub``

Publish a `CIReport` on GitHub Actions: the step summary and links to source lines.

## Overview

```swift
.product(name: "ReportKitGitHub", package: "swift-report-kit")
```

``GitHubReportFactory`` reads the variables GitHub Actions sets for every step:

| Variable | Used by |
| --- | --- |
| `GITHUB_SERVER_URL`, `GITHUB_REPOSITORY`, `GITHUB_SHA` | ``GitHubReportFactory/sourceLinker(environment:)`` |
| `GITHUB_STEP_SUMMARY` | ``GitHubReportFactory/stepSummary(environment:)`` |

### Publish the report

The step summary is the Markdown page shown on the run, GitHub's equivalent of the GitLab Code
Quality widget. Diagnostics with a location link to their line in the commit.

```swift
import ReportKit
import ReportKitCI
import ReportKitGitHub

let renderer = ReportRendererFactory.make(.console, linker: GitHubReportFactory.sourceLinker())
let publisher = ReportPublisher()
await publisher.register(ReportDestinationFactory.console(renderer: renderer))
await publisher.register(GitHubReportFactory.stepSummary())
await publisher.publish(report)
```

Outside GitHub Actions the step summary fails with `ReportDestinationError.unavailable`, which the
publisher reports as a warning: the same code runs locally.

### Integrate in a workflow

```yaml
jobs:
  check:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - run: swift run my-tool check
```

No extra configuration is needed: `GITHUB_STEP_SUMMARY` is set for every step. To comment on the
pull request as well, see `ReportKitPullRequest`.

## Topics

### Creating

- ``GitHubReportFactory``
