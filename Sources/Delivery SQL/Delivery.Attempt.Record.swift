public import Delivery
public import SQL
import SQL_Macros
import Time

extension Delivery.Attempt {
    @Table("attempts")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let message: Swift.String
        public let number: Swift.Int
        public let at: Swift.Int
        public let status: Swift.Int?
        public let next: Swift.Int?

        package init(_ attempt: Delivery.Attempt) {
            message = attempt.message.text
            number = attempt.number
            at = Swift.Int(attempt.at.seconds)
            switch attempt.outcome {
            case .answered(let status): self.status = status
            case .unreachable: status = nil
            }
            next = attempt.next.map { Swift.Int($0.seconds) }
        }
    }
}

extension Delivery.Attempt {
    package init(_ record: Record) {
        self.init(
            message: .init(record.message),
            number: record.number,
            at: .init(secondsSinceUnixEpoch: Swift.Int64(record.at)),
            outcome: record.status.map { .answered(status: $0) } ?? .unreachable,
            next: record.next.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) }
        )
    }
}

extension Delivery.Attempt.Record {
    package static func of(_ message: Delivery.Message.ID) -> SQL.Where<Self> {
        Self.where { $0.message.eq(message.text) }
    }

    package static func due(at now: Swift.Int) -> SQL.Expression<Self> {
        #sql(
            """
            SELECT t."message", t."number", t."at", t."status", t."next"
            FROM \(Self.self) t JOIN \(Delivery.Message.Record.self) m ON m."id" = t."message"
            WHERE m."cancelled" IS NULL AND m."lease" <= \(bind: now)
            AND NOT EXISTS (SELECT 1 FROM \(Self.self) a WHERE a."message" = m."id" AND a."next" IS NULL)
            """,
            as: Self.self
        )
    }

    package static func failed(of owner: Delivery.Owner) -> SQL.Expression<Self> {
        #sql(
            """
            SELECT t."message", t."number", t."at", t."status", t."next"
            FROM \(Self.self) t JOIN \(Delivery.Message.Record.self) m ON m."id" = t."message"
            WHERE m."owner" = \(bind: owner.name)
            AND EXISTS (
                SELECT 1 FROM \(Self.self) a
                WHERE a."message" = m."id" AND a."next" IS NULL AND (a."status" IS NULL OR a."status" < 200 OR a."status" >= 300)
            )
            """,
            as: Self.self
        )
    }
}

extension Delivery.Attempt.Record {
    /// The number of attempts made for `owner` from `start` up to `end`.
    package static func used(by owner: Delivery.Owner, from start: Swift.Int, to end: Swift.Int) -> SQL.Expression<Swift.Int> {
        #sql(
            """
            SELECT COUNT(*)
            FROM \(Self.self) t JOIN \(Delivery.Message.Record.self) m ON m."id" = t."message"
            WHERE m."owner" = \(bind: owner.name) AND t."at" >= \(bind: start) AND t."at" < \(bind: end)
            """,
            as: Swift.Int.self
        )
    }
}
