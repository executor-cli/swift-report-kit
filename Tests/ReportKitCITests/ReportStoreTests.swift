import Foundation
import ReportKit
import Testing
@testable import ReportKitCI

struct ReportStoreTests {
    @Test
    func loadsNothingBeforeTheFirstSection() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }

        let store = ReportStoreFactory.make(fileURL: folder.file("report.json"))

        #expect(try store.load() == nil)
    }

    @Test
    func keepsTheSectionsOfEveryCommand() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let fileURL = folder.file(".executor/report.json")
        let first = CIReportSection(title: "Build", blocks: [.text("built")])
        let second = CIReportSection(title: "Tests", blocks: [.text("tested")])

        try ReportStoreFactory.make(fileURL: fileURL, title: "CI").append(first, diagnostics: [])
        let other = ReportStoreFactory.make(fileURL: fileURL, title: "Other")
        try other.append(second, diagnostics: [Sample.warning])

        let loaded = try ReportStoreFactory.make(fileURL: fileURL).load()
        let report = try #require(loaded)
        #expect(report.title == "CI")
        #expect(report.sections == [first, second])
        #expect(report.diagnostics == [Sample.warning])
        #expect(report.status == .warning)
    }

    @Test
    func failsTheReportOnAnErrorOrAFailedSection() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = ReportStoreFactory.make(fileURL: folder.file("report.json"))

        try store.append(CIReportSection(title: "Build", blocks: []), diagnostics: [])
        #expect(try store.load()?.status == .passed)

        try store.append(CIReportSection(title: "Tests", status: .failed, blocks: []), diagnostics: [])
        #expect(try store.load()?.status == .failed)
    }

    @Test
    func failsTheReportOnAnErrorDiagnostic() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = ReportStoreFactory.make(fileURL: folder.file("report.json"))

        try store.append(CIReportSection(title: "Build", blocks: []), diagnostics: [Sample.error])

        #expect(try store.load()?.status == .failed)
    }

    @Test
    func forgetsTheReportOnReset() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = ReportStoreFactory.make(fileURL: folder.file("report.json"))
        try store.append(CIReportSection(title: "Build", blocks: []), diagnostics: [])

        try store.reset()
        try store.reset()

        #expect(try store.load() == nil)
    }
}
