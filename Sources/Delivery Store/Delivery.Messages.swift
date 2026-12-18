public import Delivery
public import ISO_9075_Call_Level_Interface
import SQL
public import Time

extension Delivery.Messages {
    public init(
        _ database: some ISO.`9075`.Database,
        owner: Delivery.Owner,
        now: @escaping @Sendable () -> Time.Instant,
        name: @escaping @Sendable () throws(Delivery.Refusal) -> Delivery.Message.ID
    ) {
        self.init(
            publish: { input throws(Delivery.Refusal) in
                let (moment, id) = (now(), try name())
                return try await database.write(Delivery.Ledger.Publishing(draft: input.draft, id: id, owner: owner, moment: moment))
            },
            message: { input throws(Delivery.Refusal) in
                try await database.read(Delivery.Ledger.Showing(id: input.id, owner: owner))
            },
            cancel: { input throws(Delivery.Refusal) in
                let moment = now()
                return try await database.write(Delivery.Ledger.Cancelling(id: input.id, owner: owner, moment: moment))
            },
            failed: { input throws(Delivery.Refusal) in
                try await database.read(Delivery.Ledger.Failed(owner: owner, limit: input.limit, skip: input.skip))
            },
            resend: { input throws(Delivery.Refusal) in
                let (moment, id) = (now(), try name())
                return try await database.write(Delivery.Ledger.Resending(id: input.id, copy: id, owner: owner, moment: moment))
            }
        )
    }
}
