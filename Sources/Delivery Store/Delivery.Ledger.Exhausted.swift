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
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Delivery.Account.Record? in
            try Delivery.Account.Record.of(owner).fetch.one(connection)
        }
        guard let allowance = found?.allowance else { return false }
        let start = Delivery.Ledger.seconds(moment) / Delivery.Ledger.day * Delivery.Ledger.day
        let used = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Swift.Int? in
            try Delivery.Attempt.Record.used(by: owner, from: start, to: start + Delivery.Ledger.day).fetch.one(connection)
        }
        let waiting = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Swift.Int? in
            try Delivery.Message.Record.waiting(of: owner).fetch.one(connection)
        }
        return (used ?? 0) + (waiting ?? 0) >= allowance
    }
}
