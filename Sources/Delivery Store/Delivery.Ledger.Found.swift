import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Found: Sendable {
        let owner: Delivery.Owner
    }
}

extension Delivery.Ledger.Found: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Account {
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Delivery.Account.Record? in
            try Delivery.Account.Record.all.of(owner).fetch.one(connection)
        }
        guard let found else { throw .notFound }
        return Delivery.Account(found)
    }
}
