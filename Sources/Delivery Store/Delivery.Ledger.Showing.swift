import Delivery
import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Ledger {
    struct Showing: Sendable {
        let id: Delivery.Message.ID
        let owner: Delivery.Owner
    }
}

extension Delivery.Ledger.Showing: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Message.Detail {
        guard let detail = try Delivery.Ledger.Seen(id: id, owner: owner).run(connection) else { throw .notFound }
        return detail
    }
}
