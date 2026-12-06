import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import TrismegistusKit

@Suite struct HandoffChainTests {
    // c continues b, b continues a; y continues x.
    let links = ["c": "b", "b": "a", "y": "x"]

    @Test func tipsAndOlderParts() {
        let listed: Set<String> = ["a", "b", "c", "x", "y", "z"]
        #expect(HandoffChain.continued(listed: listed, links: links) == ["a", "b", "x"])
        #expect(HandoffChain.tip(of: "a", links: links, listed: listed) == "c")
        #expect(HandoffChain.tip(of: "c", links: links, listed: listed) == "c")
        #expect(HandoffChain.tip(of: "z", links: links, listed: listed) == "z")
        #expect(HandoffChain.older(than: "c", links: links) == ["b", "a"])
        #expect(HandoffChain.older(than: "a", links: links).isEmpty)
        #expect(SessionListing.threads(["z", "c", "b", "y", "a", "x"], id: { $0 }, links: links) == ["z", "c", "y"])
    }

    @Test func brokenLinks() {
        // c was deleted elsewhere: b is the tip and shows; a part deleted elsewhere is still named as older.
        let listed: Set<String> = ["a", "b"]
        #expect(HandoffChain.continued(listed: listed, links: links) == ["a"])
        #expect(HandoffChain.tip(of: "a", links: links, listed: listed) == "b")
        #expect(HandoffChain.older(than: "y", links: links) == ["x"])
        #expect(SessionListing.threads(["y"], id: { $0 }, links: links) == ["y"])
    }

    @Test func depthAndLoopsAreBounded() {
        let long = Dictionary(uniqueKeysWithValues: (1...40).map { ("s\($0)", "s\($0 - 1)") })
        #expect(HandoffChain.older(than: "s40", links: long).count == HandoffChain.maxLinks)
        #expect(HandoffChain.tip(of: "s0", links: long, listed: Set((0...40).map { "s\($0)" })) == "s32") // 32 links up
        let loop = ["a": "b", "b": "a"]
        #expect(HandoffChain.older(than: "a", links: loop) == ["b"])
        #expect(["a", "b"].contains(HandoffChain.tip(of: "a", links: loop, listed: ["a", "b"])))
    }
}

@Suite struct LinksRESTTests {
    func rest(_ respond: @escaping @Sendable (URLRequest) -> (Int, String)) -> (RelayREST, FakeHTTP) {
        let http = FakeHTTP(respond)
        return (RelayREST(baseURL: relayURL, token: fakeToken, http: http), http)
    }

    @Test func aMissingEndpointHasNoLinks() async throws {
        let (old, _) = rest { _ in (404, #"{"error":{"code":"not_found","message":"not found"}}"#) }
        #expect(try await old.links() == [:])
    }

    @Test func continuesSendsItsBody() async throws {
        let (api, http) = rest { _ in (200, #"{"from":null}"#) }
        #expect(try await api.setContinues("a1", from: nil) == nil)
        let bodies = http.requests.current.map { r in r.httpBody.flatMap { try? Wire.decode(JSONValue.self, from: $0) } }
        #expect(http.requests.current.map { "\($0.httpMethod!) \($0.url!.path)" } == ["PUT /api/sessions/a1/continues"])
        #expect(bodies == [.object(["from": .null])])
    }
}

/// Threads (handed-off chains) and thread delete against a fake relay.
@MainActor @Suite(.timeLimit(.minutes(1)))
struct ThreadFlowTests {
    let transport = FakeTransport()
    let clock = TestClock()
    let http: FakeHTTP
    let store: SessionStore

    init() {
        http = FakeHTTP { r in
            switch (r.httpMethod ?? "", r.url?.path ?? "") {
            case ("GET", "/api/sessions"):
                return (200, #"{"data":[{"id":"old","source":"api_server","title":"Homepage","pinned":true},{"id":"older","source":"telegram"},{"id":"other","source":"cli"}]}"#)
            case ("GET", "/api/tags"): return (200, #"{"sessions":{"old":["web"]}}"#)
            case ("GET", "/api/links"): return (200, #"{"continues":{"old":"older"}}"#)
            case ("DELETE", "/api/sessions/old"): return (200, #"{"deleted":true}"#)
            default: return (404, #"{"error":{"code":"not_found","message":"not found"}}"#)
            }
        }
        let clock = clock
        let client = RelayClient(relayURL: relayURL, token: fakeToken, transport: transport, sleep: { try await clock.sleep(for: $0) })
        store = SessionStore(client: client, rest: RelayREST(baseURL: relayURL, token: fakeToken, http: http))
    }

    func requests(after count: Int) -> [String] {
        http.requests.current.dropFirst(count).map { "\($0.httpMethod!) \($0.url!.path)" }
    }

    /// #94: a handed-off chain still shows as one conversation, and the refresh asks for no models or efforts.
    @Test func refreshLoadsLinksAndTheListShowsThreads() async throws {
        try await store.refreshSessions()
        #expect(store.links == ["old": "older"])
        #expect(SessionListing.threads(store.sessionList, id: \.id, links: store.links).map(\.id) == ["old", "other"])
        #expect(store.threadTip(of: "older") == "old" && store.olderParts(of: "old") == ["older"])
        let paths = http.requests.current.compactMap { $0.url?.path }
        #expect(!paths.contains { $0.hasPrefix("/api/models") || $0.hasPrefix("/api/session-models") || $0.hasPrefix("/api/session-efforts") })
    }

    @Test func deleteThreadGoesNewestFirstAndSkipsProtectedParts() async throws {
        try await store.refreshSessions()
        #expect(store.deletableParts(of: "old") == ["old"]) // "older" is a Telegram chat
        let before = http.requests.current.count
        try await store.deleteThread("old")
        #expect(requests(after: before) == ["DELETE /api/sessions/old"])
        #expect(store.links.isEmpty && store.sessionList.map(\.id) == ["older", "other"])
    }
}
