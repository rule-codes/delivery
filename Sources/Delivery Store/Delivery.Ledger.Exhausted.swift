import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Exhausted: Sendable {
        let owner: Delivery.Owner
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Exhausted: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Swift.Bool {
        let start = Delivery.Ledger.seconds(moment) / Delivery.Ledger.day * Delivery.Ledger.day
        let account = Delivery.Account.Record.all.of(owner)
        let messages = Delivery.Message.Record.all.of(owner)
        let used = Delivery.Attempt.Record.all.made(from: start, to: start + Delivery.Ledger.day).of(messages.select { $0.id })
        return try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try account.held().execute(connection)
            return
                try account
                .where { $0.allowance.isNot(nil) && ($0.allowance ?? 0) <= used.count() + messages.open().count() }
                .fetch.exists(connection)
        }
    }
}
