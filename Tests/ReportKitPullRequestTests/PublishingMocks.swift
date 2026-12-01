import Foundation
import GitProviderModel
import GitProviderNetwork
import ReportKitCI
@testable import ReportKitPullRequest

final class NotesMock: NotesMergeRequestRepository, @unchecked Sendable {
    private let lock = NSLock()
    var existing: [MergeRequestNote] = []
    private(set) var created: [String] = []
    private(set) var updated: [(Int, String)] = []
    private(set) var deleted: [Int] = []

    static func note(id: Int, body: String) -> MergeRequestNote {
        let author = Author(
            id: 1, name: "bot", username: "bot", state: "active",
            avatarURL: "", webURL: "", locked: nil
        )
        return MergeRequestNote(
            id: id, body: body, author: author, createdAt: "", updatedAt: "", system: false,
            noteableID: 1, noteableType: "MergeRequest", projectID: 1, resolvable: false,
            confidential: false, welcomeInternal: false, imported: false, importedFrom: "",
            noteableIid: 1
        )
    }

    func create(
        mergeRequestIID: Int,
        requestBody: NotesMergeRequestRequest?
    ) async throws -> MergeRequestNote {
        lock.withLock { created.append(requestBody?.body ?? "") }
        return Self.note(id: 99, body: requestBody?.body ?? "")
    }

    func update(
        mergeRequestIID: Int,
        objectID: Int,
        requestBody: NotesMergeRequestRequest?
    ) async throws -> MergeRequestNote {
        lock.withLock { updated.append((objectID, requestBody?.body ?? "")) }
        return Self.note(id: objectID, body: requestBody?.body ?? "")
    }

    func delete(mergeRequestIID: Int, objectID: Int) async throws {
        lock.withLock { deleted.append(objectID) }
    }

    func list(
        mergeRequestIID: Int,
        queryParameters: QueryParametersNotesMergeRequest?
    ) async throws -> Pagination<MergeRequestNote> {
        Pagination(
            data: existing, xTotal: nil, xTotalPages: nil, xPrevPage: nil,
            xPerPage: nil, xPage: nil, xNextPage: nil
        )
    }

    func get(mergeRequestIID: Int, objectID: Int) async throws -> MergeRequestNote {
        Self.note(id: objectID, body: "")
    }
}

final class DiffCommentsMock: DiffCommentsRepository, @unchecked Sendable {
    private let lock = NSLock()
    var existing: [DiffComment] = []
    var failingLines: Set<Int> = []
    private(set) var created: [DiffCommentRequest] = []
    private(set) var deleted: [Int] = []

    func create(mergeRequestIID: Int, requestBody: DiffCommentRequest) async throws -> DiffComment {
        if failingLines.contains(requestBody.line) {
            throw NSError(domain: "mock", code: 422)
        }
        lock.withLock { created.append(requestBody) }
        return DiffComment(id: 1, body: requestBody.body, path: requestBody.path, line: requestBody.line)
    }

    func list(mergeRequestIID: Int) async throws -> [DiffComment] {
        existing
    }

    func update(mergeRequestIID: Int, objectID: Int, body: String) async throws -> DiffComment {
        DiffComment(id: objectID, body: body, path: "", line: 0)
    }

    func delete(mergeRequestIID: Int, objectID: Int) async throws {
        lock.withLock { deleted.append(objectID) }
    }
}
