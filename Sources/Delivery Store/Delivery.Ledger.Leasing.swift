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
        let due = Delivery.Message.Record.all.due(at: now).order { ($0.due, $0.id) }.limit(Swift.Int(clamping: limit)).select { $0.id }
        let leased = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Message.Record.all.free(at: now).where { $0.id.in(due) }
                .lease(until: now + Delivery.Ledger.hold)
                .returning { ($0, $0.number) }
                .fetch.all(connection)
        }
        return leased.sorted { ($0.0.due, $0.0.id) < ($1.0.due, $1.0.id) }.map { record, number in
            Delivery.Message.Leased(message: .init(record), owner: .init(record.owner), number: Cardinal(Swift.UInt(clamping: number)))
        }
    }
}
