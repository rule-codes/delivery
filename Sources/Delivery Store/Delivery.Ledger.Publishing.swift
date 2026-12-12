import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Publishing: Sendable {
        let draft: Delivery.Message.Draft
        let id: Delivery.Message.ID
        let owner: Delivery.Owner
        let moment: Time.Instant
    }
}

extension Delivery.Ledger.Publishing: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> Delivery.Message {
        guard draft.limit >= 1 else { throw .unreadable("a message has at least one attempt") }
        let taken = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> Delivery.Message.Record? in
            try Delivery.Message.Record.of(id).fetch.one(connection)
        }
        guard taken == nil else { throw .unavailable }
        guard try !Delivery.Ledger.Exhausted(owner: owner, moment: moment).run(connection) else { throw .exhausted }
        let message = Delivery.Message(
            id: id,
            destination: draft.destination,
            method: draft.method,
            headers: draft.headers,
            body: draft.body,
            due: Swift.max(draft.due ?? moment, moment),
            limit: draft.limit,
            accepted: moment,
            cancelled: nil
        )
        try Delivery.Refusal.database { () throws(ISO.`9075`.Error) in
            try Delivery.Message.Record.insertion(Delivery.Message.Record(message, of: owner)).execute(connection)
        }
        return message
    }
}
