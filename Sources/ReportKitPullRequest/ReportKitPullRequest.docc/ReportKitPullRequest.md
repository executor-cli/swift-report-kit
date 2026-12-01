# ``ReportKitPullRequest``

Publish a `CIReport` on a GitHub pull request or a GitLab merge request: one summary comment, and
one comment per diagnostic on its line of the diff.

## Overview

```swift
.product(name: "ReportKitPullRequest", package: "swift-report-kit")
```

This is the only library of the package that uses the network. It talks to GitHub and GitLab
through the repositories of `swift-git-provider-kit`, so the same destinations work on both.

| Destination | Repository | Behavior |
| --- | --- | --- |
| ``PullRequestCommentDestination`` | `NotesMergeRequestRepository` | One comment, posted again on every run. |
| ``InlineDiagnosticsDestination`` | `DiffCommentsRepository` | One comment per diagnostic, posted again on every run. |

### Publish on a GitLab merge request

Add `GitProviderNetworkGitlab` from `swift-git-provider-kit` to your target, then build the
repositories from the variables of a merge request pipeline.

```swift
import GitProviderNetwork
import GitProviderNetworkGitlab
import NetworkingMiddle
import ReportKit
import ReportKitCI
import ReportKitGitLab
import ReportKitPullRequest

let environment = ProcessInfo.processInfo.environment
guard let token = environment["REPORT_TOKEN"],
      let baseURL = environment["CI_API_V4_URL"],
      let projectID = environment["CI_PROJECT_ID"].flatMap(Int.init),
      let mergeRequest = environment["CI_MERGE_REQUEST_IID"].flatMap(Int.init)
else { return }

let network = NetworkProviderFactory.create(
    networkService: URLSession.shared,
    modifiers: [GitLabRequestModifierFactory.authentication(accessToken: token)]
)
let notes = NotesMergeRequestRepositoryFactory.make(baseURL: baseURL, projectID: projectID, networkProvider: network)
let comments = DiffCommentsRepositoryFactory.make(baseURL: baseURL, projectID: projectID, networkProvider: network)
let markdown = ReportRendererFactory.make(.markdown, isTerminal: false, linker: GitLabReportFactory.sourceLinker())

let publisher = ReportPublisher(secrets: [token])
await publisher.register(PullRequestCommentDestination(notes: notes, number: mergeRequest, renderer: markdown))
await publisher.register(InlineDiagnosticsDestination(comments: comments, number: mergeRequest))
await publisher.publish(report)
```

```yaml
check:
  stage: test
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
  script:
    - swift run my-tool check
```

`REPORT_TOKEN` is a project access token with the `api` scope, stored as a masked CI/CD variable.

### Publish on a GitHub pull request

Add `GitProviderNetworkGithub` instead and use the `makeGithub` factories.

```swift
import GitProviderNetworkGithub
import ReportKitGitHub

let (owner, repo) = (/* from GITHUB_REPOSITORY "owner/repo" */ "org", "repo")
let notes = NotesMergeRequestRepositoryFactory.makeGithub(
    baseURL: environment["GITHUB_API_URL"] ?? "https://api.github.com",
    owner: owner,
    repo: repo,
    networkProvider: network
)
let comments = DiffCommentsRepositoryFactory.makeGithub(
    baseURL: environment["GITHUB_API_URL"] ?? "https://api.github.com",
    owner: owner,
    repo: repo,
    networkProvider: network
)
let markdown = ReportRendererFactory.make(.markdown, isTerminal: false, linker: GitHubReportFactory.sourceLinker())
```

The network provider authenticates with a bearer token, as in the GitLab example. The pull request
number is in the event payload (`GITHUB_EVENT_PATH`); a workflow can also pass it explicitly:

```yaml
on: pull_request
permissions:
  pull-requests: write
jobs:
  check:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - run: swift run my-tool check --pull-request ${{ github.event.pull_request.number }}
        env:
          REPORT_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

### Replacing the previous run

Every comment starts with a hidden HTML comment: `<!-- executor-report -->` for the summary and
`<!-- executor-report:<fingerprint> -->` for a line comment. A run posts its comments first, then deletes
the comments of the previous runs that carry a marker, so the report is always the latest activity of the
pull request. Comments without a marker, such as the ones people write, are never touched.

### Limits

``InlineDiagnosticsDestination`` creates at most 50 comments per run by default. A diagnostic
without a comment (over the limit, or on a line outside the diff) still appears in the
"Diagnostics" table of the summary comment.

## Topics

### Destinations

- ``PullRequestCommentDestination``
- ``InlineDiagnosticsDestination``
