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
        let limit = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Message.Record.all.of(id).lease(until: 0).returning { $0.attempts }.fetch.one(connection)
        }
        guard let limit else { throw .notFound }
        let delay = Swift.Int(clamping: Delivery.Backoff.delay(after: number, in: backoff))
        let next: Time.Instant? =
            Delivery.Attempt.Outcome.delivered(outcome) || number >= Cardinal(Swift.UInt(clamping: limit))
            ? nil
            : Time.Instant(secondsSinceUnixEpoch: Swift.Int64(Delivery.Ledger.seconds(moment) + delay))
        let attempt = Delivery.Attempt(message: id, number: number, at: moment, outcome: outcome, next: next)
        let kept = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Attempt.Record.following(.init(attempt)).changed(connection)
        }
        guard kept > 0 else { throw .unreadable("attempt \(number) is not the next attempt of this message") }
        return attempt
    }
}
