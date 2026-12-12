public import Delivery
import Delivery_SQL
import Delivery_Schema
public import ISO_9075_Call_Level_Interface
public import SQL
import SQL_Macros
public import SQL_Migrations
public import Time

extension Delivery {
    public struct Store<Database: ISO.`9075`.Database>: Sendable {
        public let database: Database

        public init(_ database: Database) {
            self.database = database
        }
    }
}

extension Delivery.Store {
    public typealias Connection = ISO.`9075`.Connection & ~Copyable & ~Escapable

    public func install() async throws(SQL.Migrator<Database>.Error) {
        try await Delivery_Schema.migrator(for: Database.self).migrate(database)
    }

    public func write<Value: Sendable>(
        _ body: @Sendable (borrowing Database.Connection) throws(ISO.`9075`.Error) -> Decided<Value>
    ) async throws(Delivery.Refusal) -> Value {
        let decided = try await database.write(as: Delivery.Refusal.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Decided<Value> in
            try body(connection)
        }
        switch decided {
        case .answered(let value): return value
        case .refused(let refusal): throw refusal
        }
    }
}

extension Delivery.Store {
    public static var hold: Swift.Int { 60 }

    static func seconds(_ moment: Time.Instant) -> Swift.Int { Swift.Int(moment.seconds) }

    static func detail(
        of id: Delivery.Message.ID,
        for owner: Delivery.Owner,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Delivery.Message.Detail? {
        guard let record = try Delivery.Message.Record.of(id).fetch.one(connection), record.owner == owner.name else { return nil }
        let attempts = try Delivery.Attempt.Record.of(id).fetch.all(connection).map(Delivery.Attempt.init)
        return Delivery.Message.Detail(message: Delivery.Message(record), attempts: attempts)
    }

    public static func publish(
        _ draft: Delivery.Message.Draft,
        as id: Delivery.Message.ID,
        for owner: Delivery.Owner,
        at moment: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Message> {
        guard draft.limit >= 1 else { return .refused(.unreadable("a message has at least one attempt")) }
        guard try Delivery.Message.Record.of(id).fetch.one(connection) == nil else { return .refused(.unavailable) }
        guard try !exhausted(owner, at: moment, on: connection) else { return .refused(.exhausted) }
        let message = Delivery.Message(
            id: id,
            destination: draft.destination,
            method: draft.method,
            headers: draft.headers,
            body: draft.body,
            due: Swift.max(draft.due ?? moment, moment),
            limit: draft.limit,
            accepted: moment,
            cancelled: nil
        )
        try Delivery.Message.Record.insertion(Delivery.Message.Record(message, of: owner)).execute(connection)
        return .answered(message)
    }

    public static func message(
        _ id: Delivery.Message.ID,
        for owner: Delivery.Owner,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Message.Detail> {
        guard let detail = try detail(of: id, for: owner, on: connection) else { return .refused(.notFound) }
        return .answered(detail)
    }

    public static func cancel(
        _ id: Delivery.Message.ID,
        for owner: Delivery.Owner,
        at moment: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Message.Detail> {
        guard let detail = try detail(of: id, for: owner, on: connection) else { return .refused(.notFound) }
        guard case .waiting = detail.standing else { return .refused(.settled) }
        try Delivery.Message.Record.cancelling(id, at: seconds(moment)).execute(connection)
        guard let cancelled = try self.detail(of: id, for: owner, on: connection) else { return .refused(.notFound) }
        return .answered(cancelled)
    }

    public static func failed(
        for owner: Delivery.Owner,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> [Delivery.Message.Detail] {
        let attempts = try Delivery.Attempt.Record.failed(of: owner).fetch.all(connection).map(Delivery.Attempt.init)
        return try Delivery.Message.Record.failed(of: owner).fetch.all(connection)
            .map { record in
                let message = Delivery.Message(record)
                return Delivery.Message.Detail(message: message, attempts: attempts.filter { $0.message == message.id })
            }
            .sorted { ($0.attempts.last?.at.seconds ?? 0, $0.message.id.text) > ($1.attempts.last?.at.seconds ?? 0, $1.message.id.text) }
    }

    public static func resend(
        _ id: Delivery.Message.ID,
        as copy: Delivery.Message.ID,
        for owner: Delivery.Owner,
        at moment: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Message> {
        guard let detail = try detail(of: id, for: owner, on: connection) else { return .refused(.notFound) }
        guard case .failed = detail.standing else { return .refused(.settled) }
        let draft = Delivery.Message.Draft(
            destination: detail.message.destination,
            method: detail.message.method,
            headers: detail.message.headers,
            body: detail.message.body,
            due: nil,
            limit: detail.message.limit
        )
        return try publish(draft, as: copy, for: owner, at: moment, on: connection)
    }

    public static func lease(
        limit: Swift.Int,
        at moment: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> [Delivery.Message.Leased] {
        let now = seconds(moment)
        let due = try Delivery.Message.Record.due(at: now, limit: Swift.max(limit, 0)).fetch.all(connection)
        let attempts = try Delivery.Attempt.Record.due(at: now).fetch.all(connection)
        var leased: [Delivery.Message.Leased] = []
        for record in due {
            try Delivery.Message.Record.leasing(record.id, until: now + hold).execute(connection)
            let made = attempts.count { $0.message == record.id }
            leased.append(Delivery.Message.Leased(message: Delivery.Message(record), owner: Delivery.Owner(record.owner), number: made + 1))
        }
        return leased
    }

    public static func record(
        _ outcome: Delivery.Attempt.Outcome,
        of id: Delivery.Message.ID,
        number: Swift.Int,
        backoff: Delivery.Backoff,
        at moment: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Attempt> {
        guard let record = try Delivery.Message.Record.of(id).fetch.one(connection) else { return .refused(.notFound) }
        let made = try Delivery.Attempt.Record.of(id).fetch.all(connection)
        guard number == made.count + 1, !made.contains(where: { $0.next == nil }) else {
            return .refused(.unreadable("attempt \(number) is not the next attempt of this message"))
        }
        let now = seconds(moment)
        let next: Time.Instant? =
            outcome.delivered || number >= record.attempts
            ? nil
            : Time.Instant(secondsSinceUnixEpoch: Swift.Int64(now + Delivery.Backoff.delay(after: number, in: backoff)))
        let attempt = Delivery.Attempt(message: id, number: number, at: moment, outcome: outcome, next: next)
        try Delivery.Attempt.Record.insertion(Delivery.Attempt.Record(attempt)).execute(connection)
        try Delivery.Message.Record.leasing(record.id, until: 0).execute(connection)
        return .answered(attempt)
    }
}
