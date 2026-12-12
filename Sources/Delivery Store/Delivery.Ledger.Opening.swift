import Cardinal
import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Opening: Sendable {
        let credentials: Delivery.Account.Credentials
        let owner: Delivery.Owner
        let allowance: Cardinal?
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Opening: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Account.Credentials {
        guard !owner.name.isEmpty, !credentials.token.isEmpty else { throw .unreadable("an account has an owner and a token") }
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Delivery.Account.Record? in
            try Delivery.Account.Record.of(owner).fetch.one(connection)
        }
        guard found == nil else { throw .unreadable("the account exists") }
        let record = Delivery.Account.Record(
            owner: owner,
            token: Delivery.Ledger.digest(of: credentials.token),
            signing: credentials.signing,
            allowance: allowance,
            opened: Delivery.Ledger.seconds(moment)
        )
        try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Account.Record.insertion(record).execute(connection)
        }
        return credentials
    }
}
