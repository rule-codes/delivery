import Byte
import Cardinal
public import Delivery
import IETF_RFC_3986
import IETF_RFC_4648
public import SQL
import SQL_Macros
import Time

extension Delivery.Message {
    @Table("messages")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let id: Swift.String
        public let owner: Swift.String
        public let destination: Swift.String
        public let method: Swift.String
        public let headers: Swift.String
        public let body: Swift.String
        public let due: Swift.Int
        public let attempts: Swift.Int
        public let accepted: Swift.Int
        public let cancelled: Swift.Int?
        public let lease: Swift.Int

        package init(_ message: Delivery.Message, of owner: Delivery.Owner) {
            id = message.id.text
            self.owner = owner.name
            destination = message.destination.uri.value
            method = message.method.rawValue
            headers = message.headers.map { "\($0.name): \($0.value)" }.joined(separator: "\n")
            body = Swift.String.base64(message.body)
            due = Swift.Int(message.due.seconds)
            attempts = Swift.Int(clamping: message.limit)
            accepted = Swift.Int(message.accepted.seconds)
            cancelled = message.cancelled.map { Swift.Int($0.seconds) }
            lease = 0
        }
    }
}

extension Delivery.Message {
    package init(_ record: Record) {
        self.init(
            id: .init(record.id),
            destination: .init(kept: record.destination),
            method: Delivery.Method(rawValue: record.method) ?? .post,
            headers: record.headers.split(separator: "\n").map { line in
                let parts = line.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
                let value = parts.count > 1 ? parts[1].drop { $0 == " " } : ""
                return Delivery.Header(name: Swift.String(parts[0]), value: Swift.String(value))
            },
            body: [Byte](base64Encoded: record.body) ?? [],
            due: .init(secondsSinceUnixEpoch: Swift.Int64(record.due)),
            limit: Cardinal(Swift.UInt(clamping: record.attempts)),
            accepted: .init(secondsSinceUnixEpoch: Swift.Int64(record.accepted)),
            cancelled: record.cancelled.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) }
        )
    }
}

extension Delivery.Message.Record {
    package static func of(_ id: Delivery.Message.ID) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id.text) }
    }

    package static func due(at now: Swift.Int, limit: Swift.Int) -> SQL.SelectOf<Self> {
        Self.where { message in
            message.cancelled.is(nil) && message.lease <= now
                && !Delivery.Attempt.Record.where { $0.message.eq(message.id) && $0.next.is(nil) }.exists()
                && (Delivery.Attempt.Record.where { $0.message.eq(message.id) }.select { $0.next.max() } ?? message.due) <= now
        }
        .order { ($0.due, $0.id) }
        .limit(limit)
    }

    package static func failed(of owner: Delivery.Owner) -> SQL.Where<Self> {
        Self.where { message in
            message.owner.eq(owner.name)
                && Delivery.Attempt.Record.where { $0.message.eq(message.id) && $0.next.is(nil) && ($0.status.is(nil) || $0.status < Swift.Int?.some(200) || $0.status >= Swift.Int?.some(300)) }
                    .exists()
        }
    }

    package static func waiting(of owner: Delivery.Owner) -> some SQL.Statement<Swift.Int> {
        Self.where { message in
            message.owner.eq(owner.name) && message.cancelled.is(nil)
                && !Delivery.Attempt.Record.where { $0.message.eq(message.id) && $0.next.is(nil) }.exists()
        }
        .count()
    }

    package static func leasing(_ id: Swift.String, until: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) }.update { $0.lease = #bind(until) }
    }

    package static func taking(_ id: Swift.String, at now: Swift.Int, until: Swift.Int) -> SQL.Update<Self, Swift.String> {
        Self.where { $0.id.eq(id) && $0.lease <= now }.update { $0.lease = #bind(until) }.returning { $0.id }
    }

    package static func cancelling(_ id: Delivery.Message.ID, at moment: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id.text) }.update { $0.cancelled = #bind(Swift.Int?.some(moment)) }
    }
}
