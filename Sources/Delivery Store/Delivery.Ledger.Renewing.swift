import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Renewing: Sendable {
        let token: Swift.String
        let owner: Delivery.Owner
    }
}

extension Delivery.Ledger.Renewing: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Account.Credentials {
        guard !token.isEmpty else { throw .unreadable("an account has an owner and a token") }
        let renewed = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Account.Record.all.of(owner).renew(Delivery.Ledger.digest(of: token)).returning { $0 }.fetch.one(connection)
        }
        guard let renewed else { throw .notFound }
        return .init(token: token, signing: Delivery.Account(renewed).signing)
    }
}
