# CLAUDE.md

Swift package `swift-report-kit` (product `ReportKit`): report content as data, rendered as console,
plain text or Markdown. Swift 5 language mode, macOS 13+ and Linux.

`ReportKit` stays Foundation only and knows nothing about CI. CI code lives in its own products:
`ReportKitCI` (shared, provider-free), `ReportKitGitHub`, `ReportKitGitLab`, and `ReportKitPullRequest`
(the only one that depends on `swift-git-provider-kit`).

## Conventions

- Each service is a public protocol, an internal `*Default` (or a descriptive internal struct) and a public
  `*Factory` enum with `make(...)`. Callers never build the internal type.
- Write `any` before a protocol used as a type. Test doubles are named `*Mock`.
- Tests use Swift Testing and compare the exact expected text.
- Every public declaration has a doc comment (`mise run check_documentation`).
- Lines are at most 110 characters. No AppKit, no macOS-only API: the code must build on Linux.
- Commits follow Conventional Commits. Commit and PR wording stays neutral: the repository is public.

## Commands

```bash
swift test
mise run lint
```

## Adding a renderer

See "Add a renderer" in README.md.
