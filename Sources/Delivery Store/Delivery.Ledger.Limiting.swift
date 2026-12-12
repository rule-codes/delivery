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
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Delivery.Account.Record? in
            try Delivery.Account.Record.of(owner).fetch.one(connection)
        }
        guard found != nil else { throw .notFound }
        try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Account.Record.limiting(owner, allowance: allowance).execute(connection)
        }
        return .init(allowance: allowance)
    }
}
