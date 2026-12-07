import Foundation

/// Threads on top of the store's links: chains handed off before #94 still show and delete as one conversation.
extension SessionStore {
    /// The newest part of the thread `id` is in (itself when it isn't continued).
    public func threadTip(of id: String) -> String {
        links.isEmpty ? id : HandoffChain.tip(of: id, links: links, listed: Set(sessionList.map(\.id)))
    }

    /// The parts `id` continues, newest first.
    public func olderParts(of id: String) -> [String] {
        HandoffChain.older(than: id, links: links)
    }

    /// The parts a delete of the thread ending at `id` removes, newest first: `id` and the older ones whose source the
    /// relay lets the Mac delete. Unlisted parts are tried (gone or protected, they are skipped).
    public func deletableParts(of id: String) -> [String] {
        [id] + olderParts(of: id).filter { part in
            sessionList.first { $0.id == part }.map { SessionCapabilities($0).canDelete } ?? true
        }
    }

    /// Deletes the thread from the newest part to the oldest (the relay drops a deleted session's links on both
    /// sides). Older parts that are already gone or protected are skipped; any other refusal stops it and is thrown.
    public func deleteThread(_ id: String) async throws {
        for part in deletableParts(of: id) {
            do {
                try await deleteSession(part)
            } catch let error as RelayAPIError where part != id && (error.status == 404 || error.code == .readOnly) {
                continue
            }
        }
    }
}

