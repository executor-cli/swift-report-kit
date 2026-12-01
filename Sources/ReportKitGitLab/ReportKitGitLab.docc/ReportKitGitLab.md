# ``ReportKitGitLab``

Publish a `CIReport` on GitLab CI: the Code Quality report, colors in job logs and links to source
lines.

## Overview

```swift
.product(name: "ReportKitGitLab", package: "swift-report-kit")
```

``GitLabReportFactory`` reads the variables GitLab sets for every job:

| Variable | Used by |
| --- | --- |
| `CI_PROJECT_URL`, `CI_COMMIT_SHA` | ``GitLabReportFactory/sourceLinker(environment:)`` |
| `GITLAB_CI` | ``GitLabReportFactory/showsColors(environment:isTerminal:)`` |

### Publish the report

The Code Quality report is GitLab's equivalent of the GitHub step summary: the merge request shows
its issues in a widget and in the diff. It is a JSON array of ``CodeClimateIssue`` (the Code Climate
format), one per diagnostic that has a location.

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
await publisher.register(GitLabReportFactory.codeQuality())
await publisher.publish(report)
```

``GitLabReportFactory/codeQuality(fileURL:)`` writes ``GitLabReportFactory/codeQualityFileName``
(`gl-code-quality-report.json`, the name of GitLab's Code Quality template and of `assay`) in the
working directory. Run the tool from the repository root so the paths of the issues match the
repository.

An error becomes a `MAJOR` issue and a warning a `MINOR` one: GitLab expects the severity uppercased. The fingerprint of a diagnostic does
not change between runs, so GitLab shows which issues are new in the merge request.

### Build issues yourself

``CodeClimateIssue`` is `Codable`, to write issues that do not come from a `ReportDiagnostic` or to
read a report written by another tool.

```swift
let issue = CodeClimateIssue(
    checkName: "line_length",
    description: "Line should be 110 characters or less",
    engineName: "swiftlint",
    fingerprint: diagnostic.fingerprint,
    severity: "MINOR",
    location: CodeClimateLocation(lines: CodeClimateLines(begin: 12), path: "Sources/App/main.swift")
)
```

### Integrate in .gitlab-ci.yml

Declare the file as a Code Quality report. `when: always` keeps it when the job fails, which is when
it matters.

```yaml
check:
  stage: test
  script:
    - swift run my-tool check
  artifacts:
    when: always
    reports:
      codequality: gl-code-quality-report.json
```

When several jobs of a pipeline publish a report, give each one its own file, for example
`codeQuality(fileURL: URL(fileURLWithPath: "lint.gl-code-quality-report.json"))`: GitLab merges
every `codequality` artifact of the pipeline.

To comment on the merge request as well, see `ReportKitPullRequest`.

## Topics

### Creating

- ``GitLabReportFactory``

### Code Climate format

- ``CodeClimateIssue``
- ``CodeClimateLocation``
- ``CodeClimateLines``
