import Cardinal
import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Limiting: Sendable {
        let owner: Delivery.Owner
        let allowance: Cardinal?
    }
}

extension Delivery.Ledger.Limiting: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Account.Limit {
        let changed = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Account.Record.all.of(owner).limit(to: allowance).changed(connection)
        }
        guard changed > 0 else { throw .notFound }
        return .init(allowance: allowance)
    }
}
