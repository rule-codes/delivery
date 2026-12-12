import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Seen: Sendable {
        let id: Delivery.Message.ID
        let owner: Delivery.Owner
    }
}

extension Delivery.Ledger.Seen: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Message.Detail? {
        let found = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> (Delivery.Message.Record, [Delivery.Attempt.Record])? in
            guard let record = try Delivery.Message.Record.of(id).fetch.one(connection), record.owner == owner.name else { return nil }
            return (record, try Delivery.Attempt.Record.of(id).fetch.all(connection))
        }
        guard let (record, attempts) = found else { return nil }
        return Delivery.Message.Detail(message: Delivery.Message(record), attempts: attempts.map(Delivery.Attempt.init))
    }
}
