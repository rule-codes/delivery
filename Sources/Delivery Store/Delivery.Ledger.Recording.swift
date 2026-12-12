import Cardinal
import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Recording: Sendable {
        let outcome: Delivery.Attempt.Outcome
        let id: Delivery.Message.ID
        let number: Cardinal
        let backoff: Delivery.Backoff
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Recording: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Attempt {
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> (Delivery.Message.Record, [Delivery.Attempt.Record])? in
            guard let record = try Delivery.Message.Record.of(id).fetch.one(connection) else { return nil }
            return (record, try Delivery.Attempt.Record.of(id).fetch.all(connection))
        }
        guard let (record, made) = found else { throw .notFound }
        guard number == Cardinal(Swift.UInt(made.count)) + 1, !made.contains(where: { $0.next == nil }) else {
            throw .unreadable("attempt \(number) is not the next attempt of this message")
        }
        let now = Delivery.Ledger.seconds(moment)
        let next: Time.Instant? =
            Delivery.Attempt.Outcome.delivered(outcome) || number >= Cardinal(Swift.UInt(clamping: record.attempts))
            ? nil
            : Time.Instant(secondsSinceUnixEpoch: Swift.Int64(now + Swift.Int(clamping: Delivery.Backoff.delay(after: number, in: backoff))))
        let attempt = Delivery.Attempt(message: id, number: number, at: moment, outcome: outcome, next: next)
        try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Attempt.Record.insertion(Delivery.Attempt.Record(attempt)).execute(connection)
            try Delivery.Message.Record.leasing(record.id, until: 0).execute(connection)
        }
        return attempt
    }
}
