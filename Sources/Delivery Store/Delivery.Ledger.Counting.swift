import Cardinal
import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Counting: Sendable {
        let owner: Delivery.Owner
        let start: Swift.Int
        let end: Swift.Int
    }
}

extension Delivery.Ledger.Counting: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Cardinal {
        let used = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Swift.Int? in
            try Delivery.Attempt.Record.used(by: owner, from: start, to: end).fetch.one(connection)
        }
        return Cardinal(Swift.UInt(clamping: used ?? 0))
    }
}
