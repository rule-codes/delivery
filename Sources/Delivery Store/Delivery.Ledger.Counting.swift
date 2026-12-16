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
        try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Attempt.Record.all.made(from: start, to: end)
                .of(Delivery.Message.Record.all.of(owner).select { $0.id })
                .fetch.count(connection)
        }
    }
}
