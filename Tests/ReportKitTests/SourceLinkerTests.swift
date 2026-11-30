import Testing
@testable import ReportKit

struct SourceLinkerTests {
    private let gitHubEnvironment = [
        "GITHUB_SERVER_URL": "https://github.com",
        "GITHUB_REPOSITORY": "org/repo",
        "GITHUB_SHA": "abc123"
    ]
    private let gitLabEnvironment = [
        "CI_PROJECT_URL": "https://gitlab.com/group/project",
        "CI_COMMIT_SHA": "def456"
    ]

    @Test
    func buildsGitHubLinks() {
        let linker = SourceLinkerFactory.make(environment: gitHubEnvironment)

        #expect(
            linker.link(file: "Sources/Foo.swift", line: 12)
                == "https://github.com/org/repo/blob/abc123/Sources/Foo.swift#L12"
        )
    }

    @Test
    func buildsGitHubEnterpriseLinks() {
        var environment = gitHubEnvironment
        environment["GITHUB_SERVER_URL"] = "https://github.example.com/"
        let linker = SourceLinkerFactory.make(environment: environment)

        #expect(
            linker.link(file: "A.swift", line: 1)
                == "https://github.example.com/org/repo/blob/abc123/A.swift#L1"
        )
    }

    @Test
    func buildsGitLabLinks() {
        let linker = SourceLinkerFactory.make(environment: gitLabEnvironment)

        #expect(
            linker.link(file: "Sources/Foo.swift", line: 12)
                == "https://gitlab.com/group/project/-/blob/def456/Sources/Foo.swift#L12"
        )
    }

    @Test
    func buildsNoLinkLocally() {
        let linker = SourceLinkerFactory.make(environment: [:])

        #expect(linker.link(file: "Sources/Foo.swift", line: 12) == nil)
    }

    @Test
    func buildsNoLinkWhenAVariableIsMissingOrEmpty() {
        var gitHub = gitHubEnvironment
        gitHub["GITHUB_SHA"] = nil
        var gitLab = gitLabEnvironment
        gitLab["CI_COMMIT_SHA"] = ""

        #expect(SourceLinkerFactory.make(environment: gitHub).link(file: "A.swift", line: 1) == nil)
        #expect(SourceLinkerFactory.make(environment: gitLab).link(file: "A.swift", line: 1) == nil)
    }

    @Test
    func prefersGitHubWhenBothAreSet() {
        let both = gitHubEnvironment.merging(gitLabEnvironment) { $1 }
        let linker = SourceLinkerFactory.make(environment: both)

        #expect(linker.link(file: "A.swift", line: 1)?.hasPrefix("https://github.com/") == true)
    }

    @Test
    func makesThePathRelativeToTheRepositoryRoot() {
        let linker = SourceLinkerFactory.make(environment: gitHubEnvironment)

        let expected = "https://github.com/org/repo/blob/abc123/A.swift#L1"
        #expect(linker.link(file: "./A.swift", line: 1) == expected)
        #expect(linker.link(file: "/A.swift", line: 1) == expected)
    }

    @Test
    func keepsHiddenFolders() {
        let linker = SourceLinkerFactory.make(environment: gitHubEnvironment)

        #expect(
            linker.link(file: ".github/ci.yml", line: 3)
                == "https://github.com/org/repo/blob/abc123/.github/ci.yml#L3"
        )
    }

    @Test
    func encodesSpacesInThePath() {
        let linker = SourceLinkerFactory.make(environment: gitHubEnvironment)

        #expect(
            linker.link(file: "Sources/My File.swift", line: 1)
                == "https://github.com/org/repo/blob/abc123/Sources/My%20File.swift#L1"
        )
    }
}
