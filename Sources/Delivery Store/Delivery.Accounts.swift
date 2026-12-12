public import Delivery
public import ISO_9075_Call_Level_Interface
public import Time

extension Delivery.Accounts {
    /// Accounts kept in `database`. `secret` gives a new secret each time it is called; it must come from a source
    /// that cannot be guessed.
    public init<Database: ISO.`9075`.Database>(
        _ database: Database,
        now: @escaping @Sendable () -> Time.Instant,
        secret: @escaping @Sendable () -> Swift.String
    ) {
        let store = Delivery.Store(database)
        typealias Store = Delivery.Store<Database>
        self.init(
            open: { input throws(Delivery.Refusal) in
                let moment = now()
                let credentials = Delivery.Account.Credentials(token: secret(), signing: .init(current: secret(), next: secret()))
                return try await store.write { connection throws(ISO.`9075`.Error) in
                    try Store.open(credentials, for: input.owner, allowance: input.allowance, at: moment, on: connection)
                }
            },
            renew: { input throws(Delivery.Refusal) in
                let token = secret()
                return try await store.write { connection throws(ISO.`9075`.Error) in try Store.renew(token, for: input.owner, on: connection) }
            },
            usage: { input throws(Delivery.Refusal) in
                try await store.write { connection throws(ISO.`9075`.Error) in
                    .answered(try Store.usage(of: input.owner, from: input.from, to: input.to, on: connection))
                }
            }
        )
    }
}
