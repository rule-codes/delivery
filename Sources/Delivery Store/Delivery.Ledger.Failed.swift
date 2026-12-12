import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Failed: Sendable {
        let owner: Delivery.Owner
    }
}

extension Delivery.Ledger.Failed: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> [Delivery.Message.Detail] {
        let (records, made) = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> ([Delivery.Message.Record], [Delivery.Attempt.Record]) in
            let made = try Delivery.Attempt.Record.failed(of: owner).fetch.all(connection)
            return (try Delivery.Message.Record.failed(of: owner).fetch.all(connection), made)
        }
        let attempts = made.map(Delivery.Attempt.init)
        return
            records
            .map { record in
                let message = Delivery.Message(record)
                return Delivery.Message.Detail(message: message, attempts: attempts.filter { $0.message == message.id })
            }
            .sorted { ($0.attempts.last?.at.seconds ?? 0, $0.message.id.text) > ($1.attempts.last?.at.seconds ?? 0, $1.message.id.text) }
    }
}
