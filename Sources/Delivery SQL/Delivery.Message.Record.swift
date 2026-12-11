import Byte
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
            attempts = message.limit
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
            limit: record.attempts,
            accepted: .init(secondsSinceUnixEpoch: Swift.Int64(record.accepted)),
            cancelled: record.cancelled.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) }
        )
    }
}

extension Delivery.Message.Record {
    package static func of(_ id: Delivery.Message.ID) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id.text) }
    }

    package static func due(at now: Swift.Int, limit: Swift.Int) -> SQL.Expression<Self> {
        #sql(
            """
            SELECT m."id", m."owner", m."destination", m."method", m."headers", m."body", m."due", m."attempts", m."accepted", m."cancelled", m."lease"
            FROM \(Self.self) m
            WHERE m."cancelled" IS NULL AND m."lease" <= \(bind: now)
            AND NOT EXISTS (SELECT 1 FROM \(Delivery.Attempt.Record.self) a WHERE a."message" = m."id" AND a."next" IS NULL)
            AND COALESCE((SELECT MAX(a."next") FROM \(Delivery.Attempt.Record.self) a WHERE a."message" = m."id"), m."due") <= \(bind: now)
            ORDER BY m."due", m."id"
            LIMIT \(bind: limit)
            """,
            as: Self.self
        )
    }

    package static func failed(of owner: Delivery.Owner) -> SQL.Expression<Self> {
        #sql(
            """
            SELECT m."id", m."owner", m."destination", m."method", m."headers", m."body", m."due", m."attempts", m."accepted", m."cancelled", m."lease"
            FROM \(Self.self) m
            WHERE m."owner" = \(bind: owner.name)
            AND EXISTS (
                SELECT 1 FROM \(Delivery.Attempt.Record.self) a
                WHERE a."message" = m."id" AND a."next" IS NULL AND (a."status" IS NULL OR a."status" < 200 OR a."status" >= 300)
            )
            """,
            as: Self.self
        )
    }

    package static func leasing(_ id: Swift.String, until: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) }.update { $0.lease = #bind(until) }
    }

    package static func cancelling(_ id: Delivery.Message.ID, at moment: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id.text) }.update { $0.cancelled = #bind(Swift.Int?.some(moment)) }
    }
}
