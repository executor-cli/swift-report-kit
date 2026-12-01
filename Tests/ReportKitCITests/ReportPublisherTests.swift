import ReportKit
import Testing
@testable import ReportKitCI

struct ReportPublisherTests {
    @Test
    func publishesToEveryDestination() async {
        let first = ReportDestinationMock(name: "first")
        let second = ReportDestinationMock(name: "second")
        let publisher = ReportPublisher(warn: { _ in })
        await publisher.register(first)
        await publisher.register(second)

        let results = await publisher.publish(Sample.report)

        #expect(results == [
            ReportPublishResult(destination: "first", failure: nil),
            ReportPublishResult(destination: "second", failure: nil)
        ])
        #expect(first.published == [Sample.report])
        #expect(second.published == [Sample.report])
    }

    @Test
    func warnsAndKeepsGoingWhenADestinationFails() async {
        let warnings = LinesMock()
        let failure = FailureMock(description: "401 Unauthorized")
        let failing = ReportDestinationMock(name: "gitlab", error: failure)
        let working = ReportDestinationMock(name: "console")
        let publisher = ReportPublisher(warn: { warnings.add($0) })
        await publisher.register(failing)
        await publisher.register(working)

        let results = await publisher.publish(Sample.report)

        #expect(results == [
            ReportPublishResult(destination: "gitlab", failure: "401 Unauthorized"),
            ReportPublishResult(destination: "console", failure: nil)
        ])
        #expect(warnings.lines == ["warning: report destination gitlab failed: 401 Unauthorized"])
        #expect(working.published == [Sample.report])
    }

    @Test
    func neverPrintsTheTokens() async {
        let warnings = LinesMock()
        let failing = ReportDestinationMock(
            name: "github",
            error: FailureMock(description: "request to https://x?token=s3cret failed with s3cret")
        )
        let publisher = ReportPublisher(secrets: ["s3cret", ""], warn: { warnings.add($0) })
        await publisher.register(failing)

        let results = await publisher.publish(Sample.report)

        #expect(results.first?.failure == "request to https://x?token=*** failed with ***")
        #expect(warnings.lines.allSatisfy { !$0.contains("s3cret") })
    }

    @Test
    func publishesNothingWithoutDestinations() async {
        let publisher = ReportPublisher(warn: { _ in })

        #expect(await publisher.publish(Sample.report).isEmpty)
    }
}
