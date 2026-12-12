import Cardinal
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
            number = Swift.Int(clamping: attempt.number)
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
            number: Cardinal(Swift.UInt(clamping: record.number)),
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

    package static func due(at now: Swift.Int) -> some SQL.Statement<Self> {
        Self.join(Delivery.Message.Record.all) { $0.message.eq($1.id) }
            .where { _, message in
                message.cancelled.is(nil) && message.lease <= now
                    && !Self.where { $0.message.eq(message.id) && $0.next.is(nil) }.exists()
            }
            .select { attempt, _ in attempt }
    }

    package static func failed(of owner: Delivery.Owner) -> some SQL.Statement<Self> {
        Self.join(Delivery.Message.Record.all) { $0.message.eq($1.id) }
            .where { _, message in
                message.owner.eq(owner.name)
                    && Self.where { $0.message.eq(message.id) && $0.next.is(nil) && ($0.status.is(nil) || $0.status < Swift.Int?.some(200) || $0.status >= Swift.Int?.some(300)) }.exists()
            }
            .select { attempt, _ in attempt }
    }
}

extension Delivery.Attempt.Record {
    package static func used(by owner: Delivery.Owner, from start: Swift.Int, to end: Swift.Int) -> some SQL.Statement<Swift.Int> {
        Self.join(Delivery.Message.Record.all) { $0.message.eq($1.id) }
            .where { attempt, message in message.owner.eq(owner.name) && attempt.at >= start && attempt.at < end }
            .count()
    }
}
