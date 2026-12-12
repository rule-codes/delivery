import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Cancelling: Sendable {
        let id: Delivery.Message.ID
        let owner: Delivery.Owner
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Cancelling: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Message.Detail {
        let detail = try Delivery.Ledger.Showing(id: id, owner: owner).run(connection)
        guard case .waiting = detail.standing else { throw .settled }
        try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Message.Record.cancelling(id, at: Delivery.Ledger.seconds(moment)).execute(connection)
        }
        return try Delivery.Ledger.Showing(id: id, owner: owner).run(connection)
    }
}
