import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Holder: Sendable {
        let token: Swift.String
    }
}

extension Delivery.Ledger.Holder: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Account {
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Delivery.Account.Record? in
            try Delivery.Account.Record.all.holding(Delivery.Ledger.digest(of: token)).fetch.one(connection)
        }
        guard let found else { throw .notFound }
        return Delivery.Account(found)
    }
}
