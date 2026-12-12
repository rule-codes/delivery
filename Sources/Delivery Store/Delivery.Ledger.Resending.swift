import Delivery
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Resending: Sendable {
        let id: Delivery.Message.ID
        let copy: Delivery.Message.ID
        let owner: Delivery.Owner
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Resending: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Message {
        let detail = try Delivery.Ledger.Showing(id: id, owner: owner).run(connection)
        guard case .failed = detail.standing else { throw .settled }
        let draft = Delivery.Message.Draft(
            destination: detail.message.destination,
            method: detail.message.method,
            headers: detail.message.headers,
            body: detail.message.body,
            due: nil,
            limit: detail.message.limit
        )
        return try Delivery.Ledger.Publishing(draft: draft, id: copy, owner: owner, moment: moment).run(connection)
    }
}
