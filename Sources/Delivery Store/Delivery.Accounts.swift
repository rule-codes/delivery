public import Delivery
public import ISO_9075_Call_Level_Interface
import SQL
public import Time

extension Delivery.Accounts {
    public init(
        _ database: some ISO.`9075`.Database,
        now: @escaping @Sendable () -> Time.Instant,
        secret: @escaping @Sendable () -> Swift.String
    ) {
        self.init(
            open: { input throws(Delivery.Refusal) in
                let moment = now()
                let credentials = Delivery.Account.Credentials(token: secret(), signing: .init(current: secret(), next: secret()))
                return try await database.write(Delivery.Ledger.Opening(credentials: credentials, owner: input.owner, allowance: input.allowance, moment: moment))
            },
            renew: { input throws(Delivery.Refusal) in
                try await database.write(Delivery.Ledger.Renewing(token: secret(), owner: input.owner))
            },
            usage: { input throws(Delivery.Refusal) in
                let start = Delivery.Ledger.seconds(input.from)
                let end = Delivery.Ledger.seconds(input.to)
                return Delivery.Usage(attempts: try await database.write(Delivery.Ledger.Counting(owner: input.owner, start: start, end: end)))
            }
        )
    }
}
