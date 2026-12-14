public import Byte
public import Cardinal
public import Delivery
import Delivery_API
import Delivery_Dispatch
import Delivery_HTTP_Client
import Delivery_QStash
import Delivery_Store
public import HTTP
public import HTTP_Client
public import HTTP_Client_Public
import HTTP_Router
public import HTTP_Server
public import HTTP_Server_Hummingbird
public import IETF_RFC_9110
public import ISO_9075_Call_Level_Interface
import SQL
import SQL_Migrations
public import Time
import Upstash
import Upstash_QStash

extension Delivery.Server {
    public struct Served: Swift.Sendable {
        public let accounts: Delivery.Accounts
        public let dispatch: Delivery.Dispatch
        public let health: HTTP.Server.Health
        let publishing: @Sendable (HTTP.Router.Request) async -> HTTP.Router.Response
        let selling: @Sendable (HTTP.Router.Request) async -> HTTP.Router.Response
    }
}

extension Delivery.Server.Served {
    public init<Database: ISO.`9075`.Database>(
        database: Database,
        secret: Swift.String,
        client: HTTP.Client.Public,
        now: @escaping @Sendable () -> Time.Instant,
        make: @escaping @Sendable () throws(Delivery.Refusal) -> Swift.String,
        name: @escaping @Sendable () throws(Delivery.Refusal) -> Delivery.Message.ID
    ) async throws(Delivery.Server.Failure) {
        do throws(SQL.Migrator<Database>.Error) {
            try await Delivery.Store(database).install()
        } catch {
            throw .unserved("the database could not be migrated: \(error)")
        }
        let accounts = Delivery.Accounts(database, now: now, secret: make)
        let admission = Delivery.Admission(database)
        let sender = Delivery.Sender(over: client, signing: Upstash.QStash.Signature.signing(over: admission, now: now))
        self.init(
            accounts: accounts,
            dispatch: Delivery.Dispatch(queue: Delivery.Queue(database, now: now), sender: sender),
            health: HTTP.Server.Health([HTTP.Server.Probe { await database.reachable }]),
            publishing: Upstash.QStash.API.answer(over: admission, messages: { owner in Delivery.Messages(database, owner: owner, now: now, name: name) }, now: now),
            selling: Delivery.Accounts.answer(over: accounts, secret: secret)
        )
    }
}

extension Delivery.Server.Served {
    public static let limit = 1 << 20

    public static func answer(_ served: Self, _ request: IETF.RFC.`9110`.Message.Request<[Byte]>) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
        if let healthy = await served.health.answer(request) { return healthy }
        do throws(HTTP.Router.Error) {
            switch try HTTP.route(Delivery.Server.Route.self, request) {
            case .publishing: return await served.publishing(request)
            case .selling: return await served.selling(request)
            }
        } catch {
            return Self.refused(error)
        }
    }

    static func refused(_ error: HTTP.Router.Error) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
        IETF.RFC.`9110`.Message.Response(
            status: error == .malformed ? .badRequest : .notFound,
            headers: [IETF.RFC.`9110`.Field(name: .cacheControl, value: IETF.RFC.`9110`.Field.Value(unchecked: "no-store"))],
            content: []
        )
    }

    public var responder: HTTP.Server.Responder {
        let served = self
        return HTTP.Server.Responder(
            limit: { _ in Self.limit },
            log: { event in HTTP.Server.Responder.stderr(Self.logged(event)) },
            answer: { request in await Self.answer(served, request) }
        )
    }

    public static func logged(_ event: HTTP.Server.Event) -> HTTP.Server.Event {
        switch event {
        case .answered(let method, let path, let status, let after): .answered(method: method, path: shown(path), status: status, after: after)
        case .cut(let method, let path, let after): .cut(method: method, path: shown(path), after: after)
        case .started, .stopped: event
        }
    }

    static func shown(_ path: Swift.String) -> Swift.String {
        path.hasPrefix("/v2/publish/") ? "/v2/publish/…" : path
    }
}

extension Delivery.Server.Served {
    public func work(limit: Cardinal = 16, every interval: Swift.Duration = .seconds(1), on clock: some Swift.Clock<Swift.Duration>) async {
        while !Swift.Task.isCancelled {
            let full: Swift.Bool
            do throws(Delivery.Refusal) {
                full = Cardinal(Swift.UInt(try await dispatch.pass(limit: limit).count)) >= limit
            } catch {
                full = false
            }
            guard !full else { continue }
            do {
                try await clock.sleep(for: interval)
            } catch {
                return
            }
        }
    }
}
