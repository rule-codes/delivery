public import Delivery
public import ISO_9075_Call_Level_Interface
public import Time

extension Delivery.Queue {
    public init<Database: ISO.`9075`.Database>(
        _ database: Database,
        backoff: Delivery.Backoff = .standard,
        now: @escaping @Sendable () -> Time.Instant
    ) {
        let store = Delivery.Store(database)
        typealias Store = Delivery.Store<Database>
        self.init(
            lease: { input throws(Delivery.Refusal) in
                let moment = now()
                return try await store.write { connection throws(ISO.`9075`.Error) in
                    .answered(try Store.lease(limit: input.limit, at: moment, on: connection))
                }
            },
            record: { input throws(Delivery.Refusal) in
                let moment = now()
                return try await store.write { connection throws(ISO.`9075`.Error) in
                    try Store.record(input.outcome, of: input.message, number: input.number, backoff: backoff, at: moment, on: connection)
                }
            }
        )
    }
}
