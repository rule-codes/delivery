import Cardinal
import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Leasing: Sendable {
        let limit: Cardinal
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Leasing: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> [Delivery.Message.Leased] {
        let now = Delivery.Ledger.seconds(moment)
        return try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> [Delivery.Message.Leased] in
            let due = try Delivery.Message.Record.due(at: now, limit: Swift.Int(clamping: limit)).fetch.all(connection)
            let attempts = try Delivery.Attempt.Record.due(at: now).fetch.all(connection)
            var leased: [Delivery.Message.Leased] = []
            for record in due {
                guard try Delivery.Message.Record.taking(record.id, at: now, until: now + Delivery.Ledger.hold).fetch.one(connection) != nil
                else { continue }
                let made = attempts.count { $0.message == record.id }
                leased.append(
                    Delivery.Message.Leased(message: Delivery.Message(record), owner: Delivery.Owner(record.owner), number: Cardinal(Swift.UInt(made)) + 1)
                )
            }
            return leased
        }
    }
}
