public import Delivery
public import ISO_9075_Call_Level_Interface
public import Time

extension Delivery.Messages {
    public init<Database: ISO.`9075`.Database>(
        _ database: Database,
        owner: Delivery.Owner,
        now: @escaping @Sendable () -> Time.Instant,
        name: @escaping @Sendable () -> Delivery.Message.ID
    ) {
        let store = Delivery.Store(database)
        typealias Store = Delivery.Store<Database>
        self.init(
            publish: { input throws(Delivery.Refusal) in
                let (moment, id) = (now(), name())
                return try await store.write { connection throws(ISO.`9075`.Error) in
                    try Store.publish(input.draft, as: id, for: owner, at: moment, on: connection)
                }
            },
            message: { input throws(Delivery.Refusal) in
                try await store.write { connection throws(ISO.`9075`.Error) in try Store.message(input.id, for: owner, on: connection) }
            },
            cancel: { input throws(Delivery.Refusal) in
                let moment = now()
                return try await store.write { connection throws(ISO.`9075`.Error) in
                    try Store.cancel(input.id, for: owner, at: moment, on: connection)
                }
            },
            failed: { _ throws(Delivery.Refusal) in
                try await store.write { connection throws(ISO.`9075`.Error) in .answered(try Store.failed(for: owner, on: connection)) }
            },
            resend: { input throws(Delivery.Refusal) in
                let (moment, id) = (now(), name())
                return try await store.write { connection throws(ISO.`9075`.Error) in
                    try Store.resend(input.id, as: id, for: owner, at: moment, on: connection)
                }
            }
        )
    }
}
